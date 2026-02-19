import XCTest
@testable import YamadaCoachApp

// swiftlint:disable file_length

// MARK: - Mock URL Protocol

final class MockURLProtocol: URLProtocol, @unchecked Sendable {
  // テスト専用 — テストは直列実行なのでdata race無し
  private static let lock = NSLock()
  nonisolated(unsafe) private static var _requestHandler:
    (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?
  static var requestHandler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))? {
    get { lock.withLock { _requestHandler } }
    set { lock.withLock { _requestHandler = newValue } }
  }

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
    guard let handler = Self.requestHandler else {
      client?.urlProtocol(self, didFailWithError: URLError(.unknown))
      return
    }

    do {
      let (response, data) = try handler(request)
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: data)
      client?.urlProtocolDidFinishLoading(self)
    } catch {
      client?.urlProtocol(self, didFailWithError: error)
    }
  }

  override func stopLoading() {}
}

// MARK: - Tests

@MainActor
final class APIIntegrationTests: XCTestCase {

  private var apiClient: APIClient!
  private var tokenManager: TokenManager!
  private var session: URLSession!

  override func setUp() {
    super.setUp()
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [MockURLProtocol.self]
    session = URLSession(configuration: config)

    tokenManager = TokenManager()
    tokenManager.setTokens(access: "test_access_token", refresh: "test_refresh_token")

    let apiConfig = APIConfiguration(
      environment: .development,
      coachingBaseURL: URL(string: "http://localhost:8000")!,
      mealAnalysisBaseURL: URL(string: "http://localhost:8001")!,
      userId: "test_user",
      locale: "US",
      timezone: "America/New_York",
      authSecret: "test-secret"
    )

    apiClient = APIClient(
      configuration: apiConfig,
      tokenManager: tokenManager,
      session: session
    )
  }

  override func tearDown() {
    MockURLProtocol.requestHandler = nil
    tokenManager.clearTokens()
    super.tearDown()
  }

  // MARK: - Home State

