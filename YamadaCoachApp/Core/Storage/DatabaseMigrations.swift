import Foundation
import GRDB

/// バージョン管理されたデータベースマイグレーション定義。
///
/// 新しいマイグレーションは `v2_xxx`, `v3_xxx` として末尾に追加する。
enum DatabaseMigrations {

    static func registerAll(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("v1_initial") { db in
            // APIレスポンスキャッシュテーブル
            try db.create(table: CachedStateRecord.databaseTableName) { t in
                t.primaryKey("stateKey", .text)
                t.column("userId", .text).notNull()
                t.column("jsonData", .blob).notNull()
                t.column("cacheStatus", .text).notNull().defaults(to: "miss")
                t.column("ttlSeconds", .integer).notNull().defaults(to: 300)
                t.column("fetchedAt", .double).notNull()
                t.column("expiresAt", .double).notNull()
            }

            // at-least-once イベント永続キューテーブル
            try db.create(table: QueuedEventRecord.databaseTableName) { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("requestId", .text).notNull().unique()
                t.column("jsonData", .blob).notNull()
                t.column("retryCount", .integer).notNull().defaults(to: 0)
                t.column("maxRetries", .integer).notNull().defaults(to: 5)
                t.column("createdAt", .double).notNull()
                t.column("nextRetryAt", .double)
            }

            // 指数バックオフのリトライ対象クエリ高速化
            try db.create(
                index: "idx_eventQueue_nextRetryAt",
                on: QueuedEventRecord.databaseTableName,
                columns: ["nextRetryAt"]
            )
        }
    }
}
