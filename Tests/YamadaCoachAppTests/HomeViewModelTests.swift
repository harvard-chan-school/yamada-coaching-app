import XCTest

@testable import YamadaCoachApp

@MainActor
// swiftlint:disable:next type_body_length
final class HomeViewModelTests: XCTestCase {

  // MARK: - Initial State

  func testInitialState() {
    let vm = HomeViewModel()
    XCTAssertNil(vm.homeState)
    XCTAssertFalse(vm.isLoading)
    XCTAssertNil(vm.error)
    XCTAssertNil(vm.activeCelebration)
  }

  func testPreloadedInit() {
    let state = MockDataProvider.homeState
    let vm = HomeViewModel(preloaded: state)
    XCTAssertNotNil(vm.homeState)
    XCTAssertEqual(vm.homeState?.userId, "mock_user_001")
  }

  // MARK: - Mock Data Loading

  func testLoadMockDataDefault() async {
    let appState = AppState()
    appState.isMockDataActive = true
    appState.mockVariant = "default"

    let vm = HomeViewModel()
    await vm.loadInitial(appState: appState)

    XCTAssertNotNil(vm.homeState)
    XCTAssertEqual(vm.homeState?.trustStage, "building")
    XCTAssertNotNil(vm.homeState?.greeting)
    XCTAssertNotNil(vm.homeState?.todayFocusCard)
    XCTAssertNotNil(vm.homeState?.activeHabits)
    XCTAssertEqual(vm.homeState?.activeHabits?.count, 3)
  }

  func testLoadMockDataCelebration() async {
    let appState = AppState()
    appState.isMockDataActive = true
    appState.mockVariant = "celebration"

    let vm = HomeViewModel()
    await vm.loadInitial(appState: appState)

    XCTAssertEqual(vm.homeState?.trustStage, "established")
    XCTAssertEqual(vm.homeState?.todayFocusCard?.cardType, "celebration")
  }

  func testLoadMockDataEvening() async {
    let appState = AppState()
    appState.isMockDataActive = true
    appState.mockVariant = "evening"

    let vm = HomeViewModel()
    await vm.loadInitial(appState: appState)

    XCTAssertEqual(vm.homeState?.bookend?.type, "evening")
    XCTAssertNotNil(vm.homeState?.bookend?.tomorrowTip)
  }

  func testLoadMockDataOnboarding() async {
    let appState = AppState()
    appState.isMockDataActive = true
    appState.mockVariant = "onboarding"

    let vm = HomeViewModel()
    await vm.loadInitial(appState: appState)

    XCTAssertEqual(vm.homeState?.trustStage, "exploring")
    XCTAssertEqual(vm.homeState?.onboardingState?.completed, false)
  }

  // MARK: - Refresh

  func testRefreshMockData() async {
    let appState = AppState()
    appState.isMockDataActive = true
    appState.mockVariant = "default"

    let vm = HomeViewModel()
    await vm.refresh(appState: appState)

    XCTAssertNotNil(vm.homeState)
  }

  func testLoadInitialWithStaleCacheAndAPIFailureKeepsCacheAndSetsError() async throws {
    let configuration = APIConfiguration(
      environment: .development,
      coachingBaseURL: URL(string: "http://127.0.0.1:9")!,
      mealAnalysisBaseURL: URL(string: "http://127.0.0.1:9")!,
      userId: "test_user_stale_failure",
      locale: "US",
      timezone: "UTC",
      authSecret: "test-secret"
    )
    let appState = AppState(configuration: configuration)
    appState.isMockDataActive = false

    let stale = MockDataProvider.homeState
    try appState.databaseManager.cacheState(
      key: "home",
      userId: configuration.userId,
      value: stale,
      ttlSeconds: 0
    )
    try await Task.sleep(for: .milliseconds(20))

    let viewModel = HomeViewModel()
    await viewModel.loadInitial(appState: appState)

    XCTAssertNotNil(viewModel.homeState)
    XCTAssertEqual(viewModel.homeState?.userId, stale.userId)
    XCTAssertTrue(viewModel.isStaleData)
    XCTAssertFalse(viewModel.isLoading)
    XCTAssertNotNil(viewModel.error)
  }

