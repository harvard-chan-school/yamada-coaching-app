import Foundation

// MARK: - Today Snapshot (§8.2 Today Tab)

struct TodaySnapshot: Codable, Sendable {
  let mealsLogged: Int?
  let mealsTarget: Int?
  let habitsCompleted: Int?
  let habitsTotal: Int?
  let coachNote: String?
  let caloriesConsumed: Int?
  let caloriesTarget: Int?
  let macros: MacroSummary?
}

struct MacroSummary: Codable, Sendable {
  let proteinG: Double?
  let fatG: Double?
  let carbsG: Double?
  let proteinTarget: Double?
  let fatTarget: Double?
  let carbsTarget: Double?
}

// MARK: - Weekly Trends (§8.2 This Week Tab)

struct WeeklyTrends: Codable, Sendable {
  let days: [DayStatus]?
  let weeklyWin: String?
  let weeklyTip: String?
  let weightTrend: WeightTrend?
  let streakCurrent: Int?

  // Compassionate Streak (§7.4)
  var consistencyRate: Double? = nil  // 0.0-1.0 (e.g., 0.875 = "87.5%")
  var daysCompletedInWindow: Int? = nil  // e.g., 7 out of windowDays
  var windowDays: Int? = nil  // rolling window size (e.g., 8)
  var graceDeadline: String? = nil  // ISO 8601 date for grace period end
  var skipDaysRemaining: Int? = nil  // skip days left this week (max 2)
}

struct DayStatus: Codable, Sendable, Identifiable {
  let dayLabel: String
  let logged: Bool?
  let habitsCompleted: Bool?
  let isToday: Bool?

  // Compassionate Streak (§7.4)
  var isSkipDay: Bool? = nil  // designated skip day (gray dot)
  var isGracePeriod: Bool? = nil  // saved by 24h grace period
  var skipReason: String? = nil  // user's optional reason for skipping

  var id: String { dayLabel }
}

struct WeightTrend: Codable, Sendable {
  let direction: String?
  let changeLbs: Double?
  let periodDays: Int?
}

// MARK: - Skill Growth (T120: Visualize "what you can do now")

struct SkillGrowth: Codable, Sendable, Identifiable {
  let skillId: String
  let name: String  // e.g., "Meal planning", "Reading nutrition labels"
  let level: Int?  // 1-5 proficiency
  let unlockedAt: String?  // ISO 8601 date
  let description: String?  // What this skill means practically

  var id: String { skillId }
}

// MARK: - My Story (§8.2 My Story Tab)

struct MyStory: Codable, Sendable {
  let chapters: [StoryChapter]?
  let milestones: [Milestone]?
  let skillsGained: [SkillGrowth]?  // T120: skills beyond weight
  let totalDaysActive: Int?
}

struct StoryChapter: Codable, Sendable, Identifiable {
  let chapterId: String
  let weekNumber: Int?
  let title: String?
  let narrative: String?
  let isCurrentWeek: Bool?
  // "normal", "setback", "recovery" (§7.1)
  let chapterType: String?
  // T153: origin/growth/streak/reflection/midpoint/recovery/consistency (§8.2)
  var narrativeArcType: String? = nil

  var id: String { chapterId }
}

struct Milestone: Codable, Sendable, Identifiable {
  let milestoneId: String
  // "first_log", "3_day_streak", "7_day_streak", "14_day_streak", "30_day_streak",
  // "first_habit", "skill_unlock"
  let milestoneType: String?
  let title: String?
  let description: String?
  let achievedAt: String?
  let isAchieved: Bool?
  let progressCurrent: Int?
  let progressTarget: Int?

  var id: String { milestoneId }

  /// Specification-compliant celebratory message based on milestone type.
  ///
  /// Per SSOT: 3-Day = "The hardest part is over!", 7-Day = confetti-worthy,
  /// 14-Day = habit formation, 30-Day = identity reinforcement.
  var celebratoryMessage: String {
    switch milestoneType {
    case "first_log":
      return "You took the first step -- that's what matters most."
    case "3_day_streak":
      return "The hardest part is over! You showed up 3 days in a row."
    case "7_day_streak":
      return "A full week! You're building something real."
    case "14_day_streak":
      return "Two weeks of consistency -- this is becoming who you are."
    case "30_day_streak":
      return "30 days. You're not just trying anymore -- you're doing it."
    case "first_habit":
      return "Your first habit is taking root. Small steps, big change."
    case "skill_unlock":
      return "New skill unlocked! You're expanding what you can do."
    default:
      return identityMessage
    }
  }

  /// Celebration tier for this milestone type.
  var celebrationTierName: String {
    switch milestoneType {
    case "7_day_streak", "30_day_streak":
      return "grand"
    case "3_day_streak", "14_day_streak", "first_habit", "skill_unlock":
      return "warm"
    default:
      return "subtle"
    }
  }

  /// Fallback identity-based message when milestoneType is nil.
  private var identityMessage: String {
    let titleLower = (title ?? "").lowercased()
    if titleLower.contains("streak") || titleLower.contains("consistent") {
      return "You're becoming someone who shows up for themselves."
    } else if titleLower.contains("meal") || titleLower.contains("log") {
      return "You're building the skill of awareness."
    } else if titleLower.contains("habit") {
      return "You're becoming someone who takes care of their health."
    }
    return "You're growing stronger every day."
  }
}

// MARK: - Journey Page Response (GET /state/page/journey)

