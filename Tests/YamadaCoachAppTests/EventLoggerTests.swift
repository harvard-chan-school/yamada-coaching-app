import XCTest
@testable import YamadaCoachApp

// MARK: - Encoding / Decoding Tests

final class EventLoggerTests: XCTestCase {

    // MARK: - EventBatchRequest Encoding

    func testEventBatchRequestEncoding() throws {
        let events = [
            EventEnvelope(userId: "user_1", eventType: "HABIT_COMPLETED"),
            EventEnvelope(userId: "user_1", eventType: "MEAL_LOGGED"),
        ]
        let request = EventBatchRequest(userId: "user_1", events: events)

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(request)
        let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any]

        XCTAssertEqual(dict?["user_id"] as? String, "user_1")
        let encodedEvents = dict?["events"] as? [[String: Any]]
        XCTAssertEqual(encodedEvents?.count, 2)
        XCTAssertEqual(encodedEvents?[0]["event_type"] as? String, "HABIT_COMPLETED")
        XCTAssertEqual(encodedEvents?[1]["event_type"] as? String, "MEAL_LOGGED")
    }

    // MARK: - EventBatchResponse Decoding

    func testEventBatchResponseDecoding() throws {
        let json = """
        {
            "status": "ok",
            "processed_count": 3,
            "total_count": 3,
            "results": [
                {"status": "ok", "event_type": "HABIT_COMPLETED"},
                {"status": "skipped", "event_type": "MEAL_LOGGED", "reason": "user_id_mismatch"},
                {"status": "error", "event_type": "WEIGHT_LOGGED", "reason": "validation_failed"}
            ],
            "reconnection_message": "Welcome back! I synced 1 meal while you were away."
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let response = try decoder.decode(EventBatchResponse.self, from: json)
        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.processedCount, 3)
        XCTAssertEqual(response.totalCount, 3)
        XCTAssertEqual(response.results?.count, 3)
        XCTAssertEqual(response.results?[0].status, "ok")
        XCTAssertEqual(response.results?[1].status, "skipped")
        XCTAssertEqual(response.results?[1].reason, "user_id_mismatch")
        XCTAssertEqual(response.results?[2].status, "error")
        XCTAssertEqual(response.reconnectionMessage, "Welcome back! I synced 1 meal while you were away.")
    }

    func testEventBatchResponseDecodingMinimal() throws {
        let json = """
        {
            "status": "ok",
            "processed_count": 0,
            "total_count": 0,
            "results": [],
            "reconnection_message": null
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let response = try decoder.decode(EventBatchResponse.self, from: json)
        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.processedCount, 0)
        XCTAssertNil(response.reconnectionMessage)
        XCTAssertEqual(response.results?.count, 0)
    }

    // MARK: - EventBatchResultItem

    func testEventBatchResultItemDecoding() throws {
        let json = """
        {"status": "ok", "event_type": "HABIT_COMPLETED"}
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let item = try decoder.decode(EventBatchResultItem.self, from: json)
        XCTAssertEqual(item.status, "ok")
        XCTAssertEqual(item.eventType, "HABIT_COMPLETED")
        XCTAssertNil(item.reason)
    }

    // MARK: - EventEnvelope Batch Round-trip

    func testEventEnvelopeBatchRoundTrip() throws {
        let event = EventEnvelope(
            userId: "user_1",
            eventType: "SCREEN_VIEW",
            normalizedEvent: ["screen": .string("home")]
        )
        let request = EventBatchRequest(userId: "user_1", events: [event])

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(request)

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let decoded = try decoder.decode(EventBatchRequest.self, from: data)

        XCTAssertEqual(decoded.userId, "user_1")
        XCTAssertEqual(decoded.events.count, 1)
        XCTAssertEqual(decoded.events[0].eventType, "SCREEN_VIEW")
        XCTAssertEqual(decoded.events[0].requestId, event.requestId)
    }
}

// MARK: - EventLogger Batch & Retry Tests

@MainActor
final class EventLoggerBatchTests: XCTestCase {

    private var apiClient: APIClient!
    private var databaseManager: DatabaseManager!
    private var session: URLSession!

    override func setUp() {
        super.setUp()

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        session = URLSession(configuration: config)

        let tokenManager = TokenManager()
        tokenManager.setTokens(access: "test_token", refresh: "test_refresh")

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

        databaseManager = try! DatabaseManager(inMemory: true)
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    // MARK: - Log & Enqueue

    func testLogEnqueuesEvent() {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        // 送信は失敗するが、キューには入る
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        let event = EventEnvelope(userId: "test_user", eventType: "SCREEN_VIEW")
        logger.log(event: event)

        // キューに追加されたことを確認
        XCTAssertEqual(logger.pendingCount, 1)
    }

    func testLogMultipleEvents() {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        for i in 1...5 {
            let event = EventEnvelope(userId: "test_user", eventType: "EVENT_\(i)")
            logger.log(event: event)
        }

        XCTAssertEqual(logger.pendingCount, 5)
    }

    // MARK: - Flush Success

    func testFlushRemovesEventsOnSuccess() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        // イベントをキューに直接追加（flushなし）
        let event = EventEnvelope(userId: "test_user", eventType: "TEST_EVENT")
        try databaseManager.enqueueEvent(event)

        // 成功レスポンスを設定
        let responseJson = """
        {
            "status": "ok",
            "processed_count": 1,
            "total_count": 1,
            "results": [{"status": "ok", "event_type": "TEST_EVENT"}]
        }
        """.data(using: .utf8)!

        MockURLProtocol.requestHandler = { request in
            XCTAssertTrue(request.url?.path.contains("/events/batch") == true)
            XCTAssertEqual(request.httpMethod, "POST")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, responseJson)
        }

        await logger.flush()

        XCTAssertEqual(logger.pendingCount, 0)
    }

    func testFlushSkippedEventsRemoved() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        let event = EventEnvelope(userId: "test_user", eventType: "SKIPPED_EVENT")
        try databaseManager.enqueueEvent(event)

        let responseJson = """
        {
            "status": "ok",
            "processed_count": 1,
            "total_count": 1,
            "results": [{"status": "skipped", "event_type": "SKIPPED_EVENT", "reason": "duplicate"}]
        }
        """.data(using: .utf8)!

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, responseJson)
        }

        await logger.flush()

        // skipped もキューから削除される
        XCTAssertEqual(logger.pendingCount, 0)
    }

    // MARK: - Flush with Partial Failure

    func testFlushPartialFailureRetries() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        let e1 = EventEnvelope(userId: "test_user", eventType: "OK_EVENT")
        let e2 = EventEnvelope(userId: "test_user", eventType: "FAIL_EVENT")
        try databaseManager.enqueueEvent(e1)
        try databaseManager.enqueueEvent(e2)

        let responseJson = """
        {
            "status": "partial",
            "processed_count": 2,
            "total_count": 2,
            "results": [
                {"status": "ok", "event_type": "OK_EVENT"},
                {"status": "error", "event_type": "FAIL_EVENT", "reason": "validation_failed"}
            ]
        }
        """.data(using: .utf8)!

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, responseJson)
        }

        await logger.flush()

        // 成功1件削除、失敗1件はリトライ対象として残る
        let count = try databaseManager.pendingEventCount()
        XCTAssertEqual(count, 1)
    }

    // MARK: - Network Failure → Retry All

    func testFlushNetworkFailureRetriesAll() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        let e1 = EventEnvelope(userId: "test_user", eventType: "EVENT_1")
        let e2 = EventEnvelope(userId: "test_user", eventType: "EVENT_2")
        try databaseManager.enqueueEvent(e1)
        try databaseManager.enqueueEvent(e2)

        // サーバーエラーでネットワーク失敗をシミュレート
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (response, "Internal Server Error".data(using: .utf8)!)
        }

        await logger.flush()

        // 全イベントがキューに残る（リトライ用）
        let count = try databaseManager.pendingEventCount()
        XCTAssertEqual(count, 2)
    }

    // MARK: - Empty Queue Flush

    func testFlushEmptyQueueNoOp() async {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        // handlerを設定しない → リクエストが飛んだらURLError(.unknown)で失敗するはず
        // 空キューでは何も起きない
        MockURLProtocol.requestHandler = nil

        await logger.flush()

        XCTAssertEqual(logger.pendingCount, 0)
    }

    // MARK: - Batch Size

    func testFlushRespectsBatchSize() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        // 15件追加（batchSize=10を超える）
        for i in 1...15 {
            let event = EventEnvelope(userId: "test_user", eventType: "EVENT_\(i)")
            try databaseManager.enqueueEvent(event)
        }

        MockURLProtocol.requestHandler = { request in
            // バッチ送信は最大10件分のみ処理される
            let responseJson = """
            {"status": "ok", "processed_count": 10, "total_count": 10, "results": []}
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, responseJson)
        }

        await logger.flush()

        // 1回のflushは1バッチ分(10件)のみ処理 → 残り5件
        let remaining = try databaseManager.pendingEventCount()
        XCTAssertEqual(remaining, 5)
    }

    // MARK: - Purge Expired

    func testFlushPurgesExpiredBeforeSending() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        let event = EventEnvelope(userId: "test_user", eventType: "OLD_EVENT")
        try databaseManager.enqueueEvent(event)

        // 5回リトライ → maxRetries到達
        let pending = try databaseManager.dequeuePendingEvents()
        let eventId = pending[0].id!
        for _ in 0..<5 {
            try databaseManager.markEventRetry(id: eventId)
        }

        // handlerなし → リクエストが飛んだらエラーになるが、
        // パージ後にキューが空ならリクエストは飛ばない
        MockURLProtocol.requestHandler = nil

        await logger.flush()

        // 期限切れイベントはパージされ、キューは空
        XCTAssertEqual(logger.pendingCount, 0)
    }

    // MARK: - Request Path Verification

    func testFlushSendsToCorrectEndpoint() async throws {
        let logger = EventLogger(apiClient: apiClient, databaseManager: databaseManager)

        let event = EventEnvelope(
            userId: "test_user",
            eventType: "HABIT_COMPLETED",
            normalizedEvent: ["habit_id": .string("H-001"), "completed": .bool(true)]
        )
        try databaseManager.enqueueEvent(event)

        MockURLProtocol.requestHandler = { request in
            // /events/batch エンドポイントにPOSTされることを確認
            XCTAssertTrue(request.url?.path.contains("/events/batch") == true)
            XCTAssertEqual(request.httpMethod, "POST")

            let responseJson = """
            {"status": "ok", "processed_count": 1, "total_count": 1, "results": [{"status": "ok"}]}
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, responseJson)
        }

        await logger.flush()

        XCTAssertEqual(logger.pendingCount, 0)
    }
}
