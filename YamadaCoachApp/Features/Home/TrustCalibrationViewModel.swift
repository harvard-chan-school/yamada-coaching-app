import Foundation
import Observation

/// ViewModel for Trust Calibration progression per SSOT §10C.
///
/// Interprets the `trustStage` from HomeState and provides
/// stage-appropriate UI behavior hints, confidence formatting,
/// and suggestion phrasing.
@MainActor
@Observable
final class TrustCalibrationViewModel {

    // MARK: - State

    private(set) var currentStage: TrustStage = .exploring
    private(set) var previousStage: TrustStage?
    private(set) var stageTransitioned: Bool = false

    // MARK: - Update

    /// Updates the trust stage from the HomeState's trustStage string.
    /// Returns true if a stage transition occurred.
    @discardableResult
    func updateStage(from trustStageString: String?) -> Bool {
        let newStage = TrustStage(rawString: trustStageString)
        if newStage != currentStage {
            previousStage = currentStage
            currentStage = newStage
            stageTransitioned = true
            return true
        }
        stageTransitioned = false
        return false
    }

    /// Clears the transition flag after it has been handled.
    func clearTransition() {
        stageTransitioned = false
        previousStage = nil
    }

    // MARK: - Behavior

    /// Returns the trust behavior configuration for the current stage.
    var behavior: TrustBehavior {
        Self.behavior(for: currentStage)
    }

    /// Returns trust behavior for a given stage.
    static func behavior(for stage: TrustStage) -> TrustBehavior {
        switch stage {
        case .exploring:
            return TrustBehavior(
                requiresConfirmation: true,
                canSetDefaults: false,
                canAutoAct: false,
                maxSuggestionOptions: 3,
                suggestionTemplate: .choicePresentation,
                confidenceTemplates: ConfidenceTemplates(
                    high: "Based on what I've seen so far, I think",
                    medium: "One idea that might work for you is",
                    low: "I'm still learning your preferences, but one option could be"
                )
            )
        case .building:
            return TrustBehavior(
                requiresConfirmation: true,
                canSetDefaults: false,
                canAutoAct: false,
                maxSuggestionOptions: 2,
                suggestionTemplate: .recommendationWithReason,
                confidenceTemplates: ConfidenceTemplates(
                    high: "Based on your patterns, I'd recommend",
                    medium: "I think this might work for you",
                    low: "I'm not sure, but one option could be"
                )
            )
        case .established:
            return TrustBehavior(
                requiresConfirmation: false,
                canSetDefaults: true,
                canAutoAct: false,
                maxSuggestionOptions: 1,
                suggestionTemplate: .defaultWithOptOut,
                confidenceTemplates: ConfidenceTemplates(
                    high: "Based on your 30 days of data, I'm pretty sure",
                    medium: "I think this might work for you",
                    low: "I'm not sure, but one option could be"
                )
            )
        case .mature:
            return TrustBehavior(
                requiresConfirmation: false,
                canSetDefaults: true,
                canAutoAct: true,
                maxSuggestionOptions: 1,
                suggestionTemplate: .autoActionWithReport,
                confidenceTemplates: ConfidenceTemplates(
                    high: "Based on everything I know about you",
                    medium: "I think this might work for you",
                    low: "I'm not sure, but one option could be"
                )
            )
        }
    }

    // MARK: - Confidence Formatting

    /// Formats a confidence-prefixed suggestion string based on the current trust stage.
    func formatSuggestion(_ text: String, confidence: ConfidenceLevel) -> String {
        let prefix = behavior.confidenceTemplates.template(for: confidence)
        return "\(prefix) \(text)"
    }

    /// Returns the appropriate suggestion prompt for the current stage.
    func suggestionPrompt(optionCount: Int) -> String {
        switch behavior.suggestionTemplate {
        case .choicePresentation:
            return "Here are \(optionCount) options. Which one feels right?"
        case .recommendationWithReason:
            return "I'd suggest this because it fits your pattern. Sound good?"
        case .defaultWithOptOut:
            return "I've set this as today's focus."
        case .autoActionWithReport:
            return "I adjusted your plan based on yesterday."
        }
    }

    /// Returns the action label appropriate for the current stage.
    var primaryActionLabel: String {
        switch behavior.suggestionTemplate {
        case .choicePresentation: "Choose"
        case .recommendationWithReason: "OK"
        case .defaultWithOptOut: "Change"
        case .autoActionWithReport: "See why"
        }
    }

    /// Whether the UI should show a confirmation dialog for coach actions.
    var shouldShowConfirmation: Bool {
        behavior.requiresConfirmation
    }

    /// Whether the UI should show "Change" / "Undo" affordance.
    var shouldShowOptOut: Bool {
        behavior.canSetDefaults || behavior.canAutoAct
    }

    // MARK: - Confidence Prefix Application

    /// Applies a confidence prefix to a FocusCard's text content based on the current trust stage.
    ///
    /// Only applies to card types that benefit from confidence framing (coach_feedback, suggestion).
    /// Returns the original card unchanged for other types.
    func applyConfidencePrefix(to card: FocusCard) -> FocusCard {
        let prefixableTypes: Set<String> = ["coach_feedback", "suggestion", "disclosure"]
        guard let cardType = card.cardType,
              prefixableTypes.contains(cardType),
              let content = card.content,
              let text = content["text"]?.stringValue else {
            return card
        }

        let confidence = ConfidenceLevel(rawString: content["confidence_level"]?.stringValue)
        let prefixedText = formatSuggestion(text, confidence: confidence)

        var modifiedContent = content
        modifiedContent["text"] = .string(prefixedText)

        return FocusCard(
            cardType: card.cardType,
            priority: card.priority,
            content: modifiedContent,
            actions: card.actions
        )
    }

    /// Applies a confidence prefix to a ProactiveSuggestion's text based on the current trust stage.
    func applyConfidencePrefix(to suggestion: ProactiveSuggestion) -> ProactiveSuggestion {
        guard let text = suggestion.text else { return suggestion }

        let confidence = ConfidenceLevel(rawString: suggestion.confidenceLevel)
        let prefixedText = formatSuggestion(text, confidence: confidence)

        return ProactiveSuggestion(
            type: suggestion.type,
            confidenceLevel: suggestion.confidenceLevel,
            explanation: suggestion.explanation,
            text: prefixedText
        )
    }
}
