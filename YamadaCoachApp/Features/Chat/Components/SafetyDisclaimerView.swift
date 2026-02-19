import SwiftUI

/// AI + medical disclaimer shown at the top of the chat screen.
///
/// Per SSOT §4.6 / Step 4 Onboarding:
/// "Powered by AI. Not a substitute for medical advice."
/// If safety.level == "elevated", shows an additional disclaimer.
struct SafetyDisclaimerView: View {
    let safety: SafetyInfo?

    var body: some View {
        VStack(spacing: 4) {
            Text("Powered by AI. Not a substitute for medical advice.")
                .font(.caption2)
                .accessibleTertiaryForeground()
                .multilineTextAlignment(.center)

            if let disclaimer = safety?.disclaimer, safety?.level == "elevated" {
                Text(disclaimer)
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
