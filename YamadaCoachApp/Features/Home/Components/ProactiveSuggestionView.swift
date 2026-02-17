import SwiftUI

/// Proactive AI suggestion card — shows context-aware, anticipatory, or preventive suggestions.
///
/// Per SSOT §10B.2: every suggestion includes a "why" explanation
/// and offers dismiss/snooze/act actions.
struct ProactiveSuggestionView: View {
    let suggestion: ProactiveSuggestion

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack(spacing: 6) {
                Image(systemName: iconName)
                    .foregroundStyle(.yellow)
                Text("Suggestion")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Spacer()
                if let confidence = suggestion.confidenceLevel {
                    Text(confidence)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            // Suggestion text
            if let text = suggestion.text {
                Text(text)
                    .font(.body)
            }

            // Explanation ("why")
            if let explanation = suggestion.explanation {
                Text(explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Actions: Act / Dismiss
            HStack(spacing: 12) {
                Button("Sounds good") {
                    // TODO: Send proactive_suggestion_acted event
                }
                .buttonStyle(.bordered)
                .tint(.accentColor)

                Button("Not now") {
                    // TODO: Send proactive_suggestion_dismissed event
                }
                .buttonStyle(.bordered)
                .tint(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private var iconName: String {
        switch suggestion.type {
        case "context_aware": "clock.fill"
        case "anticipatory_insight": "sparkles"
        case "preventive_nudge": "shield.fill"
        default: "lightbulb.fill"
        }
    }
}
