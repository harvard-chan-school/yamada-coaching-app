import Foundation
import Observation

/// ViewModel for Coach Memory screen.
///
/// Loads and caches the coach's learned knowledge about the user.
/// Per SSOT §9.2: Memory Transparency.
@MainActor
@Observable
final class CoachMemoryViewModel {

  var memory: CoachMemory?
  var isLoading = false
  var errorMessage: String?

  private static let cacheKey = "coach_memory"
  private static let cacheTTLSeconds = 600

  func loadMemory(appState: AppState) async {
    guard memory == nil else { return }

    #if DEBUG
      if appState.isMockDataActive {
        memory = MockDataProvider.coachMemory
        return
      }
    #endif

    // キャッシュから読み出し
    let cacheResult = try? appState.databaseManager.loadCachedState(
      key: Self.cacheKey,
      as: CoachMemory.self
    )

    switch cacheResult {
    case .hit(let cached):
      memory = cached
    case .staleHit(let stale):
      memory = stale
      await fetchFromAPI(appState: appState)
    case .miss, nil:
      await fetchFromAPI(appState: appState)
    }
  }

  func refresh(appState: AppState) async {
    #if DEBUG
      if appState.isMockDataActive {
        memory = MockDataProvider.coachMemory
        return
      }
    #endif

    await fetchFromAPI(appState: appState)
  }

  // MARK: - Edit / Delete (§9.3 Memory Transparency)

  var editingItem: CoachMemoryItem?
  var editText = ""
  var isDeletingId: String?

  func startEditing(_ item: CoachMemoryItem) {
    editingItem = item
    editText = item.content ?? ""
  }

  func cancelEditing() {
    editingItem = nil
    editText = ""
  }

  func saveEdit(appState: AppState) async {
    guard let item = editingItem, let memoryId = item.memoryId else { return }
    let newContent = editText.trimmingCharacters(in: .whitespaces)
    guard !newContent.isEmpty else { return }

    do {
      try await appState.apiClient.editMemoryItem(memoryId: memoryId, content: newContent)
      editingItem = nil
      editText = ""
      await fetchFromAPI(appState: appState)
      appState.eventLogger.logMemoryEdit(
        memoryId: memoryId, userId: appState.apiConfiguration.userId)
    } catch {
      errorMessage = "Failed to update memory."
    }
  }

  func deleteItem(memoryId: String, appState: AppState) async {
    isDeletingId = memoryId
    do {
      try await appState.apiClient.deleteMemoryItem(memoryId: memoryId)
      isDeletingId = nil
      await fetchFromAPI(appState: appState)
      appState.eventLogger.logMemoryDelete(
        memoryId: memoryId, userId: appState.apiConfiguration.userId)
    } catch {
      isDeletingId = nil
      errorMessage = "Failed to delete memory."
    }
  }

  // MARK: - Add Memory (§9.3)

  var showAddMemory = false
  var newMemoryText = ""
  var showClearAllConfirmation = false

  func addMemory(appState: AppState) async {
    let content = newMemoryText.trimmingCharacters(in: .whitespaces)
    guard !content.isEmpty else { return }
    newMemoryText = ""

    do {
      try await appState.apiClient.addMemoryItem(content: content)
      await fetchFromAPI(appState: appState)
    } catch {
      errorMessage = "Failed to add memory."
    }
  }

  func clearAllMemories(appState: AppState) async {
    for item in items {
      guard let memoryId = item.memoryId else { continue }
      try? await appState.apiClient.deleteMemoryItem(memoryId: memoryId)
    }
    await fetchFromAPI(appState: appState)
  }

  // MARK: - Computed

  var items: [CoachMemoryItem] {
    memory?.allItems ?? []
  }

  var categories: [String] {
    var cats: [String] = []
    if let memItems = memory?.items {
      if !(memItems.preferences ?? []).isEmpty { cats.append("preferences") }
      if !(memItems.episodic ?? []).isEmpty { cats.append("episodic") }
      if !(memItems.wins ?? []).isEmpty { cats.append("wins") }
      if !(memItems.frictions ?? []).isEmpty { cats.append("frictions") }
      if !(memItems.notes ?? []).isEmpty { cats.append("notes") }
    }
    return cats
  }

  /// Short-term memory (7-21 days) shown as "Recent Context" (§19.1).
  var recentContextItems: [CoachMemoryItem] {
    sortedItems.filter { Self.isShortTermMemory($0) }
  }

  /// Long-term memory shown as "What I Know About You" (§19.1).
  var longTermItems: [CoachMemoryItem] {
    sortedItems.filter { !Self.isShortTermMemory($0) }
  }

  // MARK: - Private

  private var sortedItems: [CoachMemoryItem] {
    items.sorted { lhs, rhs in
      Self.memoryDate(for: lhs) > Self.memoryDate(for: rhs)
    }
  }

  private static func isShortTermMemory(_ item: CoachMemoryItem) -> Bool {
    let normalizedCategory = (item.category ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()
    if normalizedCategory == "episodic" {
      return true
    }
    return item.expiresAt != nil
  }

  private static func memoryDate(for item: CoachMemoryItem) -> Date {
    parseDate(item.learnedAt) ?? Date.distantPast
  }

  private static let iso8601FractionalFormatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
  }()

  private static let iso8601Formatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()

  private static let dateOnlyFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter
  }()

  private static func parseDate(_ value: String?) -> Date? {
    guard let value, !value.isEmpty else {
      return nil
    }
    if let parsed = iso8601FractionalFormatter.date(from: value) {
      return parsed
    }
    if let parsed = iso8601Formatter.date(from: value) {
      return parsed
    }
    return dateOnlyFormatter.date(from: value)
  }

  private func fetchFromAPI(appState: AppState) async {
    isLoading = true
    errorMessage = nil
    do {
      let result = try await appState.apiClient.fetchCoachMemory()
      memory = result

      try? appState.databaseManager.cacheState(
        key: Self.cacheKey,
        userId: appState.apiConfiguration.userId,
        value: result,
        ttlSeconds: Self.cacheTTLSeconds
      )
    } catch {
      errorMessage = error.localizedDescription
    }
    isLoading = false
  }
}
