import Foundation
import Observation

/// Global application state — acts as the DI container and shared state root.
///
/// Injected into the SwiftUI environment via `.environment(appState)`.
/// All ViewModels receive dependencies through this object.
@MainActor
@Observable
final class AppState {

    // MARK: - Configuration

    let apiConfiguration: APIConfiguration

    // MARK: - Services

    let databaseManager: DatabaseManager
    let apiClient: APIClient
    let eventLogger: EventLogger
    let tokenManager: TokenManager

    // MARK: - Navigation

    var selectedTab: AppTab = .home
    var showOnboarding: Bool = false
    var showSettings: Bool = false

    // MARK: - Debug

    #if DEBUG
    /// When true, views should use MockDataProvider instead of API calls.
    var isMockDataActive: Bool = false

    /// The mock variant to use (default, celebration, evening, onboarding).
    var mockVariant: String = "default"
    #endif

    // MARK: - Init

    init(configuration: APIConfiguration = .development) {
        self.apiConfiguration = configuration
        do {
            self.databaseManager = try DatabaseManager()
        } catch {
            fatalError("Failed to initialize database: \(error)")
        }
        self.tokenManager = TokenManager()
        self.apiClient = APIClient(configuration: configuration, tokenManager: tokenManager)
        self.eventLogger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        #if DEBUG
        if LaunchArguments.isMockDataEnabled {
            self.isMockDataActive = true
            self.mockVariant = LaunchArguments.mockVariant
        }
        if let screen = LaunchArguments.targetScreen {
            navigateToScreen(screen)
        }
        #endif
    }

    // MARK: - Session Management

    /// Clears authentication state and navigates to onboarding.
    func handleSessionExpired() {
        tokenManager.clearTokens()
        showOnboarding = true
        showSettings = false
        selectedTab = .home
    }

    // MARK: - Deep Link Navigation

    func handleDeepLink(_ url: URL) {
        guard url.scheme == "yamadacoach" else { return }
        let screen = url.host ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        navigateToScreen(screen)
    }

    func navigateToScreen(_ screen: String) {
        switch screen {
        case "home":
            selectedTab = .home
            showOnboarding = false
            showSettings = false
        case "chat", "coach":
            selectedTab = .coach
            showOnboarding = false
            showSettings = false
        case "log":
            selectedTab = .log
            showOnboarding = false
            showSettings = false
        case "journey":
            selectedTab = .journey
            showOnboarding = false
            showSettings = false
        case "settings":
            showOnboarding = false
            showSettings = true
        case "onboarding":
            showOnboarding = true
            showSettings = false
        default:
            break
        }
    }
}

// MARK: - Tab Definition

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case log
    case coach
    case journey

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .log: "Log"
        case .coach: "Coach"
        case .journey: "Journey"
        }
    }

    var icon: String {
        switch self {
        case .home: "house.fill"
        case .log: "plus.circle.fill"
        case .coach: "bubble.left.and.bubble.right.fill"
        case .journey: "chart.line.uptrend.xyaxis"
        }
    }
}