  func testServerMetaStaleHitShowsSavedDataIndicator() throws {
    let state = try decodeHomeState(
      """
      {
        "user_id": "meta_user",
        "state_meta": {
          "cache": {
            "status": "stale_hit",
            "refresh_reason": "ttl_expired",
            "ttl_seconds": 300
          }
        }
      }
      """
    )

    let viewModel = HomeViewModel(preloaded: state)
    XCTAssertTrue(viewModel.shouldShowCacheStatusIndicator)
    XCTAssertTrue(viewModel.shouldShowSavedDataIndicator)
    XCTAssertFalse(viewModel.shouldShowUpdateFailedIndicator)
    XCTAssertFalse(viewModel.shouldShowUpdatingIndicator)
  }

  func testServerMetaRefreshFailedShowsWarningIndicator() throws {
    let state = try decodeHomeState(
      """
      {
        "user_id": "meta_user",
        "state_meta": {
          "cache": {
            "status": "fallback",
            "refresh_reason": "refresh_failed",
            "ttl_seconds": 300
          }
        }
      }
      """
    )

    let viewModel = HomeViewModel(preloaded: state)
    XCTAssertTrue(viewModel.shouldShowCacheStatusIndicator)
    XCTAssertTrue(viewModel.shouldShowUpdateFailedIndicator)
    XCTAssertFalse(viewModel.shouldShowSavedDataIndicator)
  }

  func testServerMetaGeneratingShowsUpdatingIndicator() throws {
    let state = try decodeHomeState(
      """
      {
        "user_id": "meta_user",
        "state_meta": {
          "cache": {
            "status": "generating",
            "refresh_reason": "cache_miss",
            "refresh_mode": "async",
            "retry_after_ms": 2000,
            "ttl_seconds": 300
          }
        }
      }
      """
    )

    let viewModel = HomeViewModel(preloaded: state)
    XCTAssertTrue(viewModel.shouldShowCacheStatusIndicator)
    XCTAssertTrue(viewModel.shouldShowUpdatingIndicator)
    XCTAssertFalse(viewModel.shouldShowUpdateFailedIndicator)
  }

  func testOnboardingFallbackDoesNotShowFailureWarning() throws {
    let state = try decodeHomeState(
      """
      {
        "user_id": "meta_user",
        "state_meta": {
          "cache": {
            "status": "fallback",
            "refresh_reason": "onboarding_incomplete",
            "ttl_seconds": 300
          }
        }
      }
      """
    )

    let viewModel = HomeViewModel(preloaded: state)
    XCTAssertFalse(viewModel.shouldShowUpdateFailedIndicator)
    XCTAssertFalse(viewModel.shouldShowSavedDataIndicator)
    XCTAssertFalse(viewModel.shouldShowUpdatingIndicator)
    XCTAssertFalse(viewModel.shouldShowCacheStatusIndicator)
  }

  // MARK: - LoadInitial Skips When Already Loaded

  func testLoadInitialSkipsWhenPreloaded() async {
    let appState = AppState()
    appState.isMockDataActive = true
    appState.mockVariant = "default"

    let originalState = MockDataProvider.celebrationHomeState
    let vm = HomeViewModel(preloaded: originalState)
    await vm.loadInitial(appState: appState)

    // Should still have celebration state, not default
    XCTAssertEqual(vm.homeState?.todayFocusCard?.cardType, "celebration")
  }

  // MARK: - Celebration Trigger

  func testCelebrationTriggerGrand() {
    let state = MockDataProvider.celebrationHomeState
    let vm = HomeViewModel(preloaded: state)
    vm.checkCelebrationTrigger()

    XCTAssertNotNil(vm.activeCelebration)
    XCTAssertEqual(vm.activeCelebration?.tier, .grand)
    XCTAssertTrue(vm.activeCelebration?.message.contains("first full week") == true)
  }

  func testCelebrationTriggerNone() {
    let state = MockDataProvider.homeState
    let vm = HomeViewModel(preloaded: state)
    vm.checkCelebrationTrigger()

    // coach_feedback card — no celebration
    XCTAssertNil(vm.activeCelebration)
  }

  func testDismissCelebration() {
    let state = MockDataProvider.celebrationHomeState
    let vm = HomeViewModel(preloaded: state)
    vm.checkCelebrationTrigger()
    XCTAssertNotNil(vm.activeCelebration)

    vm.dismissCelebration()
    XCTAssertNil(vm.activeCelebration)
  }

