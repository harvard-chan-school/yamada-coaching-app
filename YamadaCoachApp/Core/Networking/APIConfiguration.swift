import Foundation

/// Build environment for API configuration.
enum AppEnvironment: String, Sendable {
    case development
    case staging
    case production

    static var current: AppEnvironment {
        #if PRODUCTION
        return .production
        #elseif STAGING
        return .staging
        #else
        return .development
        #endif
    }
}

/// API connection configuration.
///
/// Uses build-time compiler flags to select the correct environment:
/// - `DEBUG` (default) → `.development` (localhost)
/// - `STAGING` → `.staging` (staging server)
/// - `PRODUCTION` → `.production` (production server)
struct APIConfiguration: Sendable {
    let environment: AppEnvironment
    let coachingBaseURL: URL
    let mealAnalysisBaseURL: URL
    let userId: String
    let locale: String
    let timezone: String

    /// HMAC auth secret matching the backend's `RND_AUTH_SECRET`.
    /// Per-environment to avoid leaking production secrets in dev builds.
    let authSecret: String

    /// Returns the configuration matching the current build environment.
    static var current: APIConfiguration {
        switch AppEnvironment.current {
        case .development: return .development
        case .staging: return .staging
        case .production: return .production
        }
    }

    // MARK: - Environment Configs

    /// The local network IP of the development Mac.
    /// Change this to your Mac's current IP (check with `ipconfig getifaddr en0`).
    private static let devHost = "192.168.11.40"

    static let development = APIConfiguration(
        environment: .development,
        coachingBaseURL: URL(string: "http://\(devHost):8000")!,
        mealAnalysisBaseURL: URL(string: "http://\(devHost):8001")!,
        userId: "dev_user_001",
        locale: "US",
        timezone: TimeZone.current.identifier,
        authSecret: "dev-secret-key-yamada-2026"
    )

    static let staging = APIConfiguration(
        environment: .staging,
        coachingBaseURL: URL(string: "https://staging-api.yamadacoach.com")!,
        mealAnalysisBaseURL: URL(string: "https://staging-meal-api.yamadacoach.com")!,
        userId: "",
        locale: "US",
        timezone: TimeZone.current.identifier,
        authSecret: ProcessInfo.processInfo.environment["RND_AUTH_SECRET"] ?? ""
    )

    static let production = APIConfiguration(
        environment: .production,
        coachingBaseURL: URL(string: "https://api.yamadacoach.com")!,
        mealAnalysisBaseURL: URL(string: "https://meal-api.yamadacoach.com")!,
        userId: "",
        locale: "US",
        timezone: TimeZone.current.identifier,
        authSecret: ProcessInfo.processInfo.environment["RND_AUTH_SECRET"] ?? ""
    )

    /// Returns true if this is a development build.
    var isDevelopment: Bool { environment == .development }
}