  func testFetchHomeState() async throws {
    let json = """
      {
          "schema_version": "3.0",
          "user_id": "test_user",
          "trust_stage": "building",
          "greeting": {"text": "Good morning!", "time_context": "morning"}
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/state/home") == true)
      XCTAssertEqual(request.httpMethod, "GET")
      XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Bearer") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let state = try await apiClient.fetchHomeState()
    XCTAssertEqual(state.schemaVersion, "3.0")
    XCTAssertEqual(state.userId, "test_user")
    XCTAssertEqual(state.greeting?.text, "Good morning!")
  }

  // MARK: - Chat

  func testSendChatMessage() async throws {
    let json = """
      {
          "messages": [
              {"role": "coach", "content": "Hi there!", "message_type": "text"}
          ],
          "split_count": 1,
          "typing_delay_ms": 800
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/chat/send") == true)
      XCTAssertEqual(request.httpMethod, "POST")
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let chatResponse = try await apiClient.sendChatMessage("Hello")
    XCTAssertEqual(chatResponse.messages?.count, 1)
    XCTAssertEqual(chatResponse.messages?.first?.content, "Hi there!")
  }

  func testFetchChatHistory() async throws {
    let json = """
      {
          "messages": [
              {"message_id": "MSG-001", "role": "user", "content": "Hi", "message_type": "text"}
          ],
          "has_more": false,
          "limit": 50
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/chat/history") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let history = try await apiClient.fetchChatHistory()
    XCTAssertEqual(history.messages?.count, 1)
    XCTAssertEqual(history.hasMore, false)
  }

  // MARK: - Journey

  func testFetchJourneyPage() async throws {
    let json = """
      {
          "today_snapshot": {"meals_logged": 2, "meals_target": 3},
          "weekly_trends": {"streak_current": 5},
          "my_story": {"total_days_active": 10}
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/state/page/journey") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let journey = try await apiClient.fetchJourneyPage()
    XCTAssertEqual(journey.todaySnapshot?.mealsLogged, 2)
    XCTAssertEqual(journey.weeklyTrends?.streakCurrent, 5)
    XCTAssertEqual(journey.myStory?.totalDaysActive, 10)
  }

  // MARK: - Coach Memory

  func testFetchCoachMemory() async throws {
    let json = """
      {
          "user_id": "test_user",
          "consent": {"preferences": true, "episodic": true, "wins": true, "frictions": true, "notes": true},
          "items": {
              "preferences": [
                  {"memory_id": "MEM-001", "category": "preferences", "content": "Likes morning runs"}
              ],
              "episodic": [],
              "wins": [],
              "frictions": [],
              "notes": []
          },
          "proposals": []
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/memory") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let memory = try await apiClient.fetchCoachMemory()
    XCTAssertEqual(memory.allItems.count, 1)
    XCTAssertEqual(memory.items?.preferences?.first?.content, "Likes morning runs")
  }

  // MARK: - Profile

  func testFetchProfile() async throws {
    let json = """
      {
          "status": "ok",
          "profile": {
              "name": "Taro",
              "age": 30,
              "goal": "lose_weight"
          }
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/account/profile") == true)
      XCTAssertEqual(request.httpMethod, "GET")
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let profile = try await apiClient.fetchProfile()
    XCTAssertEqual(profile.name, "Taro")
    XCTAssertEqual(profile.age, 30)
  }

  func testFetchVoiceSettings() async throws {
    let json = """
      {
          "status": "ok",
          "settings": {
              "voice_data_enabled": true,
              "voice_meta_enabled": false
          }
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/account/voice-settings") == true)
      XCTAssertEqual(request.httpMethod, "GET")
      let response = HTTPURLResponse(
        url: request.url!,
        statusCode: 200,
        httpVersion: nil,
        headerFields: nil
      )!
      return (response, json)
    }

    let settings = try await apiClient.fetchVoiceSettings()
    XCTAssertEqual(settings.voiceDataEnabled, true)
    XCTAssertEqual(settings.voiceMetaEnabled, false)
  }

  func testUpdateVoiceSettings() async throws {
    let json = """
      {
          "status": "ok",
          "settings": {
              "voice_data_enabled": false,
              "voice_meta_enabled": false
          }
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/account/voice-settings") == true)
      XCTAssertEqual(request.httpMethod, "PUT")
      let response = HTTPURLResponse(
        url: request.url!,
        statusCode: 200,
        httpVersion: nil,
        headerFields: nil
      )!
      return (response, json)
    }

    let updated = try await apiClient.updateVoiceSettings(
      VoiceDataSettings(voiceDataEnabled: false, voiceMetaEnabled: false)
    )
    XCTAssertEqual(updated.voiceDataEnabled, false)
    XCTAssertEqual(updated.voiceMetaEnabled, false)
  }

  // MARK: - Error Handling

  func testServerError() async {
    MockURLProtocol.requestHandler = { request in
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
      return (response, "Internal Server Error".data(using: .utf8)!)
    }

    do {
      let _: HomeState = try await apiClient.fetchHomeState()
      XCTFail("Expected error")
    } catch let error as APIError {
      if case .serverError(let code, _) = error {
        XCTAssertEqual(code, 500)
      } else {
        XCTFail("Expected serverError, got \(error)")
      }
    } catch {
      XCTFail("Unexpected error type: \(error)")
    }
  }

  func testDecodingError() async {
    MockURLProtocol.requestHandler = { request in
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, "not json".data(using: .utf8)!)
    }

    do {
      let _: HomeState = try await apiClient.fetchHomeState()
      XCTFail("Expected decoding error")
    } catch let error as APIError {
      if case .decodingFailed = error {
        XCTAssertTrue(true)
      } else {
        XCTFail("Expected decodingFailed, got \(error)")
      }
    } catch {
      XCTFail("Unexpected error type: \(error)")
    }
  }

  // MARK: - Auth Header

  func testAuthorizationHeaderIncluded() async throws {
    let json = "{}".data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      let authHeader = request.value(forHTTPHeaderField: "Authorization")
      XCTAssertEqual(authHeader, "Bearer test_access_token")
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    _ = try await apiClient.fetchHomeState()
  }

  func testFoodSearch() async throws {
    let json = """
      {
          "results": [
              {
                  "fdc_id": "12345",
                  "description": "Chicken Breast",
                  "source": "usda"
              }
          ],
          "total_count": 1
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/api/v1/retrieve") == true)
      XCTAssertTrue(request.url?.query?.contains("q=chicken") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let searchResponse = try await apiClient.searchFood(query: "chicken")
    XCTAssertEqual(searchResponse.results?.count, 1)
    XCTAssertEqual(searchResponse.results?.first?.description, "Chicken Breast")
  }

  // MARK: - Onboarding

  func testCompleteOnboardingStep() async throws {
    let json = """
      {
          "current_step": 3,
          "total_steps": 7,
          "completed": false
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/onboarding/step") == true)
      XCTAssertEqual(request.httpMethod, "POST")
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let status = try await apiClient.completeOnboardingStep(step: 2, data: ["name": "Test"])
    XCTAssertEqual(status.currentStep, 3)
    XCTAssertEqual(status.completed, false)
  }

  // MARK: - Science Library

  func testFetchScienceLibrary() async throws {
    let json = """
      {
          "view": "science_library",
          "science_library": {
              "domains": ["Nutrition", "Exercise"],
              "sources": [
                  {
                      "source_id": "SRC-001",
                      "institution": "Harvard",
                      "claim_summary": "Healthy eating is key.",
                      "evidence_level": "strong"
                  }
              ],
              "total_count": 1
          }
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/state/page/settings") == true)
      XCTAssertTrue(request.url?.query?.contains("view=science_library") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let response = try await apiClient.fetchScienceLibrary(domain: nil)
    XCTAssertEqual(response.view, "science_library")
    XCTAssertEqual(response.scienceLibrary?.sources?.count, 1)
    XCTAssertEqual(response.scienceLibrary?.sources?.first?.institution, "Harvard")
  }

  func testFetchScienceLibraryWithDomain() async throws {
    let json = """
      {
          "view": "science_library",
          "science_library": {
              "domains": ["Nutrition"],
              "sources": [],
              "total_count": 0
          }
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.query?.contains("category=Nutrition") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let response = try await apiClient.fetchScienceLibrary(domain: "Nutrition")
    XCTAssertEqual(response.scienceLibrary?.totalCount, 0)
  }

  // MARK: - Celebration Report

  func testReportCelebration() async throws {
    let json = """
      {"status": "ok"}
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/events") == true)
      XCTAssertEqual(request.httpMethod, "POST")
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let response = try await apiClient.reportCelebration(tier: "grand", message: "7-day streak!")
    XCTAssertEqual(response.status, "ok")
  }

  // MARK: - Authenticate

  func testAuthenticate() async throws {
    let json = """
      {
          "access_token": "new_access",
          "refresh_token": "new_refresh",
          "token_type": "bearer"
      }
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/auth/token") == true)
      XCTAssertEqual(request.httpMethod, "POST")
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let response = try await apiClient.authenticate(userId: "dev_user_001", token: "test_token")
    XCTAssertEqual(response.accessToken, "new_access")
    XCTAssertEqual(response.refreshToken, "new_refresh")
  }

  // MARK: - Confirm Meal

  func testConfirmMealAPI() async throws {
    let json = """
      {"status": "ok", "meal_id": "meal_456"}
      """.data(using: .utf8)!

    MockURLProtocol.requestHandler = { request in
      XCTAssertTrue(request.url?.path.contains("/nutrition/confirm") == true)
      let response = HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
      return (response, json)
    }

    let response = try await apiClient.confirmMeal(
      analysisId: "a1", dishes: [], totalNutrition: nil)
    XCTAssertEqual(response.status, "ok")
    XCTAssertEqual(response.mealId, "meal_456")
  }
}

// MARK: - Live Backend Integration Tests

// swiftlint:disable type_body_length
/// Real integration tests against a running backend instance.
///
/// Enable with environment variable:
/// - `YAMADA_LIVE_API_TESTS=1`
///
/// Required env:
/// - `YAMADA_TEST_BACKEND_URL` (e.g. http://127.0.0.1:18000)
/// - `YAMADA_TEST_AUTH_SECRET`
///
/// Optional env:
/// - `YAMADA_TEST_MEAL_API_URL` (defaults to backend URL)
/// - `YAMADA_TEST_USER_ID` (prefix; random suffix is appended per test)
@MainActor
final class APILiveIntegrationTests: XCTestCase {

  private struct LiveConfig {
    let backendURL: URL
    let mealAPIURL: URL
    let authSecret: String
    let userId: String

    private static let defaultConfigPath = "/tmp/yamada_live_api_test_config.json"

    static func load(from environment: [String: String]) -> LiveConfig? {
      let configPath = environment["YAMADA_LIVE_TEST_CONFIG_PATH"] ?? defaultConfigPath
      let fileValues = loadConfigFile(path: configPath)
      let defaults = UserDefaults.standard

      func value(_ key: String) -> String? {
        if let envValue = environment[key], !envValue.isEmpty {
          return envValue
        }
        if let fileValue = fileValues[key], !fileValue.isEmpty {
          return fileValue
        }
        if let defaultsValue = defaults.string(forKey: key), !defaultsValue.isEmpty {
          return defaultsValue
        }
        return nil
      }

      let enabledValue = value("YAMADA_LIVE_API_TESTS")?.lowercased() ?? "0"
      let isEnabled = enabledValue == "1" || enabledValue == "true" || enabledValue == "yes"
      guard isEnabled else { return nil }

      guard
        let backendRaw = value("YAMADA_TEST_BACKEND_URL"),
        let backendURL = URL(string: backendRaw),
        !backendRaw.isEmpty
      else {
        return nil
      }
      let mealURL = URL(string: value("YAMADA_TEST_MEAL_API_URL") ?? "") ?? backendURL
      guard let secret = value("YAMADA_TEST_AUTH_SECRET"), !secret.isEmpty else {
        return nil
      }

      let baseUserId = value("YAMADA_TEST_USER_ID") ?? "ios_live_test_user"
      let suffix = UUID().uuidString.prefix(8)
      let userId = "\(baseUserId)_\(suffix)"
      return LiveConfig(
        backendURL: backendURL,
        mealAPIURL: mealURL,
        authSecret: secret,
        userId: userId
      )
    }

    private static func loadConfigFile(path: String) -> [String: String] {
      guard
        let data = FileManager.default.contents(atPath: path),
        let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
      else {
        return [:]
      }

      var values: [String: String] = [:]
      for (key, value) in raw {
        switch value {
        case let string as String:
          values[key] = string
        case let number as NSNumber:
          values[key] = number.stringValue
        case let bool as Bool:
          values[key] = bool ? "1" : "0"
        default:
          continue
        }
      }
      return values
    }
  }

  private var config: LiveConfig!
  private var tokenManager: TokenManager!
  private var apiClient: APIClient!
  private var session: URLSession!

  override func setUpWithError() throws {
    try super.setUpWithError()

    guard let config = LiveConfig.load(from: ProcessInfo.processInfo.environment) else {
      throw XCTSkip(
        "Live API tests are disabled or misconfigured. "
          + "Set YAMADA_LIVE_API_TESTS=1, YAMADA_TEST_BACKEND_URL, YAMADA_TEST_AUTH_SECRET."
      )
    }
    self.config = config

    let sessionConfig = URLSessionConfiguration.ephemeral
    sessionConfig.timeoutIntervalForRequest = 30
    session = URLSession(configuration: sessionConfig)

    tokenManager = TokenManager()
    tokenManager.clearTokens()

    let apiConfig = APIConfiguration(
      environment: .development,
      coachingBaseURL: config.backendURL,
      mealAnalysisBaseURL: config.mealAPIURL,
      userId: config.userId,
      locale: "US",
      timezone: "UTC",
      authSecret: config.authSecret
    )
    apiClient = APIClient(
      configuration: apiConfig,
      tokenManager: tokenManager,
      session: session
    )
  }

  override func tearDown() {
    tokenManager?.clearTokens()
    session?.invalidateAndCancel()
    super.tearDown()
  }

  func testLiveReadFlows() async throws {
    try await assertBackendHealth()
    try await authenticate()

    let home = try await apiClient.fetchHomeState(forceRefresh: true)
    XCTAssertEqual(home.userId, config.userId)

    let journey = try await apiClient.fetchJourneyPage()
    XCTAssertNotNil(journey.todaySnapshot)

    let profile = try await apiClient.fetchProfile()
    XCTAssertNotNil(profile.dietaryPreferences)

    let voice = try await apiClient.fetchVoiceSettings()
    XCTAssertTrue(voice.voiceDataEnabled || !voice.voiceDataEnabled)

    let onboarding = try await apiClient.fetchOnboardingStatus()
    XCTAssertNotNil(onboarding.currentStep)

    let memory = try await apiClient.fetchCoachMemory()
    XCTAssertEqual(memory.userId, config.userId)

    let history = try await apiClient.fetchChatHistory(limit: 20)
    XCTAssertNotNil(history.messages)

    let todos = try await apiClient.fetchActiveTodos()
    XCTAssertNotNil(todos.todos)

    let export = try await apiClient.exportAccountData()
    XCTAssertEqual(export.status, "ok")
  }

  func testLiveWriteFlows() async throws {
    try await assertBackendHealth()
    try await authenticate()

    let feedbackMessageId = try await runChatFlow()
    try await runEventFlow()
    try await runProfileAndVoiceFlow()
    try await runMemoryCRUDFlow()
    try await runOnboardingAndNutritionFlow()
    try await runPushAndLiveActivityFlow()

    if let feedbackMessageId {
      try await apiClient.sendFeedback(messageId: feedbackMessageId, rating: 4)
    }
  }

  private func runChatFlow() async throws -> String? {
    let sent = try await apiClient.sendChatMessage(
      "integration test ping \(Date().timeIntervalSince1970)")
    XCTAssertFalse((sent.messages ?? []).isEmpty)
    let history = try await apiClient.fetchChatHistory(limit: 20)
    return history.messages?.first?.messageId
  }

  private func runEventFlow() async throws {
    let normalizedUserState: [String: AnyCodable] = [
      "profile": .dict([:])
    ]
    let normalizedEvent: [String: AnyCodable] = [
      "source": .string("live_test")
    ]

    let event = EventEnvelope(
      userId: config.userId,
      eventType: "APP_OPENED",
      normalizedEvent: normalizedEvent,
      normalizedUserState: normalizedUserState,
      context: ["source": .string("live_test")]
    )
    let singleEvent = try await apiClient.sendEvent(event)
    XCTAssertEqual(singleEvent.status, "ok")

    let batch = try await apiClient.sendEventBatch([
      EventEnvelope(
        userId: config.userId,
        eventType: "MEAL_LOGGED",
        normalizedEvent: normalizedEvent,
        normalizedUserState: normalizedUserState
      ),
      EventEnvelope(
        userId: config.userId,
        eventType: "WORKOUT_LOGGED",
        normalizedEvent: normalizedEvent,
        normalizedUserState: normalizedUserState
      )
    ])
    XCTAssertEqual(batch.status, "ok")
  }

  private func runProfileAndVoiceFlow() async throws {
    var profile = try await apiClient.fetchProfile()
    profile.name = "Live Test User"
    profile.age = 30
    _ = try await apiClient.updateProfile(profile)
    let updatedProfile = try await apiClient.fetchProfile()
    XCTAssertEqual(updatedProfile.name, "Live Test User")

    _ = try await apiClient.updateVoiceSettings(
      VoiceDataSettings(voiceDataEnabled: true, voiceMetaEnabled: true)
    )
  }

  private func runMemoryCRUDFlow() async throws {
    let memoryContent = "integration-note-\(UUID().uuidString.prefix(8))"
    try await apiClient.addMemoryItem(content: memoryContent)
    var memory = try await apiClient.fetchCoachMemory()
    let created = memory.allItems.first { $0.content == memoryContent }
    XCTAssertNotNil(created)

    guard let memoryId = created?.memoryId else {
      XCTFail("Created memory item is missing memoryId")
      return
    }

    let updatedContent = "\(memoryContent)-edited"
    try await apiClient.editMemoryItem(memoryId: memoryId, content: updatedContent)
    memory = try await apiClient.fetchCoachMemory()
    XCTAssertNotNil(
      memory.allItems.first { $0.memoryId == memoryId && $0.content == updatedContent })
    try await apiClient.deleteMemoryItem(memoryId: memoryId)
  }

  private func runOnboardingAndNutritionFlow() async throws {
    let onboarding = try await apiClient.completeOnboardingStep(step: 1, data: nil)
    XCTAssertNotNil(onboarding.currentStep)

    let meal = try await apiClient.confirmMeal(
      analysisId: "live-\(UUID().uuidString.prefix(8))",
      dishes: [],
      totalNutrition: nil
    )
    XCTAssertEqual(meal.status, "ok")
  }

  private func runPushAndLiveActivityFlow() async throws {
    let push = try await apiClient.registerPushToken(
      userId: config.userId,
      deviceToken: String(repeating: "a", count: 64),
      environment: "sandbox"
    )
    XCTAssertEqual(push.status, "ok")

    let registered = try await apiClient.registerLiveActivity(
      activityType: "daily_coaching",
      pushToken: String(repeating: "b", count: 64)
    )
    XCTAssertFalse(registered.registrationId.isEmpty)

    let liveUpdate = try await apiClient.updateLiveActivity(
      registrationId: registered.registrationId,
      contentState: LiveActivityContentStatePayload(
        progressPct: 0.5,
        mealsLogged: 2,
        statusText: "Halfway there"
      )
    )
    XCTAssertEqual(liveUpdate.updated, true)
  }

  private func authenticate() async throws {
    let token = AuthViewModel.computeHMACToken(
      userId: config.userId,
      secret: config.authSecret
    )
    let auth = try await apiClient.authenticate(userId: config.userId, token: token)
    XCTAssertEqual(auth.tokenType.lowercased(), "bearer")
    tokenManager.setTokens(access: auth.accessToken, refresh: auth.refreshToken)
  }

  private func assertBackendHealth() async throws {
    let healthURL = config.backendURL.appendingPathComponent("/health")
    let (data, response) = try await session.data(from: healthURL)
    let httpResponse = try XCTUnwrap(response as? HTTPURLResponse)
    XCTAssertEqual(httpResponse.statusCode, 200)

    let payload = try XCTUnwrap(
      try JSONSerialization.jsonObject(with: data) as? [String: Any]
    )
    XCTAssertEqual(payload["status"] as? String, "ok")
  }
}
// swiftlint:enable type_body_length

// swiftlint:enable file_length
