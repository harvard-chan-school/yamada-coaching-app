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

            // キャッシュに保存
            try? appState.databaseManager.cacheState(
                key: Self.cacheKey,
                userId: appState.apiConfiguration.userId,
                value: freshState,
                ttlSeconds: Self.cacheTTLSeconds
            )
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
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
