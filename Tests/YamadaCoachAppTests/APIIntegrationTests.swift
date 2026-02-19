import XCTest
@testable import YamadaCoachApp

// MARK: - Mock URL Protocol

final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    // テスト専用 — テストは直列実行なのでdata race無し
    private static let lock = NSLock()
    nonisolated(unsafe) private static var _requestHandler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json)
        }

        let profile = try await apiClient.fetchProfile()
        XCTAssertEqual(profile.name, "Taro")
        XCTAssertEqual(profile.age, 30)
    }

    // MARK: - Error Handling

    func testServerError() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json)
        }

        let response = try await apiClient.confirmMeal(analysisId: "a1", dishes: [], totalNutrition: nil)
        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.mealId, "meal_456")
    }
}
