import ActivityKit
import Foundation

/// Live Activity attributes for meal tracking progress.
///
/// Shows real-time meal analysis progress on the lock screen.
struct MealTrackingAttributes: ActivityAttributes {
    /// Static data that doesn't change during the activity.
    struct ContentState: Codable, Hashable {
        var mealsLogged: Int
        var mealsTarget: Int
        var lastMealName: String?
        var streakDays: Int
    }

    let userId: String
    let startDate: Date
}

/// Live Activity attributes for habit tracking.
struct HabitTrackingAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var habitsCompleted: Int
        var habitsTotal: Int
        var nextHabitName: String?
    }

    let userId: String
    let date: String
}
