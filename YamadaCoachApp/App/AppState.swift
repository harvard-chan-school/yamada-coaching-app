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
    let notificationManager: NotificationManager

    /// Dedicated URLSession for SSE streaming with extended timeout.
    let sseSession: URLSession

    // MARK: - Navigation

    var selectedTab: AppTab = .home
    var showOnboarding: Bool = false
    var showSettings: Bool = false
    var unreadCoachMessages: Int = 0

    // MARK: - Cross-screen State (§4.4/§6.1: MealLog → Home Coach Feedback Card)

    /// Set after meal confirmation to trigger Coach Feedback Card on Home.
    var lastMealFeedback: MealFeedback?

    /// User's meal context from `/state/home` (T135/T138/T157).
    /// Shared across MealLog for dynamic time detection, contextual prompts, and food search boosting.
    var mealContext: MealContext?

    struct MealFeedback: Sendable {
        let praiseMessage: String
        let dishNames: [String]
        let timestamp: Date
    }

    // MARK: - Debug

    #if DEBUG
    /// When true, views should use MockDataProvider instead of API calls.
    var isMockDataActive: Bool = false

    /// The mock variant to use (default, celebration, evening, onboarding).
    var mockVariant: String = "default"
    #endif

    // MARK: - Init

    init(configuration: APIConfiguration = .current) {
        self.apiConfiguration = configuration
        do {
            self.databaseManager = try DatabaseManager()
        } catch {
            fatalError("Failed to initialize database: \(error)")
        }
        self.tokenManager = TokenManager()

        let sseConfig = URLSessionConfiguration.default
        sseConfig.timeoutIntervalForRequest = 120
        sseConfig.timeoutIntervalForResource = 300
        self.sseSession = URLSession(configuration: sseConfig)

        self.apiClient = APIClient(configuration: configuration, tokenManager: tokenManager)
        self.eventLogger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)
        self.notificationManager = NotificationManager()
        self.notificationManager.configure(apiClient: apiClient, userId: configuration.userId, eventLogger: eventLogger)

        #if DEBUG
        if LaunchArguments.isMockDataEnabled {
            self.isMockDataActive = true
            self.mockVariant = LaunchArguments.mockVariant
        }
        if let autoUserId = LaunchArguments.autoLoginUserId {
            Task {
                await performAutoLogin(userId: autoUserId)
            }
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

    // MARK: - Debug Auto Login

    #if DEBUG
    /// Auto-login for E2E testing via `--auto-login <userId>` launch argument.
    private func performAutoLogin(userId: String) async {
        let token = AuthViewModel.computeHMACToken(
            userId: userId,
            secret: apiConfiguration.authSecret
        )
        do {
            let response = try await apiClient.authenticate(userId: userId, token: token)
            tokenManager.setTokens(access: response.accessToken, refresh: response.refreshToken)
            showOnboarding = false
        } catch {
            // Fallback: set a dev token directly so we can at least show the main UI
            tokenManager.setTokens(access: "dev-auto-login-token", refresh: "dev-auto-login-refresh")
            showOnboarding = false
        }
    }
    #endif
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
