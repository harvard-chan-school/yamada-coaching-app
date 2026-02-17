import Foundation

/// Errors from API communication.
enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse(statusCode: Int)
    case decodingFailed(Error)
    case networkError(Error)
    case unauthorized
    case sessionExpired
    case serverError(statusCode: Int, message: String?)
    case timeout

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Invalid URL"
        case .invalidResponse(let code):
            "Unexpected response (status \(code))"
        case .decodingFailed(let error):
            "Failed to decode response: \(error.localizedDescription)"
        case .networkError(let error):
            "Network error: \(error.localizedDescription)"
        case .unauthorized:
            "Authentication required"
        case .sessionExpired:
            "Session expired — please sign in again"
        case .serverError(let code, let message):
            "Server error \(code): \(message ?? "Unknown")"
        case .timeout:
            "Request timed out"
        }
    }
}
