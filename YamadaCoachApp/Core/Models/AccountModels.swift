import Foundation

/// Response from GET /account/export.
struct AccountExportResponse: Codable, Sendable {
    let status: String
    let downloadUrl: String?
    let expiresAt: String?
}

/// Response from DELETE /account.
struct AccountDeleteResponse: Codable, Sendable {
    let status: String
}
