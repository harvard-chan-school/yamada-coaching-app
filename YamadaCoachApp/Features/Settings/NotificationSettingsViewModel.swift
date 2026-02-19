import Foundation
import Observation

/// ViewModel for the notification settings screen.
///
/// Manages toggle state, quiet hours, and system notification permission status.
/// All changes are immediately persisted via NotificationManager.settings.
@MainActor
@Observable
final class NotificationSettingsViewModel {

    // MARK: - Observable State

    var mealReminders: Bool {
        didSet { syncToManager() }
    }
    var habitReminders: Bool {
        didSet { syncToManager() }
    }
    var coachMessages: Bool {
        didSet { syncToManager() }
    }
    var dailyFrequency: NotificationFrequency = .twice {
        didSet { syncToManager() }
    }

    // Meal reminder times (§9.2/§10.2)
    var breakfastReminderTime: Date = dateFromHourMinute(hour: 8, minute: 0)
    var lunchReminderTime: Date = dateFromHourMinute(hour: 12, minute: 30)
    var dinnerReminderTime: Date = dateFromHourMinute(hour: 19, minute: 0)

    var quietHoursEnabled: Bool {
        didSet { syncToManager() }
    }
    var quietStart: Date {
        didSet { syncQuietHoursToManager() }
    }
    var quietEnd: Date {
        didSet { syncQuietHoursToManager() }
    }

    private(set) var authorizationStatus: NotificationAuthorizationStatus = .notDetermined

    // MARK: - Dependencies

    private var notificationManager: NotificationManager?

    // MARK: - Init

    init() {
        let defaults = NotificationSettings()
        self.mealReminders = defaults.mealReminders
        self.habitReminders = defaults.habitReminders
        self.coachMessages = defaults.coachMessages
        self.quietHoursEnabled = defaults.quietHoursEnabled
        self.quietStart = Self.dateFromHourMinute(hour: defaults.quietStartHour, minute: defaults.quietStartMinute)
        self.quietEnd = Self.dateFromHourMinute(hour: defaults.quietEndHour, minute: defaults.quietEndMinute)
    }

    /// Loads current state from NotificationManager and syncs authorization status.
    func loadSettings(appState: AppState) async {
        notificationManager = appState.notificationManager
        let settings = appState.notificationManager.settings

        mealReminders = settings.mealReminders
        habitReminders = settings.habitReminders
        coachMessages = settings.coachMessages
        quietHoursEnabled = settings.quietHoursEnabled
        quietStart = Self.dateFromHourMinute(hour: settings.quietStartHour, minute: settings.quietStartMinute)
        quietEnd = Self.dateFromHourMinute(hour: settings.quietEndHour, minute: settings.quietEndMinute)

        await appState.notificationManager.refreshAuthorizationStatus()
        authorizationStatus = appState.notificationManager.authorizationStatus
    }

    /// Requests notification authorization and updates status.
    func requestPermission() async {
        guard let manager = notificationManager else { return }
        await manager.requestAuthorization()
        authorizationStatus = manager.authorizationStatus
    }

    // MARK: - Private

    private func syncToManager() {
        guard let manager = notificationManager else { return }
        manager.settings.mealReminders = mealReminders
        manager.settings.habitReminders = habitReminders
        manager.settings.coachMessages = coachMessages
        manager.settings.quietHoursEnabled = quietHoursEnabled
    }

    private func syncQuietHoursToManager() {
        guard let manager = notificationManager else { return }
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.hour, .minute], from: quietStart)
        let endComponents = calendar.dateComponents([.hour, .minute], from: quietEnd)

        manager.settings.quietStartHour = startComponents.hour ?? 22
        manager.settings.quietStartMinute = startComponents.minute ?? 0
        manager.settings.quietEndHour = endComponents.hour ?? 7
        manager.settings.quietEndMinute = endComponents.minute ?? 0
    }

    private static func dateFromHourMinute(hour: Int, minute: Int) -> Date {
        Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? Date()
    }
}
