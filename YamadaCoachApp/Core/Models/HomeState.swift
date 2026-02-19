import Foundation

/// Response model for GET /state/home — the primary data source for the Home screen.
struct HomeState: Codable, Sendable {
    let schemaVersion: String?
    let userId: String?
    let locale: String?
    let timezone: String?
    let dateLocal: String?

    // v3.0 Core fields
    let coachingMaturityPhase: String?
    let trustStage: String?
    let greeting: Greeting?
    let todayFocusCard: FocusCard?
    let focusCards: [FocusCard]?
    let activeHabits: [ActiveHabit]?
    let bookend: Bookend?
    let identityReinforcement: IdentityReinforcement?
    let proactiveSuggestion: ProactiveSuggestion?
    let evidence: Evidence?
    let onboardingState: OnboardingState?

    // Daily summary (for widget + status bar)
    var mealsLogged: Int? = nil
    var mealsTarget: Int? = nil
    var streakDays: Int? = nil
    var weeklyTrend: String? = nil

    // Compassionate Streak (§7.4)
    var consistencyRate: Double? = nil      // 0.0-1.0 for status bar display
    var skipDaysRemaining: Int? = nil       // skip days left this week

    // Meal context (§6.2/§6.3: dynamic time detection + contextual search)
    var mealContext: MealContext? = nil

    // State infrastructure
    let planState: PlanState?
    let todos: TodoBundle?
    let rewards: RewardWallet?
    let signals: [String: AnyCodable]?
    let coachResponse: CoachResponse?
    let stateMeta: StateMeta?
}

// MARK: - Sub-models

struct Greeting: Codable, Sendable {
    let text: String?
    let timeContext: String?
    let specialContext: String?
}

struct FocusCard: Codable, Sendable {
    let cardType: String?
    let priority: Int?
    let content: [String: AnyCodable]?
    let actions: [CardAction]?
}

struct CardAction: Codable, Sendable, Identifiable {
    let label: String
    let eventType: String?
    let style: String?

    var id: String { label }
}

struct ActiveHabit: Codable, Sendable, Identifiable {
    let habitId: String
    let title: String?
    let description: String?
    let status: String?
    let completedToday: Bool?
    let progress: HabitProgress?

    var id: String { habitId }
}

struct HabitProgress: Codable, Sendable {
    let current: Int?
    let target: Int?
}

struct Bookend: Codable, Sendable {
    let type: String?
    let highlightText: String?
    let tomorrowTip: String?
    let focusText: String?
}

struct IdentityReinforcement: Codable, Sendable {
    let enabled: Bool?
    let currentIdentity: String?
    let phase: String?
}

struct ProactiveSuggestion: Codable, Sendable {
    let type: String?
    let confidenceLevel: String?
    let explanation: String?
    let text: String?
}

struct Evidence: Codable, Sendable {
    let sourceIds: [String]?
    let displayLayer: String?
    let hintText: String?
    let primarySource: EvidenceSource?
    let additionalSources: [EvidenceSource]?
}

struct EvidenceSource: Codable, Sendable, Identifiable {
    let sourceId: String?
    let institution: String?
    let institutionShort: String?
    let claimSummary: String?
    let evidenceLevel: String?
    let sourceUrl: String?
    let lastVerifiedAt: String?

    var id: String { sourceId ?? UUID().uuidString }

    init(
        sourceId: String? = nil,
        institution: String? = nil,
        institutionShort: String? = nil,
        claimSummary: String? = nil,
        evidenceLevel: String? = nil,
        sourceUrl: String? = nil,
        lastVerifiedAt: String? = nil
    ) {
        self.sourceId = sourceId
        self.institution = institution
        self.institutionShort = institutionShort
        self.claimSummary = claimSummary
        self.evidenceLevel = evidenceLevel
        self.sourceUrl = sourceUrl
        self.lastVerifiedAt = lastVerifiedAt
    }
}

struct OnboardingState: Codable, Sendable {
    let currentStep: Int?
    let totalSteps: Int?
    let completed: Bool?
}

struct PlanState: Codable, Sendable {
    let planVersion: Int?
    let focusTag: String?
    let activePrimaryTodoInstanceId: String?
}

struct TodoBundle: Codable, Sendable {
    let primary: TodoItem?
    let secondary: [TodoItem]?
    let suggested: [TodoItem]?
}

struct TodoItem: Codable, Sendable, Identifiable {
    let todoInstanceId: String
    let title: String?
    let instruction: String?
    let status: String?
    let type: String?

    var id: String { todoInstanceId }
}

struct RewardWallet: Codable, Sendable {
    let coinsBalance: Int?
    let xpBalance: Int?
    let badgesUnlocked: [Badge]?
    let lastClaimedAt: String?

    /// True when the wallet has at least one non-zero balance or badge.
    var hasContent: Bool {
        (coinsBalance ?? 0) > 0
            || (xpBalance ?? 0) > 0
            || !(badgesUnlocked ?? []).isEmpty
    }
}

