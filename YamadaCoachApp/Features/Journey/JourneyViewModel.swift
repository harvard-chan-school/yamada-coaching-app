import Foundation
import Observation

/// ViewModel for the Journey screen.
///
/// Manages data for Today/This Week/My Story tabs.
@MainActor
@Observable
final class JourneyViewModel {

    var todaySnapshot: TodaySnapshot?
    var weeklyTrends: WeeklyTrends?
    var myStory: MyStory?
    var isLoading = false
    var errorMessage: String?

    func loadData(appState: AppState) async {
        isLoading = true
        errorMessage = nil

        #if DEBUG
        if appState.isMockDataActive {
            todaySnapshot = MockDataProvider.todaySnapshot
            weeklyTrends = MockDataProvider.weeklyTrends
            myStory = MockDataProvider.myStory
            isLoading = false
            return
        }
        #endif

        // TODO: API integration — GET /state/page/journey
        isLoading = false
    }
}
