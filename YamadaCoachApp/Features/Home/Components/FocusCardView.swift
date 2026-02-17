import SwiftUI

/// Dynamic single-card for Today's Focus — card_type determines content.
///
/// Types: coach_feedback, habit, celebration, recovery, disclosure,
/// outcome_setup, narrative, suggestion
struct FocusCardView: View {
    let card: FocusCard

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Card type indicator
            HStack {
                Image(systemName: iconName)
                    .foregroundStyle(iconColor)
                Text(cardTitle)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }

            // Content (from dynamic content dict)
            if let text = card.content?["text"]?.stringValue {
                Text(text)
                    .font(.body)
            }

            // Actions
            if let actions = card.actions {
                HStack(spacing: 12) {
                    ForEach(actions) { action in
                        Button(action.label) {
                            // TODO: Send event for action.eventType
                        }
                        .buttonStyle(.bordered)
                        .tint(action.style == "primary" ? .accentColor : .secondary)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var cardTitle: String {
        switch card.cardType {
        case "coach_feedback": "Coach Feedback"
        case "habit": "Today's Habit"
        case "celebration": "Celebration"
        case "recovery": "Welcome Back"
        case "suggestion": "Suggestion"
        case "narrative": "Your Story"
        default: "Focus"
        }
    }

    private var iconName: String {
        switch card.cardType {
        case "coach_feedback": "bubble.left.fill"
        case "habit": "checklist"
        case "celebration": "party.popper.fill"
        case "recovery": "heart.fill"
        case "suggestion": "lightbulb.fill"
        case "narrative": "book.fill"
        default: "star.fill"
        }
    }

    private var iconColor: Color {
        switch card.cardType {
        case "celebration": .orange
        case "recovery": .pink
        case "suggestion": .yellow
        default: .accentColor
        }
    }
}
