import Foundation
import Observation
import UIKit
import UserNotifications

/// Manages push notification lifecycle: permission, token registration,
/// category setup, and foreground presentation.
///
/// Centralizes all UNUserNotificationCenter interactions. Injected via AppState.
@MainActor
@Observable
final class NotificationManager: NSObject {

  // MARK: - Observable State

  private(set) var authorizationStatus: NotificationAuthorizationStatus = .notDetermined
  private(set) var deviceToken: String?
  var settings: NotificationSettings {
    didSet {
      settings.save()
    }
  }

  // MARK: - Dependencies

  private var apiClient: APIClient?
  private var eventLogger: EventLogger?
  private var userId: String?

  // MARK: - Init

  override init() {
    self.settings = NotificationSettings.load()
    super.init()
  }

  /// Configures the manager with API client for token registration.
  func configure(apiClient: APIClient, userId: String, eventLogger: EventLogger? = nil) {
    self.apiClient = apiClient
    self.userId = userId
    self.eventLogger = eventLogger
  }

  // MARK: - Authorization

  /// Requests notification authorization from the user.
  /// Returns true if authorization was granted.
  @discardableResult
  func requestAuthorization() async -> Bool {
    if let userId, let eventLogger {
      eventLogger.logPushPermissionRequested(userId: userId)
    }

    let center = UNUserNotificationCenter.current()
    do {
      let granted = try await center.requestAuthorization(
        options: [.alert, .sound, .badge, .providesAppNotificationSettings]
      )
      await refreshAuthorizationStatus()
      if granted {
        registerForRemoteNotifications()
        registerNotificationCategories()
      }
      if let userId, let eventLogger {
        eventLogger.logPushPermissionStatus(status: authorizationStatus, userId: userId)
      }
      return authorizationStatus.isEnabled
    } catch {
      await refreshAuthorizationStatus()
      if let userId, let eventLogger {
        eventLogger.logPushPermissionStatus(status: authorizationStatus, userId: userId)
      }
      return false
    }
  }

  /// Checks and updates the current authorization status from the system.
  func refreshAuthorizationStatus() async {
    let center = UNUserNotificationCenter.current()
    let settings = await center.notificationSettings()
    authorizationStatus = Self.mapAuthorizationStatus(settings.authorizationStatus)
  }

  nonisolated static func mapAuthorizationStatus(
    _ authorizationStatus: UNAuthorizationStatus
  ) -> NotificationAuthorizationStatus {
    switch authorizationStatus {
    case .notDetermined:
      return .notDetermined
    case .authorized:
      return .authorized
    case .denied:
      return .denied
    case .provisional:
      return .provisional
    case .ephemeral:
      return .authorized
    @unknown default:
      return .notDetermined
    }
  }

  // MARK: - Device Token

  /// Called by AppDelegate when APNs token is received.
  func handleDeviceToken(_ tokenData: Data) {
    let tokenString = tokenData.map { String(format: "%02.2hhx", $0) }.joined()
    let previousToken = deviceToken
    deviceToken = tokenString

    if tokenString != previousToken {
      Task { await registerTokenWithServer() }
    }
  }

  /// Called by AppDelegate when token registration fails.
  func handleTokenRegistrationFailure(_ error: Error) {
    deviceToken = nil
  }

  // MARK: - Token Registration with Backend

  private func registerTokenWithServer() async {
    guard let apiClient, let userId, let token = deviceToken else { return }

    #if DEBUG
      let environment = "sandbox"
    #else
      let environment = "production"
    #endif

    do {
      let _: PushTokenRegistrationResponse = try await apiClient.registerPushToken(
        userId: userId,
        deviceToken: token,
        environment: environment
      )
    } catch {
      // トークン登録失敗はサイレントに処理（次回起動時にリトライ）
    }
  }

  // MARK: - Remote Notification Registration

  private func registerForRemoteNotifications() {
    UIApplication.shared.registerForRemoteNotifications()
  }

  // MARK: - Notification Categories & Actions

  private func registerNotificationCategories() {
    let logMealAction = UNNotificationAction(
      identifier: NotificationAction.logMeal.rawValue,
      title: "Log Meal",
      options: .foreground
    )

    let completeHabitAction = UNNotificationAction(
      identifier: NotificationAction.completeHabit.rawValue,
      title: "Done!",
      options: []
    )

    let dismissAction = UNNotificationAction(
      identifier: NotificationAction.dismiss.rawValue,
      title: "Later",
      options: .destructive
    )

    let mealCategory = UNNotificationCategory(
      identifier: NotificationCategory.mealReminder.rawValue,
      actions: [logMealAction, dismissAction],
      intentIdentifiers: []
    )

    let habitCategory = UNNotificationCategory(
      identifier: NotificationCategory.habitCheckIn.rawValue,
      actions: [completeHabitAction, dismissAction],
      intentIdentifiers: []
    )

    let coachCategory = UNNotificationCategory(
      identifier: NotificationCategory.coachMessage.rawValue,
      actions: [],
      intentIdentifiers: []
    )

    let celebrationCategory = UNNotificationCategory(
      identifier: NotificationCategory.celebration.rawValue,
      actions: [],
      intentIdentifiers: []
    )

    let weeklyCategory = UNNotificationCategory(
      identifier: NotificationCategory.weeklyReport.rawValue,
      actions: [],
      intentIdentifiers: []
    )

    let center = UNUserNotificationCenter.current()
    center.setNotificationCategories([
      mealCategory,
      habitCategory,
      coachCategory,
      celebrationCategory,
      weeklyCategory
    ])
  }

