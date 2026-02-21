import XCTest
import UserNotifications

@testable import YamadaCoachApp

final class PushNotificationTests: XCTestCase {

  // MARK: - NotificationSettings

  func testNotificationSettingsDefaultValues() {
    let settings = NotificationSettings()
    XCTAssertTrue(settings.mealReminders)
    XCTAssertTrue(settings.habitReminders)
    XCTAssertTrue(settings.coachMessages)
    XCTAssertTrue(settings.quietHoursEnabled)
    XCTAssertEqual(settings.quietStartHour, 22)
    XCTAssertEqual(settings.quietStartMinute, 0)
    XCTAssertEqual(settings.quietEndHour, 7)
    XCTAssertEqual(settings.quietEndMinute, 0)
  }

  func testNotificationSettingsCodable() throws {
    var settings = NotificationSettings()
    settings.mealReminders = false
    settings.quietStartHour = 21
    settings.quietStartMinute = 30
    settings.quietEndHour = 6
    settings.quietEndMinute = 45

    let encoder = JSONEncoder()
    let data = try encoder.encode(settings)

    let decoder = JSONDecoder()
    let decoded = try decoder.decode(NotificationSettings.self, from: data)

    XCTAssertEqual(decoded, settings)
    XCTAssertFalse(decoded.mealReminders)
    XCTAssertEqual(decoded.quietStartHour, 21)
    XCTAssertEqual(decoded.quietStartMinute, 30)
    XCTAssertEqual(decoded.quietEndHour, 6)
    XCTAssertEqual(decoded.quietEndMinute, 45)
  }

  func testNotificationSettingsPersistence() {
    // Clear any existing saved settings
    UserDefaults.standard.removeObject(forKey: "com.yamadacoach.notificationSettings")

    var settings = NotificationSettings()
    settings.coachMessages = false
    settings.quietHoursEnabled = false
    settings.save()

    let loaded = NotificationSettings.load()
    XCTAssertFalse(loaded.coachMessages)
    XCTAssertFalse(loaded.quietHoursEnabled)
    XCTAssertTrue(loaded.mealReminders)

    // Cleanup
    UserDefaults.standard.removeObject(forKey: "com.yamadacoach.notificationSettings")
  }

  func testNotificationSettingsLoadDefaultsWhenNoSavedData() {
    UserDefaults.standard.removeObject(forKey: "com.yamadacoach.notificationSettings")

    let loaded = NotificationSettings.load()
    XCTAssertEqual(loaded, NotificationSettings())
  }

  // MARK: - NotificationCategory

  func testNotificationCategoryRawValues() {
    XCTAssertEqual(NotificationCategory.mealReminder.rawValue, "MEAL_REMINDER")
    XCTAssertEqual(NotificationCategory.habitCheckIn.rawValue, "HABIT_CHECK_IN")
    XCTAssertEqual(NotificationCategory.coachMessage.rawValue, "COACH_MESSAGE")
    XCTAssertEqual(NotificationCategory.celebration.rawValue, "CELEBRATION")
    XCTAssertEqual(NotificationCategory.weeklyReport.rawValue, "WEEKLY_REPORT")
  }

  func testNotificationCategoryAllCases() {
    XCTAssertEqual(NotificationCategory.allCases.count, 5)
  }

  // MARK: - NotificationAction

  func testNotificationActionRawValues() {
    XCTAssertEqual(NotificationAction.logMeal.rawValue, "LOG_MEAL_ACTION")
    XCTAssertEqual(NotificationAction.completeHabit.rawValue, "COMPLETE_HABIT_ACTION")
    XCTAssertEqual(NotificationAction.reply.rawValue, "REPLY_ACTION")
    XCTAssertEqual(NotificationAction.dismiss.rawValue, "DISMISS_ACTION")
  }

  // MARK: - NotificationAuthorizationStatus

  func testAuthorizationStatusDisplayText() {
    XCTAssertEqual(NotificationAuthorizationStatus.notDetermined.displayText, "Not Set")
    XCTAssertEqual(NotificationAuthorizationStatus.authorized.displayText, "Enabled")
    XCTAssertEqual(NotificationAuthorizationStatus.denied.displayText, "Disabled")
    XCTAssertEqual(NotificationAuthorizationStatus.provisional.displayText, "Provisional")
  }

