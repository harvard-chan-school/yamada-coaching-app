import SwiftUI

/// Notification settings — frequency, quiet hours, system permission status.
///
/// Per SSOT §9.3 and §10.5: value-first notification strategy.
struct NotificationSettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = NotificationSettingsViewModel()

    var body: some View {
        Form {
            systemPermissionSection

            if viewModel.authorizationStatus.isEnabled {
                remindersSection
                quietHoursSection
            }

            infoSection
        }
        .navigationTitle("Notifications")
        .task {
            await viewModel.loadSettings(appState: appState)
        }
    }

    // MARK: - System Permission

    @ViewBuilder
    private var systemPermissionSection: some View {
        Section {
            HStack {
                Label("System Notifications", systemImage: "bell.fill")
                Spacer()
                Text(viewModel.authorizationStatus.displayText)
                    .foregroundStyle(viewModel.authorizationStatus.isEnabled ? .green : .secondary)
                    .font(.subheadline)
            }
            .frame(minHeight: YamadaTheme.minTouchTarget)

            switch viewModel.authorizationStatus {
            case .notDetermined:
                Button {
                    Task { await viewModel.requestPermission() }
                } label: {
                    Label("Enable Notifications", systemImage: "bell.badge")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
            case .denied:
                Button {
                    openSystemSettings()
                } label: {
                    Label("Open Settings to Enable", systemImage: "gear")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
            case .authorized, .provisional:
                EmptyView()
            }
        } header: {
            Text("Permission")
        }
    }

    // MARK: - Reminders

    private var remindersSection: some View {
        Section("Reminders") {
            Toggle("Meal logging reminders", isOn: $viewModel.mealReminders)
                .frame(minHeight: YamadaTheme.minTouchTarget)

            // Meal reminder times (§9.2/§10.2)
            if viewModel.mealReminders {
                DatePicker("Breakfast", selection: $viewModel.breakfastReminderTime, displayedComponents: .hourAndMinute)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                DatePicker("Lunch", selection: $viewModel.lunchReminderTime, displayedComponents: .hourAndMinute)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                DatePicker("Dinner", selection: $viewModel.dinnerReminderTime, displayedComponents: .hourAndMinute)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
            }

            Toggle("Habit check-ins", isOn: $viewModel.habitReminders)
                .frame(minHeight: YamadaTheme.minTouchTarget)
            Toggle("Coach check-ins", isOn: $viewModel.coachMessages)
                .frame(minHeight: YamadaTheme.minTouchTarget)

            // Frequency picker (§9.4)
            Picker("Daily check-ins", selection: $viewModel.dailyFrequency) {
                ForEach(NotificationFrequency.allCases) { freq in
                    Text(freq.title).tag(freq)
                }
            }
            .frame(minHeight: YamadaTheme.minTouchTarget)
        }
    }

    // MARK: - Quiet Hours

    private var quietHoursSection: some View {
        Section("Quiet Hours") {
            Toggle("Enable quiet hours", isOn: $viewModel.quietHoursEnabled)
                .frame(minHeight: YamadaTheme.minTouchTarget)
            if viewModel.quietHoursEnabled {
                DatePicker("Start", selection: $viewModel.quietStart, displayedComponents: .hourAndMinute)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                DatePicker("End", selection: $viewModel.quietEnd, displayedComponents: .hourAndMinute)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
            }
        }
    }

    // MARK: - Info

    private var infoSection: some View {
        Section {
            Text("Notifications are designed to help, not nag. We use smart timing based on your patterns to send reminders when they're most useful.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Helpers

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
