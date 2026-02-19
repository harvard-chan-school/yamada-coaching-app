import XCTest
@testable import YamadaCoachApp

final class DatabaseManagerTests: XCTestCase {

    private func makeDB() throws -> DatabaseManager {
        try DatabaseManager(inMemory: true)
    }

    // MARK: - Initialization

    func testInMemoryDatabaseInitializes() throws {
        let db = try makeDB()
        // テーブルが作成され、カウントが取れることを確認
        let count = try db.pendingEventCount()
        XCTAssertEqual(count, 0)
    }

    // MARK: - Cache Operations

    func testCacheStateAndLoad() throws {
        let db = try makeDB()
        let state = makeMockHomeState()

        try db.cacheState(key: "home", userId: "user_1", value: state, ttlSeconds: 300)

        let result = try db.loadCachedState(key: "home", as: HomeState.self)
        switch result {
        case .hit(let loaded):
            XCTAssertEqual(loaded.userId, "user_1")
            XCTAssertEqual(loaded.greeting?.text, "Hello!")
        case .staleHit, .miss:
            XCTFail("Expected .hit, got \(result)")
        }
    }

    func testCacheMiss() throws {
        let db = try makeDB()

        let result = try db.loadCachedState(key: "nonexistent", as: HomeState.self)
        switch result {
        case .miss:
            break // 期待通り
        case .hit, .staleHit:
            XCTFail("Expected .miss")
        }
    }

    func testCacheStaleHit() throws {
        let db = try makeDB()
        let state = makeMockHomeState()

        // TTL = 0秒 → 即座に期限切れ
        try db.cacheState(key: "home", userId: "user_1", value: state, ttlSeconds: 0)

        let result = try db.loadCachedState(key: "home", as: HomeState.self)
        switch result {
        case .staleHit(let loaded):
            XCTAssertEqual(loaded.userId, "user_1")
        case .hit, .miss:
            XCTFail("Expected .staleHit, got \(result)")
        }
    }

    func testCacheOverwrite() throws {
        let db = try makeDB()

        let state1 = makeMockHomeState(greeting: "First")
        try db.cacheState(key: "home", userId: "user_1", value: state1)

        let state2 = makeMockHomeState(greeting: "Second")
        try db.cacheState(key: "home", userId: "user_1", value: state2)

        let result = try db.loadCachedState(key: "home", as: HomeState.self)
        switch result {
        case .hit(let loaded):
            XCTAssertEqual(loaded.greeting?.text, "Second")
        case .staleHit, .miss:
            XCTFail("Expected .hit after overwrite")
        }
    }

    func testDeleteCachedState() throws {
        let db = try makeDB()
        try db.cacheState(key: "home", userId: "user_1", value: makeMockHomeState())

        try db.deleteCachedState(key: "home")

        let result = try db.loadCachedState(key: "home", as: HomeState.self)
        switch result {
        case .miss:
            break // 期待通り
        case .hit, .staleHit:
            XCTFail("Expected .miss after delete")
        }
    }

    func testDeleteAllCachedStates() throws {
        let db = try makeDB()
        try db.cacheState(key: "home", userId: "user_1", value: makeMockHomeState())
        try db.cacheState(key: "page/diary", userId: "user_1", value: makeMockHomeState())

        try db.deleteAllCachedStates()

        let r1 = try db.loadCachedState(key: "home", as: HomeState.self)
        let r2 = try db.loadCachedState(key: "page/diary", as: HomeState.self)
        switch (r1, r2) {
        case (.miss, .miss):
            break
        default:
            XCTFail("Expected both .miss after deleteAll")
        }
    }

    // MARK: - Event Queue Operations

    func testEnqueueAndDequeue() throws {
        let db = try makeDB()
        let event = makeEvent(userId: "user_1", eventType: "HABIT_COMPLETED")

        try db.enqueueEvent(event)

        XCTAssertEqual(try db.pendingEventCount(), 1)

        let pending = try db.dequeuePendingEvents(limit: 10)
        XCTAssertEqual(pending.count, 1)
        XCTAssertEqual(pending[0].requestId, event.requestId)
    }

    func testDequeueFIFOOrder() throws {
        let db = try makeDB()
        let e1 = makeEvent(userId: "user_1", eventType: "EVENT_1")
        let e2 = makeEvent(userId: "user_1", eventType: "EVENT_2")
        let e3 = makeEvent(userId: "user_1", eventType: "EVENT_3")

        try db.enqueueEvent(e1)
        try db.enqueueEvent(e2)
        try db.enqueueEvent(e3)

        let pending = try db.dequeuePendingEvents(limit: 2)
        XCTAssertEqual(pending.count, 2)
        XCTAssertEqual(pending[0].requestId, e1.requestId)
        XCTAssertEqual(pending[1].requestId, e2.requestId)
    }

    func testRemoveEvent() throws {
        let db = try makeDB()
        let event = makeEvent(userId: "user_1", eventType: "TEST")
        try db.enqueueEvent(event)

        let pending = try db.dequeuePendingEvents()
        XCTAssertEqual(pending.count, 1)

        try db.removeEvent(id: pending[0].id!)
        XCTAssertEqual(try db.pendingEventCount(), 0)
    }

    func testMarkEventRetry() throws {
        let db = try makeDB()
        let event = makeEvent(userId: "user_1", eventType: "TEST")
        try db.enqueueEvent(event)

        let pending = try db.dequeuePendingEvents()
        try db.markEventRetry(id: pending[0].id!)

        // retryCount=1, nextRetryAt = now + 2秒 → 今すぐdequeueしても出てこない
        let immediate = try db.dequeuePendingEvents()
        XCTAssertEqual(immediate.count, 0, "Event with future nextRetryAt should not be dequeued")
    }

    func testPurgeExpiredEvents() throws {
        let db = try makeDB()
        let event = makeEvent(userId: "user_1", eventType: "TEST")
        try db.enqueueEvent(event)

        // maxRetries回リトライ → purge対象に
        let pending = try db.dequeuePendingEvents()
        let eventId = pending[0].id!
        for _ in 0..<5 {
            try db.markEventRetry(id: eventId)
        }

        let purged = try db.purgeExpiredEvents()
        XCTAssertEqual(purged, 1)
        XCTAssertEqual(try db.pendingEventCount(), 0)
    }

    func testDuplicateRequestIdRejected() throws {
        let db = try makeDB()
        let event = makeEvent(userId: "user_1", eventType: "TEST")

        try db.enqueueEvent(event)

        // 同じ requestId のイベントは UNIQUE 制約で拒否される
        XCTAssertThrowsError(try db.enqueueEvent(event))
    }

    // MARK: - Helpers

    private func makeMockHomeState(greeting: String = "Hello!") -> HomeState {
        HomeState(
            schemaVersion: "home_state_v1",
            userId: "user_1",
            locale: "US",
            timezone: "America/New_York",
            dateLocal: "2026-02-17",
            coachingMaturityPhase: "growth",
            trustStage: "building",
            greeting: Greeting(
                text: greeting,
                timeContext: "morning",
                specialContext: nil
            ),
            todayFocusCard: nil,
            focusCards: nil,
            activeHabits: nil,
            bookend: nil,
            identityReinforcement: nil,
            proactiveSuggestion: nil,
            evidence: nil,
            onboardingState: nil,
            planState: nil,
            todos: nil,
            rewards: nil,
            signals: nil,
            coachResponse: nil,
            stateMeta: nil
        )
    }

    private func makeEvent(userId: String, eventType: String) -> EventEnvelope {
        EventEnvelope(
            userId: userId,
            eventType: eventType
        )
    }
}
