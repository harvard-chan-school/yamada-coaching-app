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

                // Skills Gained (T120: "What you can do now")
                if let skills = story.skillsGained, !skills.isEmpty {
                    SkillsGainedSection(skills: skills)
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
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

    private var isGrand: Bool {
        milestone.celebrationTierName == "grand"
    }

    var body: some View {
        HStack(spacing: YamadaTheme.Spacing.sm) {
            // Milestone icon — grand milestones get a special icon
            Image(systemName: milestoneIcon)
                .foregroundStyle(milestoneIconColor)
                .font(isGrand && milestone.isAchieved == true ? .title2 : .title3)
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

                // Milestone-type-specific celebratory message (T118)
                if milestone.isAchieved == true {
                    Text(milestone.celebratoryMessage)
                        .font(.caption)
                        .foregroundStyle(isGrand ? Color.orange : Color.accentColor)
                        .italic()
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
        .background(milestoneBackground)
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(milestoneAccessibilityLabel)
    }

    private var milestoneAccessibilityLabel: String {
        let title = milestone.title ?? "Milestone"
        let status = milestone.isAchieved == true ? "Achieved" : "In progress"
        if milestone.isAchieved == true {
            return "\(title), \(status). \(milestone.celebratoryMessage)"
        }
        if let current = milestone.progressCurrent, let target = milestone.progressTarget {
            return "\(title), \(status). Day \(current) of \(target)"
        }
        return "\(title), \(status)"
    }

    private var milestoneIcon: String {
        guard milestone.isAchieved == true else { return "circle.dotted" }
        switch milestone.milestoneType {
        case "7_day_streak", "30_day_streak":
            return "trophy.fill"
        case "3_day_streak", "14_day_streak":
            return "flame.fill"
        case "first_log":
            return "star.fill"
        case "first_habit":
            return "leaf.fill"
        case "skill_unlock":
            return "bolt.fill"
        default:
            return "medal.fill"
        }
    }

    private var milestoneIconColor: Color {
        guard milestone.isAchieved == true else { return .secondary }
        switch milestone.milestoneType {
        case "7_day_streak", "30_day_streak":
            return .orange
        case "3_day_streak", "14_day_streak":
            return .red
        case "skill_unlock":
            return .purple
        default:
            return .yellow
        }
    }

    private var milestoneBackground: Color {
        guard milestone.isAchieved == true, isGrand else {
            return Color(.secondarySystemGroupedBackground)
        }
        return Color.orange.opacity(0.08)
    }
}

// MARK: - Story Chapter Card

private struct StoryChapterCard: View {
    let chapter: StoryChapter
    @State private var isExpanded = false

    /// Whether this chapter represents a setback arc.
    private var isSetback: Bool { chapter.chapterType == "setback" }

    /// Whether this chapter represents a recovery arc.
    private var isRecovery: Bool { chapter.chapterType == "recovery" }

    /// Narrative arc badge info (T153: §8.2).
    private var arcBadge: (label: String, icon: String, color: Color)? {
        guard let arc = chapter.narrativeArcType else { return nil }
        switch arc {
        case "origin": return ("ORIGIN", "sparkle", .blue)
        case "growth": return ("GROWTH", "arrow.up.right", .green)
        case "streak": return ("STREAK", "flame.fill", .orange)
        case "reflection": return ("REFLECTION", "bubble.left.and.text.bubble.right", .purple)
        case "midpoint": return ("MIDPOINT", "flag.fill", .indigo)
        case "recovery": return ("RECOVERY", "arrow.counterclockwise", .teal)
        case "consistency": return ("CONSISTENCY", "checkmark.seal.fill", .mint)
        default: return nil
        }
    }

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

                // Setback badge (§7.1 — compassionate, no guilt)
                if isSetback {
                    Text("PAUSE")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.15))
                        .foregroundStyle(.orange)
                        .clipShape(Capsule())
                }

                // Recovery badge (§7.1)
                if isRecovery {
                    Text("COMEBACK")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.15))
                        .foregroundStyle(.green)
                        .clipShape(Capsule())
                }

                // Narrative arc badge (T153: §8.2)
                if let badge = arcBadge, !isSetback, !isRecovery {
                    HStack(spacing: 3) {
                        Image(systemName: badge.icon)
                            .font(.caption2)
                        Text(badge.label)
                            .font(.caption2.weight(.bold))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(badge.color.opacity(0.12))
                    .foregroundStyle(badge.color)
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

            // Setback → Recovery progressive narrative (T119)
            if isSetback {
                SetbackNarrativeView(chapter: chapter, isExpanded: $isExpanded)
            } else if isRecovery {
                RecoveryNarrativeView(chapter: chapter, isExpanded: $isExpanded)
            } else if let narrative = chapter.narrative {
                Text(narrative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 3)

                // "Read more" for long narratives (§7.1)
                if narrative.count > 120 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        Text(isExpanded ? "Show less" : "Read more")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(chapterBackground)
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(chapterAccessibilityLabel)
    }

    private var chapterAccessibilityLabel: String {
        var parts: [String] = []
        if chapter.isCurrentWeek == true { parts.append("Current week") }
        if isSetback { parts.append("Pause") }
        if isRecovery { parts.append("Comeback") }
        if let week = chapter.weekNumber { parts.append("Week \(week)") }
        if let title = chapter.title { parts.append(title) }
        if let narrative = chapter.narrative { parts.append(narrative) }
        return parts.joined(separator: ". ")
    }

    private var chapterBackground: Color {
        if isSetback { return Color.orange.opacity(0.05) }
        if isRecovery { return Color.green.opacity(0.05) }
        return Color(.secondarySystemGroupedBackground)
    }
}

// MARK: - Setback Narrative View (T119)

/// Compassionate setback narrative — no guilt, emphasizes that pauses are part of the journey.
///
/// Per SSOT §7.1 + §14.2: Setbacks are reframed as "pauses" in the story.
/// Progressive disclosure: short summary → expandable full narrative.
private struct SetbackNarrativeView: View {
    let chapter: StoryChapter
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Compassionate framing — always visible
            HStack(spacing: 6) {
                Image(systemName: "heart.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                Text("Life happened — and that's OK.")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.orange)
            }

            if let narrative = chapter.narrative {
                Text(narrative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 2)
            }

            // Expanded: show recovery framing
            if isExpanded {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.forward.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                    Text("Every return is a sign of strength, not failure.")
                        .font(.caption)
                        .foregroundStyle(.green)
                        .italic()
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                Text(isExpanded ? "Show less" : "Read more")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Color.accentColor)
            }
        }
    }
}

