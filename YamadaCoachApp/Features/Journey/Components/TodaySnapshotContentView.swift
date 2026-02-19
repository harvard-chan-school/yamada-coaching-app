import SwiftUI

/// Today tab content showing daily progress snapshot.
///
/// Per SSOT §8.2: meals logged, habits completed, coach note, calories + PFC.
struct TodaySnapshotContentView: View {
    let snapshot: TodaySnapshot

    var body: some View {
        ScrollView {
            VStack(spacing: YamadaTheme.Spacing.md) {
                // Meals & Habits summary
                HStack(spacing: YamadaTheme.Spacing.md) {
                    ProgressCard(
                        title: "Meals",
                        current: snapshot.mealsLogged ?? 0,
                        target: snapshot.mealsTarget ?? 3,
                        icon: "fork.knife",
                        color: .orange
                    )
                    ProgressCard(
                        title: "Habits",
                        current: snapshot.habitsCompleted ?? 0,
                        target: snapshot.habitsTotal ?? 3,
                        icon: "checkmark.circle",
                        color: .green
                    )
                }
                .padding(.horizontal, YamadaTheme.Spacing.screenPadding)

                // Coach note
                if let note = snapshot.coachNote {
                    HStack(alignment: .top, spacing: YamadaTheme.Spacing.sm) {
                        Image(systemName: "quote.opening")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        Text(note)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .italic()
                    }
                    .padding(YamadaTheme.Spacing.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
                    .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Calories
                if let consumed = snapshot.caloriesConsumed, let target = snapshot.caloriesTarget {
                    CalorieProgressCard(consumed: consumed, target: target)
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Macros
                if let macros = snapshot.macros {
                    MacroBreakdownCard(macros: macros)
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }
            }
            .padding(.top, YamadaTheme.Spacing.md)
        }
    }
}

// MARK: - Progress Card

private struct ProgressCard: View {
    let title: String
    let current: Int
    let target: Int
    let icon: String
    let color: Color

    private var ratio: Double {
        guard target > 0 else { return 0 }
        return min(Double(current) / Double(target), 1.0)
    }

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)

            Text("\(current)/\(target)")
                .font(.title3.weight(.semibold))

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            ProgressView(value: ratio)
                .tint(color)
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(current) of \(target)")
        .accessibilityValue("\(Int(ratio * 100)) percent")
    }
}

// MARK: - Calorie Progress Card

private struct CalorieProgressCard: View {
    let consumed: Int
    let target: Int

    private var ratio: Double {
        guard target > 0 else { return 0 }
        return min(Double(consumed) / Double(target), 1.0)
    }

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.sm) {
            HStack {
                Text("Calories")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(consumed) / \(target)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: ratio)
                .tint(ratio > 1.0 ? .red : .blue)
            Text("\(Int(ratio * 100))%")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Calories: \(consumed) of \(target), \(Int(ratio * 100)) percent")
    }
}

// MARK: - Macro Breakdown Card

private struct MacroBreakdownCard: View {
    let macros: MacroSummary

    var body: some View {
        VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
            Text("Macros")
                .font(.subheadline.weight(.medium))

            HStack(spacing: YamadaTheme.Spacing.lg) {
                MacroBar(label: "Protein", value: macros.proteinG ?? 0, target: macros.proteinTarget ?? 100, unit: "g", color: .blue)
                MacroBar(label: "Fat", value: macros.fatG ?? 0, target: macros.fatTarget ?? 65, unit: "g", color: .orange)
                MacroBar(label: "Carbs", value: macros.carbsG ?? 0, target: macros.carbsTarget ?? 250, unit: "g", color: .green)
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
    }
}

private struct MacroBar: View {
    let label: String
    let value: Double
    let target: Double
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(String(format: "%.0f", value))
                .font(.headline)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            ProgressView(value: min(value / max(target, 1), 1.0))
                .tint(color)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(String(format: "%.0f", value))\(unit)")
    }
}
