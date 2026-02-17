import XCTest
@testable import YamadaCoachApp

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