struct Badge: Codable, Sendable, Identifiable {
    let badgeId: String
    let name: String?
    let earnedAt: String?

    var id: String { badgeId }
}

struct StreakInfo: Codable, Sendable {
    let current: Int?
    let longest: Int?
    let unit: String?
}

struct CoachResponse: Codable, Sendable {
    let schemaVersion: String?
    let exposureId: String?
    let message: CoachMessage?
    let ask: CoachAsk?
    let quickReplies: [QuickReply]?
    let citations: [Citation]?
    let safety: SafetyInfo?
}

struct CoachMessage: Codable, Sendable {
    let tone: String?
    let blocks: [MessageBlock]?
}

struct MessageBlock: Codable, Sendable, Identifiable {
    let kind: String
    let text: String

    var id: String { "\(kind)_\(text.prefix(20))" }
}

struct CoachAsk: Codable, Sendable {
    let type: String?
    let text: String?
    let choices: [AskChoice]?
}

struct AskChoice: Codable, Sendable, Identifiable {
    let label: String
    let value: String

    var id: String { value }
}

struct QuickReply: Codable, Sendable, Identifiable {
    let label: String
    let value: String

    var id: String { value }
}

struct Citation: Codable, Sendable {
    let snippetId: String?
    let source: String?
    let url: String?
}

struct SafetyInfo: Codable, Sendable {
    let level: String?
    let disclaimer: String?
}

struct StateMeta: Codable, Sendable {
    let generatedAt: String?
    let cache: CacheInfo?
    let performance: PerformanceInfo?
}

struct CacheInfo: Codable, Sendable {
    let status: String?
    let ttlSeconds: Int?
}

struct PerformanceInfo: Codable, Sendable {
    let latencyMs: Int?
    let llmLatencyMs: Int?
}

// MARK: - Generic JSON Value

/// Sendable-safe type-erased Codable wrapper for dynamic JSON values.
enum AnyCodable: Codable, Sendable {
    case int(Int)
    case double(Double)
    case bool(Bool)
    case string(String)
    case array([AnyCodable])
    case dict([String: AnyCodable])
    case null

    /// Convenience accessor for string values.
    var stringValue: String? {
        if case .string(let s) = self { return s }
        return nil
    }

    /// Convenience accessor for int values.
    var intValue: Int? {
        if case .int(let i) = self { return i }
        return nil
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let val = try? container.decode(Int.self) {
            self = .int(val)
        } else if let val = try? container.decode(Double.self) {
            self = .double(val)
        } else if let val = try? container.decode(Bool.self) {
            self = .bool(val)
        } else if let val = try? container.decode(String.self) {
            self = .string(val)
        } else if let val = try? container.decode([AnyCodable].self) {
            self = .array(val)
        } else if let val = try? container.decode([String: AnyCodable].self) {
            self = .dict(val)
        } else {
            self = .null
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let val): try container.encode(val)
        case .double(let val): try container.encode(val)
        case .bool(let val): try container.encode(val)
        case .string(let val): try container.encode(val)
        case .array(let val): try container.encode(val)
        case .dict(let val): try container.encode(val)
        case .null: try container.encodeNil()
        }
    }
}

// MARK: - Meal Context (§6.2/§6.3)

/// User's meal patterns from backend `/state/home` → `meal_context`.
///
/// Provides dynamic meal time detection, contextual prompts, and food search boosting.
struct MealContext: Codable, Sendable {
    let typicalBreakfastTime: String?  // "07:30" format
    let typicalLunchTime: String?      // "12:00"
    let typicalDinnerTime: String?     // "18:30"
    let lastMealTime: String?          // ISO 8601 or "HH:mm"
    let mostCommonFoods: [String]?     // ["chicken", "rice", "salad"]
    let mostCommonPlaces: [String]?    // ["home", "office"]
    let mealTypeCounts7d: [String: Int]?  // {"breakfast": 5, "lunch": 6, "dinner": 7}
    let loggingStreak7d: Int?
    let breakfastSkips7d: Int?

    /// Parses a "HH:mm" time string into hour and minute components.
    static func parseTime(_ timeString: String?) -> (hour: Int, minute: Int)? {
        guard let time = timeString else { return nil }
        let parts = time.split(separator: ":")
        guard parts.count >= 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else { return nil }
        return (hour, minute)
    }
}

// MARK: - Science Library Response

struct ScienceLibraryResponse: Codable, Sendable {
    let view: String?
    let scienceLibrary: ScienceLibraryData?
}

struct ScienceLibraryData: Codable, Sendable {
    let domains: [String]?
    let sources: [EvidenceSource]?
    let totalCount: Int?
}

// MARK: - Celebration Report Response

struct CelebrationReportResponse: Codable, Sendable {
    let status: String?
}
