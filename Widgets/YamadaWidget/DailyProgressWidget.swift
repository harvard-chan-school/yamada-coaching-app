import SwiftUI
import WidgetKit

// MARK: - Timeline Entry

struct DailyProgressEntry: TimelineEntry {
  let date: Date
  let mealsLogged: Int
  let mealsTarget: Int
  let habitsCompleted: Int
  let habitsTotal: Int
  let streakDays: Int
  let dayLabel: String
  let focusText: String
}

// MARK: - Shared Defaults

private let appGroupSuiteName = "group.com.yamadacoach.app"

private enum WidgetKey {
  static let mealsLogged = "widget_meals_logged"
  static let mealsTarget = "widget_meals_target"
  static let habitsCompleted = "widget_habits_completed"
  static let habitsTotal = "widget_habits_total"
  static let streakDays = "widget_streak_days"
  static let dayLabel = "widget_day_label"
  static let focusText = "widget_focus_text"
}

// MARK: - Timeline Provider

struct DailyProgressProvider: TimelineProvider {
  func placeholder(in context: Context) -> DailyProgressEntry {
    DailyProgressEntry(
      date: .now,
      mealsLogged: 2,
      mealsTarget: 3,
      habitsCompleted: 1,
      habitsTotal: 3,
      streakDays: 5,
      dayLabel: "Day 5",
      focusText: "Add one vegetable to your next meal."
    )
  }

  func getSnapshot(in context: Context, completion: @escaping (DailyProgressEntry) -> Void) {
    let entry = readFromSharedDefaults()
    completion(entry)
  }

  func getTimeline(
    in context: Context, completion: @escaping (Timeline<DailyProgressEntry>) -> Void
  ) {
    let entry = readFromSharedDefaults()
    let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now)!
    let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
    completion(timeline)
  }

  private func readFromSharedDefaults() -> DailyProgressEntry {
    let defaults = UserDefaults(suiteName: appGroupSuiteName)
    return DailyProgressEntry(
      date: .now,
      mealsLogged: defaults?.integer(forKey: WidgetKey.mealsLogged) ?? 0,
      mealsTarget: defaults?.integer(forKey: WidgetKey.mealsTarget) ?? 3,
      habitsCompleted: defaults?.integer(forKey: WidgetKey.habitsCompleted) ?? 0,
      habitsTotal: defaults?.integer(forKey: WidgetKey.habitsTotal) ?? 3,
      streakDays: defaults?.integer(forKey: WidgetKey.streakDays) ?? 0,
      dayLabel: defaults?.string(forKey: WidgetKey.dayLabel) ?? "Day 1",
      focusText: defaults?.string(forKey: WidgetKey.focusText) ?? "Log one meal to keep momentum."
    )
  }
}

// MARK: - Widget View

struct DailyProgressWidgetView: View {
  let entry: DailyProgressEntry

  @Environment(\.widgetFamily) var family

  var body: some View {
    switch family {
    case .systemSmall:
      smallView
    case .systemMedium:
      mediumView
    default:
      smallView
    }
  }

  private var smallView: some View {
    VStack(spacing: 8) {
      HStack {
        Image(systemName: "fork.knife.circle.fill")
          .foregroundStyle(.orange)
        Text("\(entry.mealsLogged)/\(entry.mealsTarget)")
          .font(.headline)
      }

      HStack {
        Image(systemName: "checkmark.circle.fill")
          .foregroundStyle(.green)
        Text("\(entry.habitsCompleted)/\(entry.habitsTotal)")
          .font(.headline)
      }

      if entry.streakDays > 0 {
        Text("\(entry.streakDays)-day streak")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .containerBackground(.fill.tertiary, for: .widget)
  }

  private var mediumView: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 8) {
        Text("🔥")
        Text(entry.dayLabel)
          .font(.headline)
        Spacer()
        Text("\(entry.mealsLogged)/\(entry.mealsTarget) meals")
          .font(.caption.weight(.medium))
          .foregroundStyle(.secondary)
      }

      Text("Today's Focus")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        .textCase(.uppercase)

      Text(entry.focusText)
        .font(.subheadline.weight(.medium))
        .lineLimit(2)
        .multilineTextAlignment(.leading)

      HStack(spacing: 10) {
        Label("\(entry.habitsCompleted)/\(entry.habitsTotal)", systemImage: "checkmark.circle.fill")
          .font(.caption)
          .foregroundStyle(.green)
        if entry.streakDays > 0 {
          Label("\(entry.streakDays)-day streak", systemImage: "flame.fill")
            .font(.caption)
            .foregroundStyle(.orange)
        }
      }
    }
    .containerBackground(.fill.tertiary, for: .widget)
  }
}

// MARK: - Widget Definition

struct DailyProgressWidget: Widget {
  let kind = "DailyProgressWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: DailyProgressProvider()) { entry in
      DailyProgressWidgetView(entry: entry)
    }
    .configurationDisplayName("Daily Progress")
    .description("Track your meals, habits, and streak at a glance.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
