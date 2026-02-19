import CryptoKit
import Foundation
import Observation

/// ViewModel for the login screen.
///
/// Handles user ID authentication against the backend's HMAC legacy token endpoint.
/// Computes `HMAC-SHA256(authSecret, userId)` to match backend verification.
/// In dev mode (REQUIRE_AUTH=false on backend), any token value is accepted.
@MainActor
@Observable
final class AuthViewModel {

    // MARK: - Input State

    var userId = ""
    var isLoading = false
    var errorMessage: String?

    // MARK: - Validation

    var isFormValid: Bool {
        !userId.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Actions

    /// Attempts to sign in with the provided user ID.
    ///
    /// Computes an HMAC-SHA256 token matching the backend's `RND_AUTH_SECRET` verification.
    /// When backend runs with `REQUIRE_AUTH=false`, the token is ignored.
    func signIn(appState: AppState) async {
        guard isFormValid else { return }

        isLoading = true
        errorMessage = nil

        let trimmedUserId = userId.trimmingCharacters(in: .whitespaces)
        let token = Self.computeHMACToken(userId: trimmedUserId, secret: appState.apiConfiguration.authSecret)

        do {
            let response = try await appState.apiClient.authenticate(
                userId: trimmedUserId,
                token: token
            )
            appState.tokenManager.setTokens(
                access: response.accessToken,
                refresh: response.refreshToken
            )
            appState.showOnboarding = false
        } catch let error as APIError {
            switch error {
            case .serverError(let code, _) where code == 401:
                errorMessage = "Invalid credentials."
            case .serverError(let code, _) where code == 429:
                errorMessage = "Too many attempts. Please try later."
            default:
                errorMessage = "Connection error. Please try again."
            }
        } catch {
            errorMessage = "Connection error. Please try again."
        }

        isLoading = false
    }

    // MARK: - HMAC Token Computation

    /// Computes `HMAC-SHA256(secret, userId)` as a hex string.
    /// Matches the backend's `hmac.new(secret, user_id, sha256).hexdigest()`.
    static func computeHMACToken(userId: String, secret: String) -> String {
        let key = SymmetricKey(data: Data(secret.utf8))
        let signature = HMAC<SHA256>.authenticationCode(
            for: Data(userId.utf8),
            using: key
        )
        return Data(signature).map { String(format: "%02x", $0) }.joined()
    }
}
