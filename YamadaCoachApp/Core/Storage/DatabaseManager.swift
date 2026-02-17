import Foundation
import GRDB

/// GRDBベースのローカルSQLiteデータベースマネージャー。
///
/// - 本番: DatabasePool (WAL mode) で並行読み取り対応
/// - テスト: DatabaseQueue (インメモリ)
/// - キャッシュ (stale-while-revalidate) + イベントキュー (at-least-once) の操作を提供
/// - `Sendable` 準拠: `@MainActor` の AppState から保持可能
final class DatabaseManager: Sendable {

    private let dbWriter: any DatabaseWriter

    // MARK: - Initialization

    /// 本番用初期化。Application Support 内にDBファイルを作成。
    init() throws {
        let fileManager = FileManager.default
        let appSupportURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dbURL = appSupportURL.appendingPathComponent("yamada_coach.sqlite")
        var config = Configuration()
        #if DEBUG
        config.prepareDatabase { db in
            db.trace { print("[SQL] \($0)") }
        }
        #endif
        let pool = try DatabasePool(path: dbURL.path, configuration: config)
        dbWriter = pool
        try migrate()
    }

    /// テスト/プレビュー用インメモリDB。
    init(inMemory: Bool) throws {
        precondition(inMemory, "Use init() for persistent database")
        let queue = try DatabaseQueue(configuration: Configuration())
        dbWriter = queue
        try migrate()
    }

    private func migrate() throws {
        var migrator = DatabaseMigrator()
        #if DEBUG
        migrator.eraseDatabaseOnSchemaChange = true
        #endif
        DatabaseMigrations.registerAll(in: &migrator)
        try migrator.migrate(dbWriter)
    }

    // MARK: - Cache Operations

    /// APIレスポンスをキャッシュに保存。
    func cacheState<T: Encodable & Sendable>(
        key: String,
        userId: String,
        value: T,
        ttlSeconds: Int = 300
    ) throws {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        let jsonData = try encoder.encode(value)
        let now = Date().timeIntervalSince1970

        let record = CachedStateRecord(
            stateKey: key,
            userId: userId,
            jsonData: jsonData,
            cacheStatus: "hit",
            ttlSeconds: ttlSeconds,
            fetchedAt: now,
            expiresAt: now + Double(ttlSeconds)
        )

        try dbWriter.write { db in
            try record.save(db)
        }
    }

    /// キャッシュからデコード済みの値を取得。TTLに基づき hit / staleHit / miss を返す。
    func loadCachedState<T: Decodable & Sendable>(
        key: String,
        as type: T.Type
    ) throws -> CacheResult<T> {
        let record = try dbWriter.read { db in
            try CachedStateRecord.fetchOne(db, key: key)
        }

        guard let record else {
            return .miss
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        let value = try decoder.decode(T.self, from: record.jsonData)

        if record.isExpired {
            return .staleHit(value)
        }
        return .hit(value)
    }

    /// 指定キーのキャッシュを削除。
    func deleteCachedState(key: String) throws {
        _ = try dbWriter.write { db in
            try CachedStateRecord.deleteOne(db, key: key)
        }
    }

    /// 全キャッシュを削除。
    func deleteAllCachedStates() throws {
        _ = try dbWriter.write { db in
            try CachedStateRecord.deleteAll(db)
        }
    }

    // MARK: - Event Queue Operations

    /// イベントをキューに追加。
    func enqueueEvent(_ envelope: EventEnvelope) throws {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let jsonData = try encoder.encode(envelope)

        var record = QueuedEventRecord(
            id: nil,
            requestId: envelope.requestId,
            jsonData: jsonData,
            retryCount: 0,
            maxRetries: 5,
            createdAt: Date().timeIntervalSince1970,
            nextRetryAt: nil
        )

        try dbWriter.write { db in
            try record.insert(db)
        }
    }

    /// 送信可能なイベントを最大 `limit` 件取得（FIFO順、nextRetryAt ≤ now のもの）。
    func dequeuePendingEvents(limit: Int = 10) throws -> [QueuedEventRecord] {
        let now = Date().timeIntervalSince1970
        return try dbWriter.read { db in
            try QueuedEventRecord
                .filter(
                    Column("nextRetryAt") == nil
                    || Column("nextRetryAt") <= now
                )
                .filter(Column("retryCount") < Column("maxRetries"))
                .order(Column("id"))
                .limit(limit)
                .fetchAll(db)
        }
    }

    /// 送信成功したイベントをキューから削除。
    func removeEvent(id: Int64) throws {
        _ = try dbWriter.write { db in
            try QueuedEventRecord.deleteOne(db, key: id)
        }
    }

    /// 送信失敗したイベントのリトライカウントを増やし、次回リトライ時刻を設定。
    func markEventRetry(id: Int64) throws {
        try dbWriter.write { db in
            guard var record = try QueuedEventRecord.fetchOne(db, key: id) else {
                return
            }
            record.retryCount += 1
            // 指数バックオフ: 2^retryCount 秒 (2, 4, 8, 16, 32秒)
            let backoffSeconds = pow(2.0, Double(record.retryCount))
            record.nextRetryAt = Date().timeIntervalSince1970 + backoffSeconds
            try record.update(db)
        }
    }

    /// キューに残っているイベント数を取得。
    func pendingEventCount() throws -> Int {
        try dbWriter.read { db in
            try QueuedEventRecord.fetchCount(db)
        }
    }

    /// maxRetries を超えたイベントを削除。
    func purgeExpiredEvents() throws -> Int {
        try dbWriter.write { db in
            try QueuedEventRecord
                .filter(Column("retryCount") >= Column("maxRetries"))
                .deleteAll(db)
        }
    }
}
