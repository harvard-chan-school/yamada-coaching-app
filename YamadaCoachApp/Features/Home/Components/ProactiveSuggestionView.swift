import SwiftUI

/// Proactive AI suggestion card — shows context-aware, anticipatory, or preventive suggestions.
///
/// Per SSOT §10B.2: every suggestion includes a "why" explanation
/// and offers dismiss/snooze/act actions.
struct ProactiveSuggestionView: View {
    let suggestion: ProactiveSuggestion
    /// Trust Calibration stage for stage-dependent UI (§10C.1)
    var trustStage: TrustStage = .exploring
    var onAct: (() -> Void)?
    var onDismiss: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header — type-specific icon, color, and label (§10B.1)
            HStack(spacing: 6) {
                Image(systemName: iconName)
                    .foregroundStyle(typeColor)
                Text(typeLabel)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Spacer()
                if let confidence = suggestion.confidenceLevel {
                    Text(confidence)
                        .font(.caption2)
                        .accessibleTertiaryForeground()
                }
            }

            // Suggestion text
            if let text = suggestion.text {
                Text(text)
                    .font(.body)
            }

            // Explanation ("why") — always shown for Exploring/Building stages (§10C.1)
            if let explanation = suggestion.explanation {
                Text(explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Trust stage-dependent actions (§10C.1)
            switch trustStage {
            case .exploring:
                // Always present options + always ask
                HStack(spacing: 12) {
                    Button("Try this") { onAct?() }
                        .buttonStyle(.bordered)
                        .tint(.accentColor)
                    Button("Show others") { onDismiss?() }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                    Button("Not now") { onDismiss?() }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                }
            case .building:
                // Recommend + confirm
                HStack(spacing: 12) {
                    Button("Sounds good") { onAct?() }
                        .buttonStyle(.bordered)
                        .tint(.accentColor)
                    Button("Not now") { onDismiss?() }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                }
            case .established:
                // Default action + opt-out
                HStack(spacing: 12) {
                    Button("Change") { onDismiss?() }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                }
                .onAppear { onAct?() } // Auto-act for established trust
            case .mature:
                // Auto-action + report only
                HStack(spacing: 12) {
                    Button("See why") { onAct?() }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                }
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

    /// Type-specific accent color (§10B.1)
    private var typeColor: Color {
        switch suggestion.type {
        case "context_aware": .blue
        case "anticipatory_insight": .purple
        case "preventive_nudge": .orange
        default: .yellow
        }
    }

    /// Type-specific header label (§10B.1)
    private var typeLabel: String {
        switch suggestion.type {
        case "context_aware": "Right now"
        case "anticipatory_insight": "Looking ahead"
        case "preventive_nudge": "Heads up"
        default: "Suggestion"
        }
    }
}
