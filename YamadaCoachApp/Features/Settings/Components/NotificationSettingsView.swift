import SwiftUI

/// Notification settings — frequency, quiet hours, reminders.
///
/// Per SSOT §9.3 and §10.5: value-first notification strategy.
struct NotificationSettingsView: View {
    @State private var mealReminders = true
    @State private var habitReminders = true
    @State private var coachMessages = true
    @State private var quietHoursEnabled = true
    @State private var quietStart = Calendar.current.date(from: DateComponents(hour: 22)) ?? Date()
    @State private var quietEnd = Calendar.current.date(from: DateComponents(hour: 7)) ?? Date()

    var body: some View {
        Form {
            Section("Reminders") {
                Toggle("Meal logging reminders", isOn: $mealReminders)
                Toggle("Habit check-ins", isOn: $habitReminders)
                Toggle("Coach messages", isOn: $coachMessages)
            }

            Section("Quiet Hours") {
                Toggle("Enable quiet hours", isOn: $quietHoursEnabled)
                if quietHoursEnabled {
                    DatePicker("Start", selection: $quietStart, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: $quietEnd, displayedComponents: .hourAndMinute)
                }
            }

            Section {
                Text("Notifications are designed to help, not nag. We use smart timing based on your patterns to send reminders when they're most useful.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Notifications")
    }
}
