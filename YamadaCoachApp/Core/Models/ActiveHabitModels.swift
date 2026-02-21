import Foundation

struct ActiveHabit: Codable, Sendable, Identifiable {
  let habitId: String
  let title: String?
  let description: String?
  let status: String?
  let completedToday: Bool?
  let implementationIntention: HabitImplementationIntention?
  let lifecycleStatus: String?
  let progress: HabitProgress?

  var id: String { habitId }

  /// Backward/forward compatible status resolver.
  var resolvedStatus: String? {
    lifecycleStatus ?? status
  }

  /// Backward/forward compatible completion resolver.
  var resolvedCompletedToday: Bool {
    progress?.completedToday ?? completedToday ?? false
  }

  /// Primary habit text for Home list rendering.
  var displayTitle: String {
    if let title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      return title
    }
    if let description, !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      return description
    }
    return habitId
  }

  init(
    habitId: String,
    title: String?,
    description: String?,
    status: String?,
    completedToday: Bool?,
    implementationIntention: HabitImplementationIntention? = nil,
    lifecycleStatus: String? = nil,
    progress: HabitProgress?
  ) {
    self.habitId = habitId
    self.title = title
    self.description = description
    self.status = status
    self.completedToday = completedToday
    self.implementationIntention = implementationIntention
    self.lifecycleStatus = lifecycleStatus
    self.progress = progress
  }
}

struct HabitProgress: Codable, Sendable {
  let current: Int?
  let target: Int?
  let completedToday: Bool?
  let streakDays: Int?
  let consistencyRate7d: Double?

  var displayText: String? {
    if let current, let target {
      return "\(current)/\(target)"
    }
    if let streakDays {
      return "\(streakDays)/7"
    }
    return nil
  }

  func withCompletedToday(_ completed: Bool) -> HabitProgress {
    HabitProgress(
      current: current,
      target: target,
      completedToday: completed,
      streakDays: streakDays,
      consistencyRate7d: consistencyRate7d
    )
  }

  init(
    current: Int?,
    target: Int?,
    completedToday: Bool? = nil,
    streakDays: Int? = nil,
    consistencyRate7d: Double? = nil
  ) {
    self.current = current
    self.target = target
    self.completedToday = completedToday
    self.streakDays = streakDays
    self.consistencyRate7d = consistencyRate7d
  }
}

struct HabitImplementationIntention: Codable, Sendable {
  let when: String?
  let what: String?
  let whereField: String?

  enum CodingKeys: String, CodingKey {
    case when
    case what
    case whereField = "where"
  }

  var summary: String? {
    let parts: [String] = [when, what, whereField]
      .compactMap { value -> String? in
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
      }
    guard !parts.isEmpty else { return nil }
    return parts.joined(separator: " · ")
  }
}
