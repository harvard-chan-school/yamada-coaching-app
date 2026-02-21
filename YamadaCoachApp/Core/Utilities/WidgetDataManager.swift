import Foundation
import WidgetKit

/// Manages shared data between the main app and Widget extension via UserDefaults suite.
///
/// Uses a shared App Group container for cross-process data sharing.
enum WidgetDataManager {

  private static let suiteName = "group.com.yamadacoach.app"

  private static var sharedDefaults: UserDefaults? {
    UserDefaults(suiteName: suiteName)
  }

  // MARK: - Keys

  private enum Key {
    static let mealsLogged = "widget_meals_logged"
    static let mealsTarget = "widget_meals_target"
    static let habitsCompleted = "widget_habits_completed"
    static let habitsTotal = "widget_habits_total"
    static let streakDays = "widget_streak_days"
    static let dayLabel = "widget_day_label"
    static let focusText = "widget_focus_text"
    static let lastUpdated = "widget_last_updated"
  }

  // MARK: - Write (Main App)

  /// Updates widget data from HomeState. Called after /state/home refresh.
  static func updateFromHomeState(
    mealsLogged: Int,
    mealsTarget: Int,
    habitsCompleted: Int,
    habitsTotal: Int,
    streakDays: Int,
    dayLabel: String,
    focusText: String
  ) {
    let defaults = sharedDefaults
    defaults?.set(mealsLogged, forKey: Key.mealsLogged)
    defaults?.set(mealsTarget, forKey: Key.mealsTarget)
    defaults?.set(habitsCompleted, forKey: Key.habitsCompleted)
    defaults?.set(habitsTotal, forKey: Key.habitsTotal)
    defaults?.set(streakDays, forKey: Key.streakDays)
    defaults?.set(dayLabel, forKey: Key.dayLabel)
    defaults?.set(focusText, forKey: Key.focusText)
    defaults?.set(Date().timeIntervalSince1970, forKey: Key.lastUpdated)

    WidgetCenter.shared.reloadTimelines(ofKind: "DailyProgressWidget")
  }

  // MARK: - Read (Widget)

  /// Reads the latest widget data from shared defaults.
  static func readWidgetData() -> WidgetSnapshot {
    let defaults = sharedDefaults
    return WidgetSnapshot(
      mealsLogged: defaults?.integer(forKey: Key.mealsLogged) ?? 0,
      mealsTarget: defaults?.integer(forKey: Key.mealsTarget) ?? 3,
      habitsCompleted: defaults?.integer(forKey: Key.habitsCompleted) ?? 0,
      habitsTotal: defaults?.integer(forKey: Key.habitsTotal) ?? 3,
      streakDays: defaults?.integer(forKey: Key.streakDays) ?? 0,
      dayLabel: defaults?.string(forKey: Key.dayLabel) ?? "Day 1",
      focusText: defaults?.string(forKey: Key.focusText) ?? "Log one meal to keep momentum."
    )
  }
}

/// Snapshot data for widget display.
struct WidgetSnapshot: Sendable {
  let mealsLogged: Int
  let mealsTarget: Int
  let habitsCompleted: Int
  let habitsTotal: Int
  let streakDays: Int
  let dayLabel: String
  let focusText: String
}
