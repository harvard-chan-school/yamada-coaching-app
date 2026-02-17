import SwiftUI

/// Evidence Card (Layer 2) — bottom sheet showing scientific source details.
///
/// Per SSOT §1.7.2:
/// - Institution name + icon
/// - Claim summary in plain language (1-2 sentences)
/// - Evidence strength: dot indicator (Strong ●●●● / Moderate ●●●○ / Emerging ●●○○)
/// - "See full source" link + Close button
struct EvidenceCardView: View {
    let source: EvidenceSource
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: "book.fill")
                    .foregroundStyle(Color.accentColor)
                Text("The science behind this")
                    .font(.headline)
                Spacer()
                Button { onDismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.title3)
                }
                .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
            }

            // Institution
            if let institution = source.institution {
                HStack(spacing: 8) {
                    Image(systemName: "building.columns.fill")
                        .foregroundStyle(.secondary)
                    Text(institution)
                        .font(.subheadline.weight(.medium))
                }
            }

            // Claim summary
            if let claim = source.claimSummary {
                Text(claim)
                    .font(.body)
                    .foregroundStyle(.primary)
            }

            // Evidence strength
            if let level = source.evidenceLevel {
                EvidenceStrengthIndicator(level: level)
            }

            // Source link
            if let urlString = source.sourceUrl, let url = URL(string: urlString) {
                Link(destination: url) {
                    HStack(spacing: 4) {
                        Text("See full source")
                            .font(.subheadline)
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                }
            }
        }
        .padding()
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Evidence Strength Indicator

/// Dot-based evidence strength display.
///
/// Per SSOT: no numeric scores — only visual dots.
/// Strong ●●●● / Moderate ●●●○ / Emerging ●●○○
struct EvidenceStrengthIndicator: View {
    let level: String

    private var filledDots: Int {
        switch level {
        case "strong": 4
        case "moderate": 3
        case "emerging": 2
        default: 1
        }
    }

    private var label: String {
        switch level {
        case "strong": "Strong evidence"
        case "moderate": "Moderate evidence"
        case "emerging": "Emerging research"
        default: "Evidence"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text("Evidence strength:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(spacing: 3) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index < filledDots ? Color.accentColor : Color(.systemGray4))
                            .frame(width: 8, height: 8)
                    }
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Emerging disclaimer per SSOT
            if level == "emerging" {
                Text("This is emerging research — more studies are needed.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .italic()
            }
        }
        .accessibilityLabel("Evidence strength: \(label)")
    }
}
