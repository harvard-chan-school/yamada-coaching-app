import XCTest

@testable import YamadaCoachApp

@MainActor
final class SettingsViewModelTests: XCTestCase {

  // MARK: - CoachMemoryViewModel

  func testCoachMemoryInitialState() {
    let vm = CoachMemoryViewModel()
    XCTAssertNil(vm.memory)
    XCTAssertFalse(vm.isLoading)
    XCTAssertNil(vm.errorMessage)
    XCTAssertTrue(vm.items.isEmpty)
    XCTAssertTrue(vm.categories.isEmpty)
  }

  func testCoachMemoryLoadMockData() async {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = CoachMemoryViewModel()
    await vm.loadMemory(appState: appState)

    XCTAssertNotNil(vm.memory)
    XCTAssertEqual(vm.items.count, 5)
  }

  func testCoachMemorySkipsWhenLoaded() async {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = CoachMemoryViewModel()
    // Pre-set memory with one item
    vm.memory = CoachMemory(
      userId: "test",
      consent: nil,
      items: CoachMemoryItems(
        preferences: [
          CoachMemoryItem(
            memoryId: "CUSTOM-001", category: "preferences",
            content: "Custom", learnedAt: nil, source: nil
          )
        ],
        episodic: nil, wins: nil, frictions: nil, notes: nil
      ),
      proposals: nil
    )

    await vm.loadMemory(appState: appState)

    // Should keep custom data, not mock
    XCTAssertEqual(vm.items.count, 1)
    XCTAssertEqual(vm.items.first?.memoryId, "CUSTOM-001")
  }

  func testCoachMemoryRefreshMockData() async {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = CoachMemoryViewModel()
    await vm.refresh(appState: appState)

    XCTAssertNotNil(vm.memory)
    XCTAssertEqual(vm.items.count, 5)
  }

  func testCoachMemoryCategories() async {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = CoachMemoryViewModel()
    await vm.loadMemory(appState: appState)

    XCTAssertFalse(vm.categories.isEmpty)
  }

  func testCoachMemoryStageGrouping() async {
    let appState = AppState()
    appState.isMockDataActive = true

    let memoryViewModel = CoachMemoryViewModel()
    await memoryViewModel.loadMemory(appState: appState)

    XCTAssertEqual(memoryViewModel.recentContextItems.count, 1)
    XCTAssertEqual(memoryViewModel.longTermItems.count, 4)
    XCTAssertEqual(memoryViewModel.recentContextItems.first?.category, "episodic")
  }

  func testCoachMemoryStageGroupingUsesExpiryAsShortTerm() {
    let memoryViewModel = CoachMemoryViewModel()
    memoryViewModel.memory = CoachMemory(
      userId: "test",
      consent: nil,
      items: CoachMemoryItems(
        preferences: [
          CoachMemoryItem(
            memoryId: "P-1",
            category: "preferences",
            content: "Likes savory breakfasts",
            learnedAt: "2026-02-18T10:00:00Z",
            source: "chat"
          )
        ],
        episodic: nil,
        wins: nil,
        frictions: nil,
        notes: [
          CoachMemoryItem(
            memoryId: "N-1",
            category: "notes",
            content: "Traveling this week",
            learnedAt: "2026-02-19T10:00:00Z",
            expiresAt: "2026-02-26T10:00:00Z",
            source: "chat"
          )
        ]
      ),
      proposals: nil
    )

    XCTAssertEqual(memoryViewModel.recentContextItems.compactMap(\.memoryId), ["N-1"])
    XCTAssertEqual(memoryViewModel.longTermItems.compactMap(\.memoryId), ["P-1"])
  }

  func testCoachMemoryMockItems() {
    let memory = MockDataProvider.coachMemory
    XCTAssertEqual(memory.allItems.count, 5)
    XCTAssertNotNil(memory.userId)

    let categories = Set(memory.allItems.compactMap { $0.category })
    XCTAssertTrue(categories.contains("preferences"))
    XCTAssertTrue(categories.contains("notes"))
  }

  func testCoachMemoryItemIdentifiable() {
    let item = CoachMemoryItem(
      memoryId: "MEM-001", category: "test",
      content: "Content", learnedAt: nil, source: nil
    )
    XCTAssertEqual(item.id, "MEM-001")
  }

  // MARK: - CoachMemory Decoding (Backend format)

  func testCoachMemoryDecoding() throws {
    let json = """
      {
          "user_id": "test_user",
          "consent": {
              "preferences": true,
              "episodic": true,
              "wins": true,
              "frictions": true,
              "notes": true
          },
          "items": {
              "preferences": [
                  {
                      "memory_id": "MEM-001",
                      "category": "preferences",
                      "content": "Likes morning workouts",
                      "learned_at": "2026-02-10T10:00:00Z",
                      "source": "chat"
                  }
              ],
              "episodic": [],
              "wins": [],
              "frictions": [],
              "notes": [
                  {
                      "memory_id": "MEM-002",
                      "category": "notes",
                      "content": "Vegetarian",
                      "learned_at": "2026-02-11T10:00:00Z",
                      "expires_at": "2026-03-01T10:00:00Z",
                      "source": "onboarding"
                  }
              ]
          },
          "proposals": []
      }
      """.data(using: .utf8)!

    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let memory = try decoder.decode(CoachMemory.self, from: json)

    XCTAssertEqual(memory.allItems.count, 2)
    XCTAssertEqual(memory.items?.preferences?.first?.category, "preferences")
    XCTAssertEqual(memory.items?.preferences?.first?.content, "Likes morning workouts")
    XCTAssertEqual(memory.items?.notes?.first?.expiresAt, "2026-03-01T10:00:00Z")
    XCTAssertEqual(memory.userId, "test_user")
  }

  func testCoachMemoryMinimalDecoding() throws {
    let json = "{}".data(using: .utf8)!
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let memory = try decoder.decode(CoachMemory.self, from: json)

    XCTAssertNil(memory.items)
    XCTAssertNil(memory.userId)
  }

  func testCoachMemoryLegacyItemDecoding() throws {
    let json = """
      {
          "user_id": "legacy_user",
          "items": {
              "notes": [
                  {
                      "id": "mem_legacy_1",
                      "text": "No shellfish",
                      "created_at": "2026-02-11T10:00:00Z",
                      "source": "user_added"
                  }
              ]
          }
      }
      """.data(using: .utf8)!
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let memory = try decoder.decode(CoachMemory.self, from: json)

    XCTAssertEqual(memory.userId, "legacy_user")
    XCTAssertEqual(memory.items?.notes?.first?.memoryId, "mem_legacy_1")
    XCTAssertEqual(memory.items?.notes?.first?.content, "No shellfish")
  }

  // MARK: - Cache Integration

  func testCoachMemoryCacheRoundTrip() throws {
    let db = try DatabaseManager(inMemory: true)
    let memory = MockDataProvider.coachMemory

    try db.cacheState(key: "coach_memory", userId: "test", value: memory, ttlSeconds: 300)
    let result: CacheResult<CoachMemory> = try db.loadCachedState(
      key: "coach_memory", as: CoachMemory.self
    )

    if case .hit(let cached) = result {
      XCTAssertEqual(cached.allItems.count, 5)
      XCTAssertEqual(cached.userId, memory.userId)
    } else {
      XCTFail("Expected cache hit, got \(result)")
    }
  }
}