  func testAuthorizationStatusIsEnabled() {
    XCTAssertFalse(NotificationAuthorizationStatus.notDetermined.isEnabled)
    XCTAssertTrue(NotificationAuthorizationStatus.authorized.isEnabled)
    XCTAssertFalse(NotificationAuthorizationStatus.denied.isEnabled)
    XCTAssertTrue(NotificationAuthorizationStatus.provisional.isEnabled)
  }

  func testAuthorizationStatusMappingMatrix() {
    XCTAssertEqual(NotificationManager.mapAuthorizationStatus(.authorized), .authorized)
    XCTAssertEqual(NotificationManager.mapAuthorizationStatus(.provisional), .provisional)
    XCTAssertEqual(NotificationManager.mapAuthorizationStatus(.denied), .denied)
    XCTAssertEqual(NotificationManager.mapAuthorizationStatus(.notDetermined), .notDetermined)
    XCTAssertEqual(NotificationManager.mapAuthorizationStatus(.ephemeral), .authorized)
  }

  func testPushPermissionEventPayloadMatrix() {
    let authorized = EventLogger.pushPermissionEventPayload(for: .authorized)
    XCTAssertEqual(authorized?.eventType, "NOTIFICATION_PERMISSION_GRANTED")
    XCTAssertEqual(authorized?.normalizedEvent["permission_status"]?.stringValue, "authorized")
    if case .bool(let value)? = authorized?.normalizedEvent["granted"] {
      XCTAssertTrue(value)
    } else {
      XCTFail("Authorized payload should include granted=true")
    }

    let provisional = EventLogger.pushPermissionEventPayload(for: .provisional)
    XCTAssertEqual(provisional?.eventType, "NOTIFICATION_PERMISSION_GRANTED")
    XCTAssertEqual(provisional?.normalizedEvent["permission_status"]?.stringValue, "provisional")
    if case .bool(let value)? = provisional?.normalizedEvent["granted"] {
      XCTAssertTrue(value)
    } else {
      XCTFail("Provisional payload should include granted=true")
    }

    let denied = EventLogger.pushPermissionEventPayload(for: .denied)
    XCTAssertEqual(denied?.eventType, "NOTIFICATION_PERMISSION_DENIED")
    XCTAssertEqual(denied?.normalizedEvent["permission_status"]?.stringValue, "denied")
    if case .bool(let value)? = denied?.normalizedEvent["granted"] {
      XCTAssertFalse(value)
    } else {
      XCTFail("Denied payload should include granted=false")
    }

    XCTAssertNil(EventLogger.pushPermissionEventPayload(for: .notDetermined))
  }

  // MARK: - PushTokenRegistrationRequest

  func testPushTokenRegistrationRequestEncoding() throws {
    let request = PushTokenRegistrationRequest(
      userId: "test_user",
      deviceToken: "abc123def456",
      environment: "sandbox"
    )

    let encoder = JSONEncoder()
    let data = try encoder.encode(request)
    let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any]

