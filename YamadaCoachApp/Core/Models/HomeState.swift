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
    let activeHabits: [ActiveHabit]?
    let bookend: Bookend?
    let identityReinforcement: IdentityReinforcement?
    let proactiveSuggestion: ProactiveSuggestion?
    let evidence: Evidence?
    let onboardingState: OnboardingState?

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
}

struct EvidenceSource: Codable, Sendable, Identifiable {
    let sourceId: String?
    let institution: String?
    let institutionShort: String?
    let claimSummary: String?
    let evidenceLevel: String?
    let sourceUrl: String?

    var id: String { sourceId ?? UUID().uuidString }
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
    let suggestions: [TodoItem]?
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
    let points: Int?
    let badges: [Badge]?
    let streaks: StreakInfo?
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
