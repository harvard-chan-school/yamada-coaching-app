import Foundation
import GRDB

/// SQLite record for caching API responses (e.g. HomeState).
///
/// JSON BLOB格納によりスキーマ変更に強い設計。
/// TTLベースの有効期限管理で stale-while-revalidate パターンを実現。
struct CachedStateRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "cachedState"

    /// キャッシュキー ("home", "page/diary" 等)
    var stateKey: String
    var userId: String
    /// APIレスポンスの JSON Data
    var jsonData: Data
    var cacheStatus: String
    var ttlSeconds: Int
    /// fetchした時刻 (TimeInterval since 1970)
    var fetchedAt: Double
    /// 有効期限 (fetchedAt + ttlSeconds)
    var expiresAt: Double

    /// キャッシュが有効期限内かどうか
    var isExpired: Bool {
        Date().timeIntervalSince1970 > expiresAt
    }
}

// MARK: - CacheResult

/// キャッシュ読み出し結果
enum CacheResult<T: Decodable & Sendable>: Sendable {
    /// キャッシュなし
    case miss
    /// 有効なキャッシュ
    case hit(T)
    /// 期限切れだがデータあり（stale-while-revalidate用）
    case staleHit(T)
}
