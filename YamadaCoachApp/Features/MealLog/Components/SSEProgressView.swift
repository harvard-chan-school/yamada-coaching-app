import SwiftUI

/// SSE-style progress display during meal analysis.
///
/// Per SSOT §6.2: shows 4 simplified stages (scanning → analyzing → matching → calculating → done)
/// with a progress bar and current stage message.
struct SSEProgressView: View {
    let progress: Int
    let message: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var currentGroup: AnalysisDisplayGroup {
        if progress >= 100 { return .done }
        if progress >= 90 { return .calculating }
        if progress >= 45 { return .matching }
        if progress >= 10 { return .analyzing }
        return .scanning
    }

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Spacer()

            // Animated icon
            Image(systemName: currentGroup.icon)
                .font(.system(size: 56))
                .foregroundStyle(progress >= 100 ? Color.green : Color.accentColor)
                .symbolEffect(.pulse, options: .repeating, isActive: progress < 100 && !reduceMotion)

            // Progress bar
            VStack(spacing: YamadaTheme.Spacing.sm) {
                ProgressView(value: Double(progress), total: 100)
                    .tint(progress >= 100 ? .green : .accentColor)
                    .animation(.easeInOut(duration: 0.3), value: progress)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .contentTransition(.numericText())
                    .animation(.easeInOut, value: message)
            }
            .padding(.horizontal, YamadaTheme.Spacing.xl)

            // Stage indicators
            HStack(spacing: YamadaTheme.Spacing.md) {
                ForEach(Array(AnalysisDisplayGroup.allCases.prefix(4).enumerated()), id: \.element) { index, group in
                    StageIndicatorDot(
                        label: stageLabel(for: index),
                        isActive: currentGroup == group,
                        isCompleted: groupOrder(currentGroup) > index
                    )
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Analyzing meal, \(progress) percent complete. \(message)")
    }

    private func stageLabel(for index: Int) -> String {
        switch index {
        case 0: "Scan"
        case 1: "Analyze"
        case 2: "Match"
        case 3: "Calculate"
        default: ""
        }
    }

    private func groupOrder(_ group: AnalysisDisplayGroup) -> Int {
        switch group {
        case .scanning: 0
        case .analyzing: 1
        case .matching: 2
        case .calculating: 3
        case .done: 4
        }
    }
}

// MARK: - Stage Indicator Dot

private struct StageIndicatorDot: View {
    let label: String
    let isActive: Bool
    let isCompleted: Bool

    var body: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(isCompleted ? Color.green : (isActive ? Color.accentColor : Color(.systemGray4)))
                .frame(width: 12, height: 12)
                .overlay {
                    if isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .scaleEffect(isActive ? 1.3 : 1.0)
                .animation(.spring(response: 0.3), value: isActive)

            Text(label)
                .font(.caption2)
                .foregroundStyle(isActive || isCompleted ? .primary : .tertiary)
        }
    }
}