  // MARK: - HomeState Sub-models

  func testHomeStateHasAllComponents() {
    let state = MockDataProvider.homeState
    XCTAssertNotNil(state.greeting)
    XCTAssertNotNil(state.todayFocusCard)
    XCTAssertNotNil(state.activeHabits)
    XCTAssertNotNil(state.bookend)
    XCTAssertNotNil(state.identityReinforcement)
    XCTAssertNotNil(state.proactiveSuggestion)
    XCTAssertNotNil(state.evidence)
    XCTAssertNotNil(state.rewards)
    XCTAssertNotNil(state.todos)
    XCTAssertNotNil(state.stateMeta)
  }

  func testHomeStateDecoding() throws {
    let json = """
      {
          "schema_version": "3.0",
          "user_id": "user_001",
          "trust_stage": "building",
          "greeting": {
              "text": "Hello!",
              "time_context": "morning"
          },
          "active_habits": [
              {
                  "habit_id": "H1",
                  "description": "Drink water",
                  "implementation_intention": {
                    "when": "After breakfast",
                    "what": "Drink one glass of water",
                    "where": "Kitchen"
                  },
                  "lifecycle_status": "active",
                  "progress": {
                    "completed_today": true,
                    "streak_days": 5,
                    "consistency_rate_7d": 0.71
                  }
              }
          ]
      }
      """.data(using: .utf8)!

    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let state = try decoder.decode(HomeState.self, from: json)

    XCTAssertEqual(state.schemaVersion, "3.0")
    XCTAssertEqual(state.userId, "user_001")
    XCTAssertEqual(state.trustStage, "building")
    XCTAssertEqual(state.greeting?.text, "Hello!")
    XCTAssertEqual(state.activeHabits?.count, 1)
    XCTAssertEqual(state.activeHabits?.first?.displayTitle, "Drink water")
    XCTAssertTrue(state.activeHabits?.first?.resolvedCompletedToday == true)
    XCTAssertEqual(state.activeHabits?.first?.progress?.streakDays, 5)
  }

  func testHomeStateMinimalDecoding() throws {
    let json = """
      {}
      """.data(using: .utf8)!

    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let state = try decoder.decode(HomeState.self, from: json)

    XCTAssertNil(state.schemaVersion)
    XCTAssertNil(state.greeting)
    XCTAssertNil(state.activeHabits)
  }

  // MARK: - Cache Integration

  func testCacheRoundTrip() throws {
    let db = try DatabaseManager(inMemory: true)
    let state = MockDataProvider.homeState

    try db.cacheState(key: "home", userId: "test", value: state, ttlSeconds: 300)
    let result: CacheResult<HomeState> = try db.loadCachedState(key: "home", as: HomeState.self)

    if case .hit(let cached) = result {
      XCTAssertEqual(cached.userId, state.userId)
      XCTAssertEqual(cached.trustStage, state.trustStage)
      XCTAssertEqual(cached.activeHabits?.count, state.activeHabits?.count)
    } else {
      XCTFail("Expected cache hit, got \(result)")
    }
  }

  func testCacheMiss() throws {
    let db = try DatabaseManager(inMemory: true)
    let result: CacheResult<HomeState> = try db.loadCachedState(
      key: "nonexistent", as: HomeState.self)

    if case .miss = result {
      XCTAssertTrue(true)
    } else {
      XCTFail("Expected cache miss")
    }
  }

  func testCacheExpiry() throws {
    let db = try DatabaseManager(inMemory: true)
    let state = MockDataProvider.homeState

    // TTL = 0 means immediately stale
    try db.cacheState(key: "home", userId: "test", value: state, ttlSeconds: 0)

    // Wait a tiny bit to ensure expiry
    Thread.sleep(forTimeInterval: 0.01)

    let result: CacheResult<HomeState> = try db.loadCachedState(key: "home", as: HomeState.self)

    if case .staleHit(let stale) = result {
      XCTAssertEqual(stale.userId, state.userId)
    } else {
      XCTFail("Expected stale hit, got \(result)")
    }
  }

  private func decodeHomeState(_ json: String) throws -> HomeState {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(HomeState.self, from: Data(json.utf8))
  }
}