    XCTAssertEqual(dict?["user_id"] as? String, "test_user")
    XCTAssertEqual(dict?["device_token"] as? String, "abc123def456")
    XCTAssertEqual(dict?["platform"] as? String, "ios")
    XCTAssertEqual(dict?["environment"] as? String, "sandbox")
  }

  // MARK: - NotificationManager (unit-testable parts)

  @MainActor
  func testNotificationManagerInitialState() {
    let manager = NotificationManager()
    XCTAssertEqual(manager.authorizationStatus, .notDetermined)
    XCTAssertNil(manager.deviceToken)
  }

  @MainActor
  func testNotificationManagerDeviceTokenHandling() {
    let manager = NotificationManager()
    let tokenData = Data([0xAB, 0xCD, 0xEF, 0x01, 0x23])
    manager.handleDeviceToken(tokenData)
    XCTAssertEqual(manager.deviceToken, "abcdef0123")
  }

  @MainActor
  func testNotificationManagerTokenRegistrationFailure() {
    let manager = NotificationManager()
    let tokenData = Data([0xAB, 0xCD])
    manager.handleDeviceToken(tokenData)
    XCTAssertNotNil(manager.deviceToken)

    manager.handleTokenRegistrationFailure(APIError.networkError(URLError(.notConnectedToInternet)))
    XCTAssertNil(manager.deviceToken)
  }

  @MainActor
  func testNotificationManagerQuietHoursOvernight() {
    let manager = NotificationManager()
    manager.settings.quietHoursEnabled = true
    manager.settings.quietStartHour = 22
    manager.settings.quietStartMinute = 0
    manager.settings.quietEndHour = 7
    manager.settings.quietEndMinute = 0

    // quiet hours check depends on current time — just verify no crash
    _ = manager.isInQuietHours()
  }

  @MainActor
  func testNotificationManagerQuietHoursDisabled() {
    let manager = NotificationManager()
    manager.settings.quietHoursEnabled = false
    XCTAssertFalse(manager.isInQuietHours())
  }

  @MainActor
  func testNotificationManagerCategoryEnabled() {
    let manager = NotificationManager()
    manager.settings.mealReminders = true
    manager.settings.habitReminders = false
    manager.settings.coachMessages = true

    XCTAssertTrue(manager.isCategoryEnabled(.mealReminder))
    XCTAssertFalse(manager.isCategoryEnabled(.habitCheckIn))
    XCTAssertTrue(manager.isCategoryEnabled(.coachMessage))
    XCTAssertTrue(manager.isCategoryEnabled(.celebration))
    XCTAssertTrue(manager.isCategoryEnabled(.weeklyReport))
  }

  @MainActor
  func testNotificationManagerSettingsAutoSave() {
    // Clean up
    UserDefaults.standard.removeObject(forKey: "com.yamadacoach.notificationSettings")

    let manager = NotificationManager()
    manager.settings.mealReminders = false

    // Verify the settings were saved
    let loaded = NotificationSettings.load()
    XCTAssertFalse(loaded.mealReminders)

    // Cleanup
    UserDefaults.standard.removeObject(forKey: "com.yamadacoach.notificationSettings")
  }

  func testResolveScreenFromUserInfoRootKey() {
    let userInfo: [AnyHashable: Any] = ["screen": "journey"]
    XCTAssertEqual(NotificationManager.resolveScreen(from: userInfo), "journey")
  }

  func testResolveScreenFromUserInfoNestedData() {
    let userInfo: [AnyHashable: Any] = [
      "data": [
        "screen": "log"
      ]
    ]
    XCTAssertEqual(NotificationManager.resolveScreen(from: userInfo), "log")
  }

  @MainActor
  func testProcessNotificationInteractionDefaultTapPostsDeepLink() async {
    let manager = NotificationManager()

    let expectedScreen = "settings"
    let deepLinkExpectation = expectation(description: "notification deep link posted")
    var receivedScreen: String?
    let observer = NotificationCenter.default.addObserver(
      forName: .notificationDeepLink,
      object: nil,
      queue: .main
    ) { notification in
      receivedScreen = notification.userInfo?["screen"] as? String
      deepLinkExpectation.fulfill()
    }
    defer { NotificationCenter.default.removeObserver(observer) }

    await manager.processNotificationInteraction(
      actionIdentifier: UNNotificationDefaultActionIdentifier,
      category: NotificationCategory.coachMessage.rawValue,
      screen: expectedScreen
    )

    await fulfillment(of: [deepLinkExpectation], timeout: 1.0)
    XCTAssertEqual(receivedScreen, expectedScreen)
  }

  @MainActor
  func testProcessNotificationInteractionActionRoutesToLog() async {
    let manager = NotificationManager()

    let deepLinkExpectation = expectation(description: "log route posted")
    var receivedScreen: String?
    let observer = NotificationCenter.default.addObserver(
      forName: .notificationDeepLink,
      object: nil,
      queue: .main
    ) { notification in
      receivedScreen = notification.userInfo?["screen"] as? String
      deepLinkExpectation.fulfill()
    }
    defer { NotificationCenter.default.removeObserver(observer) }

    await manager.processNotificationInteraction(
      actionIdentifier: NotificationAction.logMeal.rawValue,
      category: NotificationCategory.mealReminder.rawValue,
      screen: nil
    )

    await fulfillment(of: [deepLinkExpectation], timeout: 1.0)
    XCTAssertEqual(receivedScreen, "log")
  }
}
