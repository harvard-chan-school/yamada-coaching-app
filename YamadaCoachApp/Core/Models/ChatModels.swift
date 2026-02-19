import Foundation

// MARK: - Chat Response

struct ChatResponse: Codable, Sendable {
    let messages: [ChatMessageResponse]?
    let splitCount: Int?
    let typingDelayMs: Int?
    let evidence: Evidence?
    let displayHints: [String: AnyCodable]?
    let clarificationNeeded: Bool?
    let clarificationText: String?
}

struct ChatMessageResponse: Codable, Sendable, Identifiable {
    let role: String?
    let content: String?
    let messageType: String?
    let index: Int?
    let isLast: Bool?

    var id: String { "\(index ?? 0)_\(content?.prefix(20) ?? "")" }
}

struct ChatHistoryResponse: Codable, Sendable {
    let messages: [ChatHistoryMessage]?
    let hasMore: Bool?
    let limit: Int?
}

struct ChatHistoryMessage: Codable, Sendable, Identifiable {
    let messageId: String
    let role: String
    let content: String
    let messageType: String?
    let exposureId: String?
    let institutionShort: String?
    var institution: String? = nil
    var claimSummary: String? = nil
    var evidenceLevel: String? = nil
    var sourceUrl: String? = nil
    var additionalSourceIds: [String]? = nil
    let createdAt: String?

    var id: String { messageId }
}

// MARK: - Event Models

struct EventEnvelope: Codable, Sendable {
    let requestId: String
    let userId: String
    let eventType: String
    let locale: String
    let timezone: String
    let normalizedEvent: [String: AnyCodable]?
    let normalizedUserState: [String: AnyCodable]?
    let context: [String: AnyCodable]?

    init(
        userId: String,
        eventType: String,
        locale: String = "US",
        timezone: String = TimeZone.current.identifier,
        normalizedEvent: [String: AnyCodable]? = nil,
        normalizedUserState: [String: AnyCodable]? = nil,
        context: [String: AnyCodable]? = nil
    ) {
        self.requestId = UUID().uuidString
        self.userId = userId
        self.eventType = eventType
        self.locale = locale
        self.timezone = timezone
        self.normalizedEvent = normalizedEvent
        self.normalizedUserState = normalizedUserState
        self.context = context
    }
}

struct EventResponse: Codable, Sendable {
    let eventId: String?
    let status: String?
    let userId: String?
}

// MARK: - Event Batch Models (POST /events/batch)

struct EventBatchRequest: Codable, Sendable {
    let userId: String
    let events: [EventEnvelope]
}

struct EventBatchResponse: Codable, Sendable {
    let status: String?
    let processedCount: Int?
    let totalCount: Int?
    let results: [EventBatchResultItem]?
    let reconnectionMessage: String?
}

struct EventBatchResultItem: Codable, Sendable {
    let status: String?
    let eventType: String?
    let reason: String?
}

// MARK: - Todo Models

struct TodosResponse: Codable, Sendable {
    let todos: [TodoItem]?
}

struct TodoActionResponse: Codable, Sendable {
    let status: String?
    let planState: PlanState?
    let todo: TodoItem?
}

// MARK: - Onboarding Models

struct OnboardingStatus: Codable, Sendable {
    let currentStep: Int?
    let totalSteps: Int?
    let completed: Bool?
    let progressRatio: Double?
    let stepData: OnboardingStepData?
    let onboardingCompletedAt: String?
}

struct OnboardingStepData: Codable, Sendable {
    let title: String?
    let description: String?
    let estimatedTimeSec: String?
}
