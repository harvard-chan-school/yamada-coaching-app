import SwiftUI
import UserNotifications

@main
struct YamadaCoachApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .onOpenURL { url in
                    appState.handleDeepLink(url)
                }
                .onAppear {
                    appDelegate.appState = appState
                    UNUserNotificationCenter.current().delegate = appState.notificationManager
                    Task {
                        await appState.notificationManager.refreshAuthorizationStatus()
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: .notificationDeepLink)) { notification in
                    if let screen = notification.userInfo?["screen"] as? String {
                        appState.navigateToScreen(screen)
                    }
                }
        }
    }
}

// MARK: - AppDelegate

final class AppDelegate: NSObject, UIApplicationDelegate {
    var appState: AppState?

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Task { @MainActor in
            appState?.notificationManager.handleDeviceToken(deviceToken)
        }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        Task { @MainActor in
            appState?.notificationManager.handleTokenRegistrationFailure(error)
        }
    }
}
