import Foundation
import GRDB

/// SQLite record for the at-least-once event delivery queue.
///
/// AUTOINCREMENT IDでFIFO順序を保証。
/// 指数バックオフの次回リトライ時刻を `nextRetryAt` で管理。
struct QueuedEventRecord: Codable, Sendable, FetchableRecord, MutablePersistableRecord {
    static let databaseTableName = "eventQueue"

    /// AUTOINCREMENT primary key (FIFO順序保証)
    var id: Int64?
    /// 重複送信防止用UUID
    var requestId: String
    /// EventEnvelope の JSON Data
    var jsonData: Data
    var retryCount: Int
    var maxRetries: Int
    var createdAt: Double
    /// 指数バックオフの次回リトライ時刻 (nil = 即座に送信可能)
    var nextRetryAt: Double?

    // GRDB: INSERT後にautoincrement IDを受け取る
    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}
