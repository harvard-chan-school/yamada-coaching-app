import Foundation

/// Trust Calibration 4-stage model per SSOT §10C.
///
/// Over-trust も Under-trust も防ぎ、「Appropriate Reliance」を段階的に構築する。
enum TrustStage: String, Codable, Sendable, CaseIterable {
    /// Day 1-7: 最低自律性。全て「提案→承認」形式。
    case exploring
    /// Week 2-4: 中自律性。推奨+理由を提示。
    case building
    /// Month 2+: 高自律性。デフォルト行動+オプトアウト。
    case established
    /// Month 3+: 最高自律性。自動行動+報告。
    case mature

    /// Parses a backend string into a TrustStage, defaulting to `.exploring`.
    init(rawString: String?) {
        self = TrustStage(rawValue: rawString ?? "") ?? .exploring
    }

    /// Ordinal index for comparison (0=exploring, 3=mature).
    var ordinal: Int {
        switch self {
        case .exploring: 0
        case .building: 1
        case .established: 2
        case .mature: 3
        }
    }

    /// Display label for the stage.
    var displayLabel: String {
        switch self {
        case .exploring: "Getting to Know You"
        case .building: "Building Trust"
        case .established: "Established Partner"
        case .mature: "Trusted Advisor"
        }
    }

    /// Typical time period description.
    var periodDescription: String {
        switch self {
        case .exploring: "Day 1–7"
        case .building: "Week 2–4"
        case .established: "Month 2+"
        case .mature: "Month 3+"
        }
    }

    /// Whether the next stage exists.
    var hasNextStage: Bool {
        ordinal < TrustStage.allCases.count - 1
    }
}

/// Describes how the AI coach should behave at a given trust stage.
///
/// Per §10C.1: each stage defines different autonomy levels and UI patterns.
struct TrustBehavior: Sendable, Equatable {
    /// Whether user confirmation is required before the coach acts.
    let requiresConfirmation: Bool

    /// Whether the coach can set defaults the user opts out of.
    let canSetDefaults: Bool

    /// Whether the coach can auto-act and just report.
    let canAutoAct: Bool

    /// Maximum number of options to present in the exploring stage.
    let maxSuggestionOptions: Int

    /// Template for how suggestions are phrased.
    let suggestionTemplate: SuggestionTemplate

    /// Template for confidence level descriptions per §10C.2.
    let confidenceTemplates: ConfidenceTemplates
}

/// How the coach phrases suggestions at each trust stage.
enum SuggestionTemplate: String, Sendable {
    /// "Here are N options. Which one feels right?"
    case choicePresentation
    /// "I'd suggest X because [reason]. OK?"
    case recommendationWithReason
    /// "I've set X as today's focus. [Change]"
    case defaultWithOptOut
    /// "I adjusted your plan based on yesterday. [See why]"
    case autoActionWithReport
}

/// Confidence level language per §10C.2.
///
/// AI推奨に確信度を暗示的に表示（数値ではなく表現で）。
struct ConfidenceTemplates: Sendable, Equatable {
    let high: String
    let medium: String
    let low: String

    func template(for level: ConfidenceLevel) -> String {
        switch level {
        case .high: high
        case .medium: medium
        case .low: low
        }
    }
}

/// Confidence level for AI recommendations.
enum ConfidenceLevel: String, Codable, Sendable {
    case high
    case medium
    case low

    init(rawString: String?) {
        self = ConfidenceLevel(rawValue: rawString ?? "") ?? .medium
    }
}
