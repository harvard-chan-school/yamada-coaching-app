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
    var additionalSources: [EvidenceSource]? = nil
    let onDismiss: () -> Void
    /// Callback to navigate to Science Library (Layer 3) filtered to this source.
    var onExploreMore: ((String?) -> Void)?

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

            // Freshness check (§10D.3): flag sources older than 6 months
            if let verifiedAt = source.lastVerifiedAt, isStale(verifiedAt) {
                HStack(spacing: 4) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    Text("Source under review — last verified \(formattedDate(verifiedAt))")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            // Additional sources (§10D: multiple source display)
            if let additional = additionalSources, !additional.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Also supported by:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(additional) { extra in
                        HStack(spacing: 6) {
                            Image(systemName: "building.columns")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(extra.institution ?? extra.institutionShort ?? "Research source")
                                .font(.caption)
                            if let level = extra.evidenceLevel {
                                Text("(\(level))")
                                    .font(.caption2)
                                    .accessibleTertiaryForeground()
                            }
                        }
                    }
                }
            }

            HStack(spacing: 16) {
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

                // Layer 3 deep link (§10D: Evidence → Science Library)
                if let onExploreMore {
                    Button {
                        onExploreMore(source.sourceId)
                    } label: {
                        HStack(spacing: 4) {
                            Text("Explore more science")
                                .font(.subheadline)
                            Image(systemName: "books.vertical.fill")
                                .font(.caption)
                        }
                    }
                }
            }
        }
        .padding()
        .accessibilityElement(children: .contain)
    }

    // MARK: - Freshness Helpers (T130: §10D.3)

    /// Returns true if the verification date is older than 6 months.
    private func isStale(_ isoDate: String) -> Bool {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: isoDate) ?? ISO8601DateFormatter().date(from: isoDate) else {
            return false
        }
        let sixMonthsAgo = Calendar.current.date(byAdding: .month, value: -6, to: Date()) ?? Date()
        return date < sixMonthsAgo
    }

    private func formattedDate(_ isoDate: String) -> String {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: isoDate) else { return isoDate }
        let display = DateFormatter()
        display.dateStyle = .medium
        display.timeStyle = .none
        return display.string(from: date)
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
                    .accessibleTertiaryForeground()
                    .italic()
            }
        }
        .accessibilityLabel("Evidence strength: \(label)")
    }
}