// MARK: - Recovery Narrative View (T119)

/// Recovery narrative — celebrates the comeback with progressive detail.
private struct RecoveryNarrativeView: View {
    let chapter: StoryChapter
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Celebration framing — always visible
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.green)
                Text("You came back stronger.")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.green)
            }

            if let narrative = chapter.narrative {
                Text(narrative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 3)
            }

            // Expanded: show identity reinforcement
            if isExpanded {
                HStack(spacing: 6) {
                    Image(systemName: "person.fill.checkmark")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                    Text("A new chapter starts whenever you're ready — and you were ready.")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .italic()
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let narrative = chapter.narrative, narrative.count > 80 {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Text(isExpanded ? "Show less" : "Read more")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }
}

// MARK: - Skills Gained Section (T120)

/// Displays "what you can do now" beyond weight — skill-based growth visualization.
///
/// Per SSOT §8.2: Focus on capabilities, not just body metrics.
/// Shows acquired skills with proficiency levels.
private struct SkillsGainedSection: View {
    let skills: [SkillGrowth]

    var body: some View {
        VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
            HStack {
                Image(systemName: "sparkle")
                    .foregroundStyle(.purple)
                Text("Skills You've Gained")
                    .font(.headline)
            }

            ForEach(skills) { skill in
                SkillGrowthRow(skill: skill)
            }
        }
    }
}

private struct SkillGrowthRow: View {
    let skill: SkillGrowth

    private static let maxLevel = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(skill.name)
                    .font(.subheadline.weight(.medium))
                Spacer()
                // Proficiency dots (1-5)
                if let level = skill.level {
                    HStack(spacing: 3) {
                        ForEach(0..<Self.maxLevel, id: \.self) { index in
                            Circle()
                                .fill(index < level ? Color.purple : Color(.systemGray4))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .accessibilityLabel("Level \(level) of \(Self.maxLevel)")
                }
            }

            if let desc = skill.description {
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
        .accessibilityElement(children: .combine)
    }
}
