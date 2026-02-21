import SwiftUI
import UIKit
import UserNotifications

@main
struct YamadaCoachApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
  @Environment(\.scenePhase) private var scenePhase
  @State private var appState = AppState()
  private let isRunningUnderXCTest = RuntimeEnvironment.isRunningUnderXCTest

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
          guard !isRunningUnderXCTest else {
            return
          }
          appState.handleAppLaunch()
          Task {
            #if DEBUG
              if LaunchArguments.shouldPrimeNotificationPermission {
                _ = await appState.notificationManager.requestAuthorization()
              }
            #endif
            await appState.notificationManager.refreshAuthorizationStatus()
            await appState.refreshVoiceDataSettings()
          }
        }
        .onChange(of: scenePhase) { _, newPhase in
          guard !isRunningUnderXCTest else {
            return
          }
          switch newPhase {
          case .active:
            appState.handleLifecyclePhaseChange(.active)
          case .inactive:
            appState.handleLifecyclePhaseChange(.inactive)
          case .background:
            appState.handleLifecyclePhaseChange(.background)
          @unknown default:
            break
          }
        }
        .onReceive(
          NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)
        ) { _ in
          guard !isRunningUnderXCTest else {
            return
          }
          appState.handleAppWillTerminate()
        }
        .onReceive(NotificationCenter.default.publisher(for: .notificationDeepLink)) {
          notification in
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
