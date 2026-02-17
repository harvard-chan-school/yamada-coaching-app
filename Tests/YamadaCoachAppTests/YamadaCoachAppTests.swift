import XCTest
@testable import YamadaCoachApp

final class YamadaCoachAppTests: XCTestCase {

    func testHomeStateDecoding() throws {
        let json = """
        {
            "schema_version": "home_state_v1",
            "user_id": "test_user",
            "coaching_maturity_phase": "growth",
            "trust_stage": "building",
            "greeting": {
                "text": "Good morning!",
                "time_context": "morning"
            },
            "today_focus_card": {
                "card_type": "coach_feedback",
                "priority": 0,
                "actions": [
                    {"label": "Got it", "event_type": "ack"}
                ]
            }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let state = try decoder.decode(HomeState.self, from: json)
        XCTAssertEqual(state.schemaVersion, "home_state_v1")
        XCTAssertEqual(state.coachingMaturityPhase, "growth")
        XCTAssertEqual(state.trustStage, "building")
        XCTAssertEqual(state.greeting?.text, "Good morning!")
        XCTAssertEqual(state.todayFocusCard?.cardType, "coach_feedback")
        XCTAssertEqual(state.todayFocusCard?.actions?.count, 1)
    }

    func testEventEnvelopeEncoding() throws {
        let event = EventEnvelope(
            userId: "test_user",
            eventType: "HABIT_COMPLETED",
            locale: "US",
            timezone: "America/New_York"
        )

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(event)
        let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any]

        XCTAssertEqual(dict?["user_id"] as? String, "test_user")
        XCTAssertEqual(dict?["event_type"] as? String, "HABIT_COMPLETED")
        XCTAssertNotNil(dict?["request_id"])
    }

    func testCelebrationTierValues() {
        XCTAssertEqual(CelebrationTier.subtleNod.rawValue, "subtleNod")
        XCTAssertEqual(CelebrationTier.warm.rawValue, "warm")
        XCTAssertEqual(CelebrationTier.grand.rawValue, "grand")
    }

    func testAppTabProperties() {
        XCTAssertEqual(AppTab.home.title, "Home")
        XCTAssertEqual(AppTab.log.icon, "plus.circle.fill")
        XCTAssertEqual(AppTab.allCases.count, 4)
    }
}