  // MARK: - Quiet Hours Check

  /// Returns true if the current time falls within quiet hours.
  func isInQuietHours() -> Bool {
    guard settings.quietHoursEnabled else { return false }

    let calendar = Calendar.current
    let now = Date()
    let hour = calendar.component(.hour, from: now)
    let minute = calendar.component(.minute, from: now)
    let currentMinutes = hour * 60 + minute

    let startMinutes = settings.quietStartHour * 60 + settings.quietStartMinute
    let endMinutes = settings.quietEndHour * 60 + settings.quietEndMinute

    if startMinutes <= endMinutes {
      // Same-day range (e.g., 08:00 - 18:00)
      return currentMinutes >= startMinutes && currentMinutes < endMinutes
    } else {
      // Overnight range (e.g., 22:00 - 07:00)
      return currentMinutes >= startMinutes || currentMinutes < endMinutes
    }
  }

  /// Returns true if the given category is enabled in user settings.
  func isCategoryEnabled(_ category: NotificationCategory) -> Bool {
    switch category {
    case .mealReminder:
      return settings.mealReminders
    case .habitCheckIn:
      return settings.habitReminders
    case .coachMessage:
      return settings.coachMessages
    case .celebration, .weeklyReport:
      return true
    }
  }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationManager: UNUserNotificationCenterDelegate {

  nonisolated static func resolveScreen(from userInfo: [AnyHashable: Any]) -> String? {
    if let screen = userInfo["screen"] as? String, !screen.isEmpty {
      return screen
    }

    if let data = userInfo["data"] as? [String: Any] {
      if let nestedScreen = data["screen"] as? String, !nestedScreen.isEmpty {
        return nestedScreen
      }
    }

    if let data = userInfo["data"] as? [AnyHashable: Any] {
      if let nestedScreen = data["screen"] as? String, !nestedScreen.isEmpty {
        return nestedScreen
      }
    }

    return nil
  }

  /// Foreground notification presentation — show banner + sound.
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    let categoryId = notification.request.content.categoryIdentifier

    // カテゴリに応じた設定チェック
    if let category = NotificationCategory(rawValue: categoryId) {
      let enabled = await isCategoryEnabled(category)
      let quiet = await isInQuietHours()

      if !enabled || quiet {
        return []
      }
    }

    return [.banner, .sound, .badge]
  }

  /// Notification tap/action response handling.
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse
  ) async {
    let actionId = response.actionIdentifier
    let category = response.notification.request.content.categoryIdentifier
    let screen = Self.resolveScreen(from: response.notification.request.content.userInfo)
    await processNotificationInteraction(
      actionIdentifier: actionId,
      category: category,
      screen: screen
    )
  }

  // MARK: - Action Handlers

  func processNotificationInteraction(
    actionIdentifier: String,
    category: String,
    screen: String?
  ) async {
    if let userId, let eventLogger {
      let resolvedAction =
        actionIdentifier == UNNotificationDefaultActionIdentifier ? nil : actionIdentifier
      eventLogger.logPushNotificationTapped(
        category: category, actionId: resolvedAction, userId: userId
      )
    }

    switch actionIdentifier {
    case UNNotificationDefaultActionIdentifier:
      handleNotificationTap(screen: screen)
    case NotificationAction.logMeal.rawValue:
      handleDeepLink(to: "log")
    case NotificationAction.completeHabit.rawValue:
      handleDeepLink(to: "home")
    case NotificationAction.dismiss.rawValue:
      break
    default:
      break
    }
  }

  private func handleNotificationTap(screen: String?) {
    guard let screen else { return }
    NotificationCenter.default.post(
      name: .notificationDeepLink,
      object: nil,
      userInfo: ["screen": screen]
    )
  }

  private func handleDeepLink(to screen: String) {
    NotificationCenter.default.post(
      name: .notificationDeepLink,
      object: nil,
      userInfo: ["screen": screen]
    )
  }
}

// MARK: - Notification Name

extension Notification.Name {
  static let notificationDeepLink = Notification.Name("com.yamadacoach.notificationDeepLink")
}
