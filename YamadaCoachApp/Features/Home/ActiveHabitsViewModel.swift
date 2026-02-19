import Foundation
import Observation

/// ViewModel for the Active Habits list on the Home screen.
///
/// Handles habit completion toggle with optimistic UI update,
/// API call to POST /todos/{id}/action, and celebration triggers
/// per SSOT §7.2 (completion → immediate feedback).
@MainActor
@Observable
final class ActiveHabitsViewModel {

    // MARK: - State

    private(set) var habits: [ActiveHabit] = []
    private(set) var completingHabitIds: Set<String> = []
    private(set) var celebrationMessage: String?
    private(set) var error: String?

    // MARK: - Load

    /// Loads habits from the HomeState.
    func loadHabits(from homeState: HomeState?) {
        habits = homeState?.activeHabits ?? []
    }

    // MARK: - Habit Completion

    /// Toggles a habit's completion status.
    ///
    /// Optimistic update: the UI flips immediately, then the API call follows.
    /// On failure, the state reverts.
    func toggleHabitCompletion(habitId: String, appState: AppState) async {
        guard let index = habits.firstIndex(where: { $0.habitId == habitId }) else { return }
        guard !completingHabitIds.contains(habitId) else { return }

        let original = habits[index]
        let wasCompleted = original.completedToday ?? false
        let newCompleted = !wasCompleted

        // Optimistic update
        completingHabitIds.insert(habitId)
        habits[index] = original.withCompletedToday(newCompleted)

        // イベントログ
        appState.eventLogger.logHabitCheck(
            habitId: habitId,
            completed: newCompleted,
            userId: appState.apiConfiguration.userId
        )

        // Trigger Celebration Tier 1: Subtle Nod (§4.4)
        if newCompleted {
            let completedCount = habits.filter { $0.completedToday == true }.count
            let totalCount = habits.count
            if completedCount == totalCount {
                celebrationMessage = "All habits done today! \(completedCount)/\(totalCount)"
            } else {
                celebrationMessage = "\(original.title ?? "Habit") — done!"
            }
            HapticManager.subtleNod()
            appState.eventLogger.logCelebrationView(tier: "subtleNod", userId: appState.apiConfiguration.userId)
        }

        #if DEBUG
        if appState.isMockDataActive {
            // mock mode: skip API, keep optimistic state
            completingHabitIds.remove(habitId)
            return
        }
        #endif

        let action = newCompleted ? "complete" : "uncomplete"
        let dateLocal = ISO8601DateFormatter().string(from: Date())

        do {
            _ = try await appState.apiClient.performTodoAction(
                todoId: habitId,
                action: action,
                dateLocal: dateLocal
            )
        } catch {
            // Revert on failure
            habits[index] = original
            self.error = "Failed to update habit. Please try again."
            if newCompleted {
                celebrationMessage = nil
            }
        }
        completingHabitIds.remove(habitId)
    }

    /// Whether a specific habit is currently being submitted.
    func isCompleting(_ habitId: String) -> Bool {
        completingHabitIds.contains(habitId)
    }

    // MARK: - Helpers

    func clearCelebration() {
        celebrationMessage = nil
    }

    func clearError() {
        error = nil
    }

    /// Percentage of habits completed today (0.0–1.0).
    var completionRate: Double {
        guard !habits.isEmpty else { return 0 }
        let completed = habits.filter { $0.completedToday == true }.count
        return Double(completed) / Double(habits.count)
    }

    /// Number of habits completed today.
    var completedCount: Int {
        habits.filter { $0.completedToday == true }.count
    }

    /// Number of habits skipped today.
    var skippedCount: Int {
        habits.filter { $0.status == "skipped" }.count
    }

    // MARK: - Compassionate Streak (§7.4)

    /// Weekly skip budget per §7.4: 2 skip days per week.
    static let weeklySkipBudget = 2

    /// Number of skip days remaining this week.
    var skipsRemaining: Int {
        max(0, Self.weeklySkipBudget - skippedCount)
    }

    /// Skips a habit for today — marks it as a planned rest day.
    ///
    /// Per §7.4: "Rest is part of the process, not a failure."
    func skipHabit(habitId: String, appState: AppState) async {
        guard let index = habits.firstIndex(where: { $0.habitId == habitId }) else { return }
        guard !completingHabitIds.contains(habitId) else { return }

        let original = habits[index]
        guard original.completedToday != true else { return }
        guard original.status != "skipped" else { return }

        // Optimistic update
        completingHabitIds.insert(habitId)
        habits[index] = original.withStatus("skipped")

        // Compassionate message (§7.4)
        celebrationMessage = "Rest is part of the process, not a failure."

        appState.eventLogger.logHabitSkipDayUsed(
            habitId: habitId,
            skipDaysRemaining: max(0, skipsRemaining - 1),
            userId: appState.apiConfiguration.userId
        )

        #if DEBUG
        if appState.isMockDataActive {
            completingHabitIds.remove(habitId)
            return
        }
        #endif

        let dateLocal = ISO8601DateFormatter().string(from: Date())

        do {
            _ = try await appState.apiClient.performTodoAction(
                todoId: habitId,
                action: "skip",
                dateLocal: dateLocal
            )
        } catch {
            habits[index] = original
            self.error = "Failed to skip habit. Please try again."
        }
        completingHabitIds.remove(habitId)
    }

    /// Compassionate consistency text per §7.4.
    ///
    /// Shows "X out of the last Y days" + percentage instead of a simple streak count.
    func consistencyText(streakDays: Int?, totalDays: Int = 7) -> String {
        let active = streakDays ?? 0
        let days = max(totalDays, 1)
        let pct = Int((Double(active) / Double(days)) * 100)
        return "\(active) out of the last \(days) days — that's \(pct)%!"
    }
}

// MARK: - ActiveHabit Extension

extension ActiveHabit {
    /// Returns a copy with a new completedToday value.
    func withCompletedToday(_ completed: Bool) -> ActiveHabit {
        ActiveHabit(
            habitId: habitId,
            title: title,
            description: description,
            status: status,
            completedToday: completed,
            progress: progress
        )
    }

    /// Returns a copy with a new status value.
    func withStatus(_ newStatus: String) -> ActiveHabit {
        ActiveHabit(
            habitId: habitId,
            title: title,
            description: description,
            status: newStatus,
            completedToday: completedToday,
            progress: progress
        )
    }
}
