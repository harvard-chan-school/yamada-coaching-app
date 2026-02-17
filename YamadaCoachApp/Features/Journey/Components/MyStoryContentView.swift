import SwiftUI

/// My Story tab showing narrative journey chapters and milestones.
///
/// Per SSOT §8.2: AI-generated chapter names, milestone badges.
struct MyStoryContentView: View {
    let story: MyStory

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: YamadaTheme.Spacing.md) {
                // Milestones section
                if let milestones = story.milestones, !milestones.isEmpty {
                    VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
                        Text("Milestones")
                            .font(.headline)
                            .padding(.horizontal, YamadaTheme.Spacing.screenPadding)

                        ForEach(milestones) { milestone in
                            MilestoneRow(milestone: milestone)
                                .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                        }
                    }
                }

                // Story chapters
                if let chapters = story.chapters, !chapters.isEmpty {
                    VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
                        Text("Your Story")
                            .font(.headline)
                            .padding(.horizontal, YamadaTheme.Spacing.screenPadding)

                        ForEach(chapters) { chapter in
                            StoryChapterCard(chapter: chapter)
                                .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                        }
                    }
                }

                // Total days
                if let days = story.totalDaysActive {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundStyle(.secondary)
                        Text("\(days) days on your journey")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, YamadaTheme.Spacing.md)
                }
            }
            .padding(.top, YamadaTheme.Spacing.md)
        }
    }
}

// MARK: - Milestone Row

private struct MilestoneRow: View {
    let milestone: Milestone

    var body: some View {
        HStack(spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: milestone.isAchieved == true ? "medal.fill" : "circle.dotted")
                .foregroundStyle(milestone.isAchieved == true ? .yellow : .secondary)
                .font(.title3)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(milestone.title ?? "Milestone")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(milestone.isAchieved == true ? .primary : .secondary)

                if let desc = milestone.description {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                // Progress for unachieved milestones
                if milestone.isAchieved != true,
                   let current = milestone.progressCurrent,
                   let target = milestone.progressTarget {
                    ProgressView(value: Double(current), total: Double(target))
                        .tint(.accentColor)
                    Text("Day \(current) of \(target)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            if milestone.isAchieved == true {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
    }
}

// MARK: - Story Chapter Card

private struct StoryChapterCard: View {
    let chapter: StoryChapter

    var body: some View {
        VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
            HStack {
                if chapter.isCurrentWeek == true {
                    Text("CURRENT")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.15))
                        .foregroundStyle(Color.accentColor)
                        .clipShape(Capsule())
                }

                if let week = chapter.weekNumber {
                    Text("Week \(week)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            if let title = chapter.title {
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }

            if let narrative = chapter.narrative {
                Text(narrative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
    }
}
