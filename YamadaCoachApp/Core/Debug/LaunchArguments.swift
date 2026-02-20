import Foundation

/// Parse launch arguments for debug/development modes.
///
/// Supported arguments:
/// - `--mock-data`: Use mock data instead of real API calls
/// - `--screen <name>`: Navigate to specific screen on launch (home, chat, log, journey, settings, onboarding)
/// - `--mock-variant <name>`: Choose mock data variant (default, celebration, evening, onboarding)
/// - `--ui-testing`: Deterministic UI test mode (skip auth bootstrap, stable routing)
///
/// Example: `xcrun simctl launch booted com.yamadacoach.app --mock-data --screen chat`
#if DEBUG
  enum LaunchArguments {

    /// Whether mock data mode is active.
    static var isMockDataEnabled: Bool {
      ProcessInfo.processInfo.arguments.contains("--mock-data")
    }

    /// Target screen to navigate to on launch.
    static var targetScreen: String? {
      guard let idx = ProcessInfo.processInfo.arguments.firstIndex(of: "--screen"),
        idx + 1 < ProcessInfo.processInfo.arguments.count
      else {
        return nil
      }
      return ProcessInfo.processInfo.arguments[idx + 1]
    }

    /// Mock data variant to use.
    static var mockVariant: String {
      guard let idx = ProcessInfo.processInfo.arguments.firstIndex(of: "--mock-variant"),
        idx + 1 < ProcessInfo.processInfo.arguments.count
      else {
        return "default"
      }
      return ProcessInfo.processInfo.arguments[idx + 1]
    }

    /// Auto-login user ID for E2E testing (skips login screen).
    static var autoLoginUserId: String? {
      guard let idx = ProcessInfo.processInfo.arguments.firstIndex(of: "--auto-login"),
        idx + 1 < ProcessInfo.processInfo.arguments.count
      else {
        return nil
      }
      return ProcessInfo.processInfo.arguments[idx + 1]
    }

    /// Whether deterministic UI test mode is active.
    static var isUITesting: Bool {
      ProcessInfo.processInfo.arguments.contains("--ui-testing")
    }

    /// Whether to trigger notification permission priming on launch (debug/test only).
    static var shouldPrimeNotificationPermission: Bool {
      ProcessInfo.processInfo.arguments.contains("--request-notification-permission")
    }
  }
#endif
