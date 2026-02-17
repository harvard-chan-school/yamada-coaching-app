import Foundation
import Observation

/// Manages JWT access and refresh tokens with Keychain persistence.
@MainActor
@Observable
final class TokenManager {

    private(set) var accessToken: String?
    private(set) var refreshToken: String?
    private(set) var isAuthenticated: Bool = false

    private let keychainService = "com.yamadacoach.app.tokens"

    init() {
        loadTokensFromKeychain()
    }

    // MARK: - Token Management

    func setTokens(access: String, refresh: String) {
        accessToken = access
        refreshToken = refresh
        isAuthenticated = true
        saveTokensToKeychain()
    }

    func clearTokens() {
        accessToken = nil
        refreshToken = nil
        isAuthenticated = false
        deleteTokensFromKeychain()
    }

    // MARK: - Token Refresh

    /// Refreshes tokens by calling POST /auth/token/refresh directly via URLSession.
    /// Uses URLSession directly to avoid circular dependency with APIClient.
    func refreshTokens(
        baseURL: URL,
        session: URLSession = .shared,
        encoder: JSONEncoder = {
            let e = JSONEncoder()
            e.keyEncodingStrategy = .convertToSnakeCase
            return e
        }(),
        decoder: JSONDecoder = {
            let d = JSONDecoder()
            d.keyDecodingStrategy = .convertFromSnakeCase
            return d
        }()
    ) async throws {
        guard let currentRefreshToken = refreshToken else {
            clearTokens()
            throw APIError.sessionExpired
        }

        let url = baseURL.appendingPathComponent("/auth/token/refresh")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = RefreshTokenRequest(refreshToken: currentRefreshToken)
        request.httpBody = try encoder.encode(body)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            clearTokens()
            throw APIError.sessionExpired
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            clearTokens()
            throw APIError.sessionExpired
        }

        let tokenResponse = try decoder.decode(AuthTokenResponse.self, from: data)
        setTokens(access: tokenResponse.accessToken, refresh: tokenResponse.refreshToken)
    }

    // MARK: - Keychain

    private func saveTokensToKeychain() {
        guard let access = accessToken, let refresh = refreshToken else { return }
        KeychainHelper.save(key: "\(keychainService).access", value: access)
        KeychainHelper.save(key: "\(keychainService).refresh", value: refresh)
    }

    private func loadTokensFromKeychain() {
        accessToken = KeychainHelper.load(key: "\(keychainService).access")
        refreshToken = KeychainHelper.load(key: "\(keychainService).refresh")
        isAuthenticated = accessToken != nil
    }

    private func deleteTokensFromKeychain() {
        KeychainHelper.delete(key: "\(keychainService).access")
        KeychainHelper.delete(key: "\(keychainService).refresh")
    }
}

// MARK: - Keychain Helper

enum KeychainHelper {
    static func save(key: String, value: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func load(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
