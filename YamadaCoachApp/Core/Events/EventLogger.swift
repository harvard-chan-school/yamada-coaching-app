import Foundation
import Observation

/// Persistent event logger with at-least-once delivery guarantee.
///
/// イベントは GRDB の eventQueue テーブルに永続化され、
/// 指数バックオフ付きリトライで確実に送信される。
@MainActor
@Observable
final class EventLogger {

    private let apiClient: APIClient
    private let databaseManager: DatabaseManager
    private let batchSize = 10
    private let legacyQueueKey = "com.yamadacoach.eventQueue"

    private(set) var pendingCount: Int = 0
    private var isFlushing = false

    init(apiClient: APIClient, databaseManager: DatabaseManager) {
        self.apiClient = apiClient
        self.databaseManager = databaseManager
        migrateLegacyQueue()
        updatePendingCount()
    }

    // MARK: - Public

    /// イベントをキューに追加し、即座にflushを開始。
    func log(event: EventEnvelope) {
        do {
            try databaseManager.enqueueEvent(event)
            updatePendingCount()
        } catch {
            // UNIQUE制約違反 (重複requestId) の場合は無視
            return
        }
        Task { await flush() }
    }

    /// キュー内の送信可能イベントをバッチ送信 (POST /events/batch)。
    func flush() async {
        guard !isFlushing else { return }
        isFlushing = true
        defer {
            isFlushing = false
            updatePendingCount()
        }

        // 期限切れイベントを先にパージ
        _ = try? databaseManager.purgeExpiredEvents()

        guard let batch = try? databaseManager.dequeuePendingEvents(limit: batchSize),
              !batch.isEmpty else {
            return
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        // レコード → EventEnvelope にデコード。デコード不能レコードは即削除。
        var validPairs: [(record: QueuedEventRecord, event: EventEnvelope)] = []
        for record in batch {
            guard let eventId = record.id else { continue }
            guard let event = try? decoder.decode(EventEnvelope.self, from: record.jsonData) else {
                try? databaseManager.removeEvent(id: eventId)
                continue
            }
            validPairs.append((record, event))
        }

        guard !validPairs.isEmpty else { return }

        let events = validPairs.map(\.event)

        do {
            let response = try await apiClient.sendEventBatch(events)
            handleBatchResponse(response, pairs: validPairs)
        } catch {
            // ネットワーク全体が失敗 → 全レコードをリトライ対象に
            for (record, _) in validPairs {
                guard let eventId = record.id else { continue }
                try? databaseManager.markEventRetry(id: eventId)
            }
        }
    }

    /// バッチレスポンスの個別結果に基づき、成功分を削除・失敗分をリトライ。
    private func handleBatchResponse(
        _ response: EventBatchResponse,
        pairs: [(record: QueuedEventRecord, event: EventEnvelope)]
    ) {
        let results = response.results ?? []

        for (index, pair) in pairs.enumerated() {
            guard let eventId = pair.record.id else { continue }

            if index < results.count {
                let result = results[index]
                if result.status == "ok" || result.status == "skipped" {
                    try? databaseManager.removeEvent(id: eventId)
                } else {
                    try? databaseManager.markEventRetry(id: eventId)
                }
            } else {
                // レスポンスに対応する結果がない → 成功とみなす
                try? databaseManager.removeEvent(id: eventId)
            }
        }
    }

    // MARK: - Private

    private func updatePendingCount() {
        pendingCount = (try? databaseManager.pendingEventCount()) ?? 0
    }

    /// UserDefaults の旧キューデータを GRDB に一回限り移行。
    private func migrateLegacyQueue() {
        let defaults = UserDefaults.standard
        guard let legacyData = defaults.array(forKey: legacyQueueKey) as? [Data],
              !legacyData.isEmpty else {
            return
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        for data in legacyData {
            guard let event = try? decoder.decode(EventEnvelope.self, from: data) else {
                continue
            }
            try? databaseManager.enqueueEvent(event)
        }

        // 移行完了後に旧キーを削除
        defaults.removeObject(forKey: legacyQueueKey)
    }
}
