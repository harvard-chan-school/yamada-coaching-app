import Foundation
import Observation

/// ViewModel for the Journey screen.
///
/// Manages data for Today/This Week/My Story tabs.
/// Uses stale-while-revalidate caching pattern (same as HomeViewModel).
@MainActor
@Observable
final class JourneyViewModel {

    var todaySnapshot: TodaySnapshot?
    var weeklyTrends: WeeklyTrends?
    var myStory: MyStory?
    var isLoading = false
    var errorMessage: String?

    private static let cacheKey = "journey"
    private static let cacheTTLSeconds = 300

    /// Default initializer.
    init() {}

    /// Initializer with pre-loaded data (for previews and snapshot tests).
    init(preloaded: JourneyPageResponse) {
        self.todaySnapshot = preloaded.todaySnapshot
        self.weeklyTrends = preloaded.weeklyTrends
        self.myStory = preloaded.myStory
    }

    func loadData(appState: AppState) async {
        guard todaySnapshot == nil && weeklyTrends == nil && myStory == nil else { return }

        #if DEBUG
        if appState.isMockDataActive {
            todaySnapshot = MockDataProvider.todaySnapshot
            weeklyTrends = MockDataProvider.weeklyTrends
            myStory = MockDataProvider.myStory
            return
        }
        #endif

        // キャッシュから読み出し
        let cacheResult = try? appState.databaseManager.loadCachedState(
            key: Self.cacheKey,
            as: JourneyPageResponse.self
        )

        switch cacheResult {
        case .hit(let cached):
            applyResponse(cached)
        case .staleHit(let stale):
            applyResponse(stale)
            await fetchFromAPI(appState: appState)
        case .miss, nil:
            await fetchFromAPI(appState: appState)
        }
    }

    func refresh(appState: AppState) async {
        #if DEBUG
        if appState.isMockDataActive {
            todaySnapshot = MockDataProvider.todaySnapshot
            weeklyTrends = MockDataProvider.weeklyTrends
            myStory = MockDataProvider.myStory
            return
        }
        #endif

        await fetchFromAPI(appState: appState)
    }

    // MARK: - Private

    private func fetchFromAPI(appState: AppState) async {
        isLoading = true
        errorMessage = nil
        do {
            let response = try await appState.apiClient.fetchJourneyPage()
            applyResponse(response)

            try? appState.databaseManager.cacheState(
                key: Self.cacheKey,
                userId: appState.apiConfiguration.userId,
                value: response,
                ttlSeconds: Self.cacheTTLSeconds
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func applyResponse(_ response: JourneyPageResponse) {
        todaySnapshot = response.todaySnapshot
        weeklyTrends = response.weeklyTrends
        myStory = response.myStory
    }
}
