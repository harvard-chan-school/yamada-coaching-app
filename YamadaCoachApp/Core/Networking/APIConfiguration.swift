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

  /// Development backend host.
  ///
  /// Resolution priority:
  /// 1. `YAMADA_DEV_HOST` env var (Scheme launch environment)
  /// 2. `UserDefaults["dev_api_host"]`
  /// 3. fallback loopback host for simulator-local development
  private static var devHost: String {
    let env = ProcessInfo.processInfo.environment["YAMADA_DEV_HOST"]?
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if let env, !env.isEmpty {
      UserDefaults.standard.set(env, forKey: "dev_api_host")
      return env
    }

    let saved = UserDefaults.standard.string(forKey: "dev_api_host")?
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if let saved, !saved.isEmpty {
      return saved
    }

    // Safe default for local simulator. Real-device runs should set YAMADA_DEV_HOST.
    return "127.0.0.1"
  }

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