struct JourneyPageResponse: Codable, Sendable {
  let todaySnapshot: TodaySnapshot?
  let weeklyTrends: WeeklyTrends?
  let myStory: MyStory?
}

// MARK: - Coach Memory (Settings §9.2)

struct CoachMemory: Codable, Sendable {
  let userId: String?
  let consent: MemoryConsent?
  let items: CoachMemoryItems?
  let proposals: [CoachMemoryProposal]?

  /// Flattened list of all memory items across categories.
  var allItems: [CoachMemoryItem] {
    items?.allItems ?? []
  }
}

struct MemoryConsent: Codable, Sendable {
  let preferences: Bool?
  let episodic: Bool?
  let wins: Bool?
  let frictions: Bool?
  let notes: Bool?
}

struct CoachMemoryItems: Codable, Sendable {
  let preferences: [CoachMemoryItem]?
  let episodic: [CoachMemoryItem]?
  let wins: [CoachMemoryItem]?
  let frictions: [CoachMemoryItem]?
  let notes: [CoachMemoryItem]?

  var allItems: [CoachMemoryItem] {
    var result: [CoachMemoryItem] = []
    result.append(contentsOf: preferences ?? [])
    result.append(contentsOf: episodic ?? [])
    result.append(contentsOf: wins ?? [])
    result.append(contentsOf: frictions ?? [])
    result.append(contentsOf: notes ?? [])
    return result
  }
}

struct CoachMemoryItem: Codable, Sendable, Identifiable {
  let memoryId: String?
  let category: String?
  let content: String?
  let learnedAt: String?
  let expiresAt: String?
  let source: String?

  var id: String { memoryId ?? UUID().uuidString }

  enum CodingKeys: String, CodingKey {
    case memoryId
    case memory_id
    case id
    case category
    case content
    case text
    case learnedAt
    case learned_at
    case created_at
    case expiresAt
    case expiresAtRaw = "expires_at"
    case source
  }

  init(
    memoryId: String? = nil,
    category: String? = nil,
    content: String? = nil,
    learnedAt: String? = nil,
    expiresAt: String? = nil,
    source: String? = nil
  ) {
    self.memoryId = memoryId
    self.category = category
    self.content = content
    self.learnedAt = learnedAt
    self.expiresAt = expiresAt
    self.source = source
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let memoryIdCamel = try container.decodeIfPresent(String.self, forKey: .memoryId)
    let memoryIdSnake = try container.decodeIfPresent(String.self, forKey: .memory_id)
    let memoryIdLegacy = try container.decodeIfPresent(String.self, forKey: .id)
    memoryId = memoryIdCamel ?? memoryIdSnake ?? memoryIdLegacy
    category = try container.decodeIfPresent(String.self, forKey: .category)
    let contentPrimary = try container.decodeIfPresent(String.self, forKey: .content)
    let contentLegacy = try container.decodeIfPresent(String.self, forKey: .text)
    content = contentPrimary ?? contentLegacy
    let learnedAtCamel = try container.decodeIfPresent(String.self, forKey: .learnedAt)
    let learnedAtSnake = try container.decodeIfPresent(String.self, forKey: .learned_at)
    let createdAt = try container.decodeIfPresent(String.self, forKey: .created_at)
    learnedAt = learnedAtCamel ?? learnedAtSnake ?? createdAt
    let expiresAtCamel = try container.decodeIfPresent(String.self, forKey: .expiresAt)
    let expiresAtSnake = try container.decodeIfPresent(String.self, forKey: .expiresAtRaw)
    expiresAt = expiresAtCamel ?? expiresAtSnake
    source = try container.decodeIfPresent(String.self, forKey: .source)
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(memoryId, forKey: .memory_id)
    try container.encodeIfPresent(category, forKey: .category)
    try container.encodeIfPresent(content, forKey: .content)
    try container.encodeIfPresent(learnedAt, forKey: .learned_at)
    try container.encodeIfPresent(expiresAt, forKey: .expiresAtRaw)
    try container.encodeIfPresent(source, forKey: .source)
  }
}

struct CoachMemoryProposal: Codable, Sendable, Identifiable {
  let proposalId: String?
  let category: String?
  let content: String?
  let status: String?

  var id: String { proposalId ?? UUID().uuidString }

  enum CodingKeys: String, CodingKey {
    case proposalId
    case proposal_id
    case id
    case category
    case content
    case text
    case status
  }

  init(
    proposalId: String? = nil,
    category: String? = nil,
    content: String? = nil,
    status: String? = nil
  ) {
    self.proposalId = proposalId
    self.category = category
    self.content = content
    self.status = status
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let proposalIdCamel = try container.decodeIfPresent(String.self, forKey: .proposalId)
    let proposalIdSnake = try container.decodeIfPresent(String.self, forKey: .proposal_id)
    let proposalIdLegacy = try container.decodeIfPresent(String.self, forKey: .id)
    proposalId = proposalIdCamel ?? proposalIdSnake ?? proposalIdLegacy
    category = try container.decodeIfPresent(String.self, forKey: .category)
    let contentPrimary = try container.decodeIfPresent(String.self, forKey: .content)
    let contentLegacy = try container.decodeIfPresent(String.self, forKey: .text)
    content = contentPrimary ?? contentLegacy
    status = try container.decodeIfPresent(String.self, forKey: .status)
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(proposalId, forKey: .proposal_id)
    try container.encodeIfPresent(category, forKey: .category)
    try container.encodeIfPresent(content, forKey: .content)
    try container.encodeIfPresent(status, forKey: .status)
  }
}
