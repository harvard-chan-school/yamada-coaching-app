import SwiftUI

/// Weekly trends tab showing 7-day overview.
///
/// Per SSOT §8.2: daily dots, weekly win, tip, weight trend.
struct WeeklyTrendsContentView: View {
    let trends: WeeklyTrends

    var body: some View {
        ScrollView {
            VStack(spacing: YamadaTheme.Spacing.md) {
                // Day dots row
                if let days = trends.days {
                    DayDotsRow(days: days)
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Streak
                if let streak = trends.streakCurrent, streak > 0 {
                    HStack(spacing: YamadaTheme.Spacing.sm) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("\(streak)-day streak")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                    }
                    .padding(YamadaTheme.Spacing.cardPadding)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
                    .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Weekly win
                if let win = trends.weeklyWin {
                    InsightCard(
                        icon: "trophy.fill",
                        iconColor: .yellow,
                        label: "Win",
                        text: win
                    )
                    .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Weekly tip
                if let tip = trends.weeklyTip {
                    InsightCard(
                        icon: "lightbulb.fill",
                        iconColor: .blue,
                        label: "Tip",
                        text: tip
                    )
                    .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Weight trend
                if let weight = trends.weightTrend {
                    WeightTrendCard(trend: weight)
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }
            }
            .padding(.top, YamadaTheme.Spacing.md)
        }
    }
}

// MARK: - Day Dots Row

private struct DayDotsRow: View {
    let days: [DayStatus]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                VStack(spacing: 6) {
                    Text(day.dayLabel.prefix(3))
                        .font(.caption2)
                        .foregroundStyle(day.isToday == true ? .primary : .secondary)

                    Circle()
                        .fill(dotColor(for: day))
                        .frame(width: 24, height: 24)
                        .overlay {
                            if day.logged == true {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                            } else if day.isToday == true {
                                Circle()
                                    .stroke(Color.accentColor, lineWidth: 2)
                                    .frame(width: 22, height: 22)
                            }
                        }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
    }

    private func dotColor(for day: DayStatus) -> Color {
        if day.logged == true { return .green }
        if day.isToday == true { return Color(.systemGray5) }
        return Color(.systemGray5)
    }
}

// MARK: - Insight Card

private struct InsightCard: View {
    let icon: String
    let iconColor: Color
    let label: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.subheadline)
            }
            Spacer()
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
    }
}

// MARK: - Weight Trend Card

private struct WeightTrendCard: View {
    let trend: WeightTrend

    private var arrow: String {
        guard let change = trend.changeLbs else { return "arrow.right" }
        return change < 0 ? "arrow.down.right" : "arrow.up.right"
    }

    private var changeText: String {
        guard let change = trend.changeLbs else { return "No change" }
        let sign = change > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", change)) lbs"
    }

    var body: some View {
        HStack(spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: arrow)
                .foregroundStyle(.secondary)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text("Weight trend")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(changeText)
                    .font(.subheadline.weight(.medium))
            }
            Spacer()
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
    }
}
