import Foundation

// MARK: - Auth Token Request (POST /auth/token)

struct AuthTokenRequest: Codable, Sendable {
    let userId: String
    let token: String
}

// MARK: - Refresh Token Request (POST /auth/token/refresh)

struct RefreshTokenRequest: Codable, Sendable {
    let refreshToken: String
}

// MARK: - Auth Token Response

struct AuthTokenResponse: Codable, Sendable {
    let accessToken: String
    let refreshToken: String
    let tokenType: String
}
