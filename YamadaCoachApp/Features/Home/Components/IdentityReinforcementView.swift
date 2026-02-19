import SwiftUI

/// Identity-based motivation — "You're someone who..."
///
/// Per SSOT §5.2: Identity-Based Habit Formation.
/// Phrases evolve through phases: introduction → growth → reinforcement.
struct IdentityReinforcementView: View {
    let identity: IdentityReinforcement

    var body: some View {
        if identity.enabled == true, let phrase = identity.currentIdentity {
            let displayText = phrase.hasPrefix("You're ") ? phrase : "You're \(phrase)"
            HStack(spacing: 10) {
                Image(systemName: "person.fill.checkmark")
                    .foregroundStyle(.mint)
                    .font(.title3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(displayText)
                        .font(.subheadline.weight(.medium))
                    if let phase = identity.phase {
                        Text(phaseLabel(phase))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.mint.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Identity: \(displayText)")
        }
    }

    private func phaseLabel(_ phase: String) -> String {
        switch phase {
        case "introduction": "Getting to know you"
        case "growth": "Growing stronger"
        case "reinforcement": "This is who you are"
        default: ""
        }
    }
}
