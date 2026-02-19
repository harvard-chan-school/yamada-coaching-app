import XCTest
@testable import YamadaCoachApp

@MainActor
final class JourneyViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = JourneyViewModel()
        XCTAssertNil(vm.todaySnapshot)
        XCTAssertNil(vm.weeklyTrends)
        XCTAssertNil(vm.myStory)
        XCTAssertFalse(vm.isLoading)
        XCTAssertNil(vm.errorMessage)
    }

    func testPreloadedInit() {
        let response = JourneyPageResponse(
            todaySnapshot: MockDataProvider.todaySnapshot,
            weeklyTrends: MockDataProvider.weeklyTrends,
            myStory: MockDataProvider.myStory
        )
        let vm = JourneyViewModel(preloaded: response)
        XCTAssertNotNil(vm.todaySnapshot)
        XCTAssertNotNil(vm.weeklyTrends)
        XCTAssertNotNil(vm.myStory)
    }

    // MARK: - Mock Data Loading

    func testLoadMockData() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = JourneyViewModel()
        await vm.loadData(appState: appState)

        XCTAssertNotNil(vm.todaySnapshot)
        XCTAssertNotNil(vm.weeklyTrends)
        XCTAssertNotNil(vm.myStory)
    }

    func testLoadDataSkipsWhenPreloaded() async {
        let snapshot = TodaySnapshot(
            mealsLogged: 99, mealsTarget: 99,
            habitsCompleted: nil, habitsTotal: nil,
            coachNote: "custom", caloriesConsumed: nil,
            caloriesTarget: nil, macros: nil
        )
        let response = JourneyPageResponse(
            todaySnapshot: snapshot,
            weeklyTrends: nil,
            myStory: nil
        )

        let appState = AppState()
        appState.isMockDataActive = true

        let vm = JourneyViewModel(preloaded: response)
        await vm.loadData(appState: appState)

        // Should still have custom data, not mock
        XCTAssertEqual(vm.todaySnapshot?.mealsLogged, 99)
        XCTAssertEqual(vm.todaySnapshot?.coachNote, "custom")
    }

    func testRefreshMockData() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = JourneyViewModel()
        await vm.refresh(appState: appState)

        XCTAssertNotNil(vm.todaySnapshot)
        XCTAssertNotNil(vm.weeklyTrends)
        XCTAssertNotNil(vm.myStory)
    }

    // MARK: - Today Snapshot Details

    func testTodaySnapshotMockValues() {
        let snapshot = MockDataProvider.todaySnapshot
        XCTAssertEqual(snapshot.mealsLogged, 2)
        XCTAssertEqual(snapshot.mealsTarget, 3)
        XCTAssertNotNil(snapshot.coachNote)
        XCTAssertNotNil(snapshot.macros)
        XCTAssertNotNil(snapshot.caloriesConsumed)
        XCTAssertNotNil(snapshot.caloriesTarget)
    }

    func testMacroSummaryValues() {
        let macros = MockDataProvider.todaySnapshot.macros!
        XCTAssertNotNil(macros.proteinG)
        XCTAssertNotNil(macros.fatG)
        XCTAssertNotNil(macros.carbsG)
    }

    // MARK: - Weekly Trends Details

    func testWeeklyTrendsMockValues() {
        let trends = MockDataProvider.weeklyTrends
        XCTAssertNotNil(trends.days)
        XCTAssertEqual(trends.days?.count, 7)
        XCTAssertNotNil(trends.weeklyWin)
        XCTAssertNotNil(trends.streakCurrent)
    }

    func testDayStatusIdentifiable() {
        let day = DayStatus(dayLabel: "Mon", logged: true, habitsCompleted: true, isToday: false)
        XCTAssertEqual(day.id, "Mon")
    }

    func testWeightTrend() {
        let trend = MockDataProvider.weeklyTrends.weightTrend
        XCTAssertNotNil(trend)
        XCTAssertNotNil(trend?.direction)
        XCTAssertNotNil(trend?.changeLbs)
    }

    // MARK: - My Story Details

    func testMyStoryMockValues() {
        let story = MockDataProvider.myStory
        XCTAssertNotNil(story.chapters)
        XCTAssertEqual(story.chapters?.count, 5)
        XCTAssertNotNil(story.milestones)
        XCTAssertEqual(story.totalDaysActive, 22)
    }

    func testStoryChapterIdentifiable() {
        let chapter = StoryChapter(
            chapterId: "CH-001", weekNumber: 1,
            title: "Test", narrative: "Narrative", isCurrentWeek: false, chapterType: nil
        )
        XCTAssertEqual(chapter.id, "CH-001")
    }

    func testMilestoneIdentifiable() {
        let milestone = Milestone(
            milestoneId: "MS-001", milestoneType: nil, title: "Test",
            description: "Desc", achievedAt: nil,
            isAchieved: true, progressCurrent: nil, progressTarget: nil
        )
        XCTAssertEqual(milestone.id, "MS-001")
    }

    func testMilestonesAchievementCount() {
        let milestones = MockDataProvider.myStory.milestones!
        let achieved = milestones.filter { $0.isAchieved == true }
        XCTAssertEqual(achieved.count, 3)

        let inProgress = milestones.filter { $0.isAchieved == false }
        XCTAssertEqual(inProgress.count, 1)
    }

    // MARK: - JSON Decoding

    func testTodaySnapshotDecoding() throws {
        let json = """
        {
            "meals_logged": 2,
            "meals_target": 3,
            "habits_completed": 4,
            "habits_total": 5,
            "coach_note": "Great job!",
            "calories_consumed": 1500,
            "calories_target": 2000,
            "macros": {
                "protein_g": 80.0,
                "fat_g": 50.0,
                "carbs_g": 200.0
            }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let snapshot = try decoder.decode(TodaySnapshot.self, from: json)

        XCTAssertEqual(snapshot.mealsLogged, 2)
        XCTAssertEqual(snapshot.mealsTarget, 3)
        XCTAssertEqual(snapshot.coachNote, "Great job!")
        XCTAssertEqual(snapshot.macros?.proteinG, 80.0)
    }

    func testWeeklyTrendsDecoding() throws {
        let json = """
        {
            "days": [
                {"day_label": "Mon", "logged": true, "habits_completed": true, "is_today": false}
            ],
            "weekly_win": "3-day streak!",
            "weekly_tip": "Try more water",
            "streak_current": 3,
            "weight_trend": {
                "direction": "down",
                "change_lbs": -0.5,
                "period_days": 7
            }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let trends = try decoder.decode(WeeklyTrends.self, from: json)

        XCTAssertEqual(trends.days?.count, 1)
        XCTAssertEqual(trends.weeklyWin, "3-day streak!")
        XCTAssertEqual(trends.streakCurrent, 3)
        XCTAssertEqual(trends.weightTrend?.direction, "down")
    }

    func testMyStoryDecoding() throws {
        let json = """
        {
            "chapters": [
                {
                    "chapter_id": "CH-001",
                    "week_number": 1,
                    "title": "The Beginning",
                    "narrative": "Your journey starts here.",
                    "is_current_week": false
                }
            ],
            "milestones": [
                {
                    "milestone_id": "MS-001",
                    "title": "First Log",
                    "description": "Logged your first meal",
                    "achieved_at": "2026-02-10T10:00:00Z",
                    "is_achieved": true
                }
            ],
            "total_days_active": 10
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let story = try decoder.decode(MyStory.self, from: json)

        XCTAssertEqual(story.chapters?.count, 1)
        XCTAssertEqual(story.chapters?.first?.title, "The Beginning")
        XCTAssertEqual(story.milestones?.count, 1)
        XCTAssertEqual(story.milestones?.first?.isAchieved, true)
        XCTAssertEqual(story.totalDaysActive, 10)
    }

    func testJourneyPageResponseDecoding() throws {
        let json = """
        {
            "today_snapshot": {
                "meals_logged": 1,
                "meals_target": 3
            },
            "weekly_trends": {
                "streak_current": 5
            },
            "my_story": {
                "total_days_active": 15
            }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(JourneyPageResponse.self, from: json)

        XCTAssertEqual(response.todaySnapshot?.mealsLogged, 1)
        XCTAssertEqual(response.weeklyTrends?.streakCurrent, 5)
        XCTAssertEqual(response.myStory?.totalDaysActive, 15)
    }

    func testMinimalDecoding() throws {
        let json = "{}".data(using: .utf8)!
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(JourneyPageResponse.self, from: json)

        XCTAssertNil(response.todaySnapshot)
        XCTAssertNil(response.weeklyTrends)
        XCTAssertNil(response.myStory)
    }

    // MARK: - Cache Integration

    func testCacheRoundTrip() throws {
        let db = try DatabaseManager(inMemory: true)
        let response = JourneyPageResponse(
            todaySnapshot: MockDataProvider.todaySnapshot,
            weeklyTrends: MockDataProvider.weeklyTrends,
            myStory: MockDataProvider.myStory
        )

        try db.cacheState(key: "journey", userId: "test", value: response, ttlSeconds: 300)
        let result: CacheResult<JourneyPageResponse> = try db.loadCachedState(
            key: "journey", as: JourneyPageResponse.self
        )

        if case .hit(let cached) = result {
            XCTAssertEqual(cached.todaySnapshot?.mealsLogged, 2)
            XCTAssertEqual(cached.weeklyTrends?.streakCurrent, 5)
            XCTAssertEqual(cached.myStory?.totalDaysActive, 22)
        } else {
            XCTFail("Expected cache hit, got \(result)")
        }
    }

    func testCacheExpiry() throws {
        let db = try DatabaseManager(inMemory: true)
        let response = JourneyPageResponse(
            todaySnapshot: MockDataProvider.todaySnapshot,
            weeklyTrends: nil,
            myStory: nil
        )

        try db.cacheState(key: "journey", userId: "test", value: response, ttlSeconds: 0)
        Thread.sleep(forTimeInterval: 0.01)

        let result: CacheResult<JourneyPageResponse> = try db.loadCachedState(
            key: "journey", as: JourneyPageResponse.self
        )

        if case .staleHit(let stale) = result {
            XCTAssertEqual(stale.todaySnapshot?.mealsLogged, 2)
        } else {
            XCTFail("Expected stale hit, got \(result)")
        }
    }
}
