import Foundation
import Observation

/// ViewModel for the Home screen.
///
/// stale-while-revalidate パターン:
/// 1. キャッシュ読出し → hit なら即表示、staleHit なら表示しつつバックグラウンドで更新
/// 2. API取得 → 成功時にキャッシュ保存
/// 3. miss の場合のみローディング表示
@MainActor
@Observable
final class HomeViewModel {
    var homeState: HomeState?
    var isLoading: Bool = false
    var isStaleData: Bool = false
    var error: String?
    var activeCelebration: (tier: CelebrationTier, message: String)?

    private static let cacheKey = "home"
    private static let cacheTTLSeconds = 300

    /// Default initializer — data loaded via loadInitial/refresh.
    init() {}

    /// Initializer with pre-loaded state (for previews and snapshot tests).
    init(preloaded: HomeState) {
        self.homeState = preloaded
    }

    /// Checks the current focus card for a celebration trigger and shows the overlay.
    func checkCelebrationTrigger() {
        guard let card = homeState?.todayFocusCard,
              card.cardType == "celebration",
              let text = card.content?["text"]?.stringValue else {
            return
        }

        let tierString = card.content?["celebration_tier"]?.stringValue ?? "warm"
        let tier: CelebrationTier = tierString == "grand" ? .grand : .warm
        activeCelebration = (tier, text)
    }

    func dismissCelebration() {
        activeCelebration = nil
    }

    // MARK: - Recovery Flow (§14.2 Setback Handling)

    /// Recovery state: detected when streak is broken or grace period is active.
    /// 4 stages: notification → Recovery Card on Home → simplified action → normalization.
    var isInRecoveryFlow: Bool {
        guard let state = homeState else { return false }
        // Check if backend sent a recovery card
        let hasRecoveryCard = state.focusCards?.contains { $0.cardType == "recovery" } == true
            || state.todayFocusCard?.cardType == "recovery"
        if hasRecoveryCard { return true }
        // Detect broken streak locally: streakDays == 0 means gap
        if state.streakDays == 0 { return true }
        return false
    }

    /// Generates a fallback recovery FocusCard when backend doesn't provide one.
    /// Returns nil if no recovery is needed or backend already provides it.
    func recoveryFallbackCard() -> FocusCard? {
        guard let state = homeState else { return nil }
        let hasRecoveryCard = state.focusCards?.contains { $0.cardType == "recovery" } == true
            || state.todayFocusCard?.cardType == "recovery"
        guard !hasRecoveryCard, state.streakDays == 0 else { return nil }

        var content: [String: AnyCodable] = [
            "text": .string("We noticed you took a break. That's perfectly fine."),
        ]
        if let rate = state.consistencyRate {
            content["consistency_rate"] = .string("\(Int(rate * 100))%")
        }

        return FocusCard(
            cardType: "recovery",
            priority: 100,
            content: content,
            actions: [
                CardAction(label: "Log one thing", eventType: "recovery_micro_task", style: "primary"),
            ]
        )
    }

    // MARK: - Bookend Time Logic (§4.3 Peak-End Rule)

    /// Determines whether the bookend should be shown based on time of day.
    ///
    /// - Morning Outlook: 5:00 – 11:59
    /// - Evening Review: 18:00 – 23:59
    /// - No bookend during afternoon (12:00 – 17:59)
    func shouldShowBookend(_ bookend: Bookend, at date: Date = .now) -> Bool {
        guard let type = bookend.type, type != "none" else { return false }

        let hour = Calendar.current.component(.hour, from: date)

        switch type {
        case "morning", "morning_outlook":
            return hour >= 5 && hour < 12
        case "evening", "evening_review":
            return hour >= 18 && hour < 24
        default:
            // Unknown types: show if backend sent them
            return true
        }
    }

    func loadInitial(appState: AppState) async {
        guard homeState == nil else { return }

        #if DEBUG
        if appState.isMockDataActive {
            loadMockData(variant: appState.mockVariant)
            return
        }
        #endif

        // キャッシュから読み出し
        let cacheResult = try? appState.databaseManager.loadCachedState(
            key: Self.cacheKey,
            as: HomeState.self
        )

        switch cacheResult {
        case .hit(let cached):
            homeState = cached
            return
        case .staleHit(let stale):
            // stale データを即表示し、バックグラウンドで更新
            homeState = stale
            isStaleData = true
            await fetchFromAPI(appState: appState)
        case .miss, nil:
            await fetchFromAPI(appState: appState)
        }
    }

    func refresh(appState: AppState) async {
        #if DEBUG
        if appState.isMockDataActive {
            loadMockData(variant: appState.mockVariant)
            return
        }
        #endif

        await fetchFromAPI(appState: appState)
    }

    // MARK: - Private

    private func fetchFromAPI(appState: AppState) async {
        isLoading = true
        error = nil
        do {
            let freshState = try await appState.apiClient.fetchHomeState()
            homeState = freshState
            isStaleData = false

            // Propagate meal context for MealLog (T135/T138/T157)
            appState.mealContext = freshState.mealContext

            // キャッシュに保存
            try? appState.databaseManager.cacheState(
                key: Self.cacheKey,
                userId: appState.apiConfiguration.userId,
                value: freshState,
                ttlSeconds: Self.cacheTTLSeconds
            )

            // Widget データ更新
            updateWidgetData(from: freshState)
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    private func updateWidgetData(from state: HomeState) {
        let habits = state.activeHabits ?? []
        let completed = habits.filter { $0.completedToday == true }.count
        WidgetDataManager.updateFromHomeState(
            mealsLogged: state.mealsLogged ?? 0,
            mealsTarget: state.mealsTarget ?? 3,
            habitsCompleted: completed,
            habitsTotal: habits.count,
            streakDays: state.streakDays ?? 0
        )
    }

    #if DEBUG
    private func loadMockData(variant: String) {
        switch variant {
        case "celebration":
            homeState = MockDataProvider.celebrationHomeState
        case "evening":
            homeState = MockDataProvider.eveningHomeState
        case "onboarding":
            homeState = MockDataProvider.onboardingIncomplete
        default:
            homeState = MockDataProvider.homeState
        }
    }
    #endif
}
