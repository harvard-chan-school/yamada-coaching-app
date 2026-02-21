import Foundation
import UserNotifications
import XCTest

@testable import YamadaCoachApp

private struct APNsDeviceE2EConfig {
  let backendURL: URL
  let mealAPIURL: URL
  let authSecret: String
  let userId: String
  let pushToken: String
  let liveActivityPushToken: String
  let routeScreen: String

  static func load(from environment: [String: String]) -> APNsDeviceE2EConfig? {
    let fileValues: [String: String]
    if let configPath = environment["YAMADA_DEVICE_E2E_CONFIG_PATH"], !configPath.isEmpty {
      fileValues = loadConfigFile(path: configPath)
    } else {
      fileValues = [:]
    }
    let defaultsValues = loadDefaults()

    func value(_ key: String) -> String? {
      if let envValue = environment[key], !envValue.isEmpty {
        return envValue
      }
      if let fileValue = fileValues[key], !fileValue.isEmpty {
        return fileValue
      }
      if let defaultsValue = defaultsValues[key], !defaultsValue.isEmpty {
        return defaultsValue
      }
      return nil
    }

    let enabledValue = value("YAMADA_DEVICE_E2E_TESTS")?.lowercased() ?? "0"
    let isEnabled = enabledValue == "1" || enabledValue == "true" || enabledValue == "yes"
    guard isEnabled else { return nil }

    guard
      let backendRaw = value("YAMADA_DEVICE_TEST_BACKEND_URL"),
      let backendURL = URL(string: backendRaw),
      !backendRaw.isEmpty
    else {
      return nil
    }

    guard let authSecret = value("YAMADA_DEVICE_TEST_AUTH_SECRET"), !authSecret.isEmpty else {
      return nil
    }

    let mealURL = URL(string: value("YAMADA_DEVICE_TEST_MEAL_API_URL") ?? "") ?? backendURL
    let userPrefix = value("YAMADA_DEVICE_TEST_USER_ID") ?? "ios_device_e2e_user"
    let userId = "\(userPrefix)_\(UUID().uuidString.prefix(8))"
    let pushToken = value("YAMADA_DEVICE_PUSH_TOKEN") ?? String(repeating: "a", count: 64)
    let liveToken =
      value("YAMADA_DEVICE_LIVE_ACTIVITY_PUSH_TOKEN") ?? String(repeating: "b", count: 64)
    let routeScreen = value("YAMADA_DEVICE_ROUTE_SCREEN") ?? "log"

    return APNsDeviceE2EConfig(
      backendURL: backendURL,
      mealAPIURL: mealURL,
      authSecret: authSecret,
      userId: userId,
      pushToken: pushToken,
      liveActivityPushToken: liveToken,
      routeScreen: routeScreen
    )
  }

  private static func loadConfigFile(path: String) -> [String: String] {
    guard
      let data = FileManager.default.contents(atPath: path),
      let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else {
      return [:]
    }

    var values: [String: String] = [:]
    for (key, value) in raw {
      switch value {
      case let string as String:
        values[key] = string
      case let number as NSNumber:
        values[key] = number.stringValue
      case let bool as Bool:
        values[key] = bool ? "1" : "0"
      default:
        continue
      }
    }
    return values
  }

  private static func loadDefaults() -> [String: String] {
    let defaults = UserDefaults.standard
    let keys = [
      "YAMADA_DEVICE_E2E_TESTS",
      "YAMADA_DEVICE_TEST_BACKEND_URL",
      "YAMADA_DEVICE_TEST_MEAL_API_URL",
      "YAMADA_DEVICE_TEST_AUTH_SECRET",
      "YAMADA_DEVICE_TEST_USER_ID",
      "YAMADA_DEVICE_PUSH_TOKEN",
      "YAMADA_DEVICE_LIVE_ACTIVITY_PUSH_TOKEN",
      "YAMADA_DEVICE_ROUTE_SCREEN"
    ]

    var values: [String: String] = [:]
    for key in keys {
      if let string = defaults.string(forKey: key), !string.isEmpty {
        values[key] = string
        continue
      }
      guard let object = defaults.object(forKey: key) else { continue }
      switch object {
      case let bool as Bool:
        values[key] = bool ? "1" : "0"
      case let number as NSNumber:
        values[key] = number.stringValue
      default:
        break
      }
    }
    return values
  }
}

/// Device-only APNs/Live Activity E2E checks for Stage B (`T179`).
///
/// These tests are opt-in and intentionally skipped on simulators.
@MainActor
final class APNsLiveActivityDeviceE2ETests: XCTestCase {
  private var config: APNsDeviceE2EConfig!
  private var tokenManager: TokenManager!
  private var apiClient: APIClient!
  private var session: URLSession!

  override func setUpWithError() throws {
    try super.setUpWithError()

    guard !Self.isSimulator else {
      throw XCTSkip("Device-only APNs E2E tests are not supported on simulators.")
    }

    guard let config = APNsDeviceE2EConfig.load(from: ProcessInfo.processInfo.environment) else {
      throw XCTSkip(
        "Device E2E tests are disabled or misconfigured. "
          + "Set YAMADA_DEVICE_E2E_TESTS=1 with device backend/auth settings (env or defaults)."
      )
    }
    self.config = config

    let sessionConfig = URLSessionConfiguration.ephemeral
    sessionConfig.timeoutIntervalForRequest = 30
    session = URLSession(configuration: sessionConfig)

    tokenManager = TokenManager()
    tokenManager.clearTokens()

    let apiConfig = APIConfiguration(
      environment: .development,
      coachingBaseURL: config.backendURL,
      mealAnalysisBaseURL: config.mealAPIURL,
      userId: config.userId,
      locale: "US",
      timezone: "UTC",
      authSecret: config.authSecret
    )
    apiClient = APIClient(
      configuration: apiConfig,
      tokenManager: tokenManager,
      session: session
    )
  }

  override func tearDown() {
    tokenManager?.clearTokens()
    session?.invalidateAndCancel()
    super.tearDown()
  }

  func testPermissionDeliveryTapRouteContract() async throws {
    try await assertBackendHealth()
    try await authenticate()
    try await assertNotificationPermissionIsReady()
    try await assertDeliveryFlow()
    try await assertRouteBridge()
    try await sendTapSignal()
  }

  private func assertNotificationPermissionIsReady() async throws {
    let center = UNUserNotificationCenter.current()
    var permissionSettings = await center.notificationSettings()

    if permissionSettings.authorizationStatus == .notDetermined {
      _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
      permissionSettings = await center.notificationSettings()
    }

    switch permissionSettings.authorizationStatus {
    case .authorized, .provisional, .ephemeral:
      return
    case .denied:
      XCTFail(
        "Notification permission must be pre-granted for device E2E. "
          + "Current status: \(permissionSettings.authorizationStatus.rawValue)"
      )
      throw DeviceE2EError.notificationPermissionNotReady
    case .notDetermined:
      XCTFail(
        "Notification permission prompt was not completed. "
          + "Unlock the device and tap Allow, then rerun."
      )
      throw DeviceE2EError.notificationPermissionNotReady
    @unknown default:
      XCTFail("Unknown notification authorization status.")
      throw DeviceE2EError.notificationPermissionUnknown
    }
  }

  private func assertDeliveryFlow() async throws {
    let push = try await apiClient.registerPushToken(
      userId: config.userId,
      deviceToken: config.pushToken,
      environment: "sandbox"
    )
    XCTAssertEqual(push.status, "ok")

    let registration = try await apiClient.registerLiveActivity(
      activityType: "daily_coaching",
      pushToken: config.liveActivityPushToken
    )
    XCTAssertFalse(registration.registrationId.isEmpty)

    let liveUpdate = try await apiClient.updateLiveActivity(
      registrationId: registration.registrationId,
      contentState: LiveActivityContentStatePayload(
        progressPct: 0.67,
        mealsLogged: 2,
        statusText: "Device E2E update"
      )
    )
    XCTAssertEqual(liveUpdate.updated, true)
    XCTAssertEqual(liveUpdate.queued, true)
  }

  private func assertRouteBridge() async throws {
    let deepLinkExpectation = expectation(description: "Notification route posted")
    var routedScreen: String?
    let observer = NotificationCenter.default.addObserver(
      forName: .notificationDeepLink,
      object: nil,
      queue: .main
    ) { notification in
      routedScreen = notification.userInfo?["screen"] as? String
      deepLinkExpectation.fulfill()
    }
    defer { NotificationCenter.default.removeObserver(observer) }

    let manager = NotificationManager()
    await manager.processNotificationInteraction(
      actionIdentifier: UNNotificationDefaultActionIdentifier,
      category: NotificationCategory.coachMessage.rawValue,
      screen: config.routeScreen
    )

    await fulfillment(of: [deepLinkExpectation], timeout: 1.0)
    XCTAssertEqual(routedScreen, config.routeScreen)
  }

  private func sendTapSignal() async throws {
    let timestamp = ISO8601DateFormatter().string(from: Date())
    let tapEvent = EventEnvelope(
      userId: config.userId,
      eventType: "NOTIFICATION_TAPPED",
      normalizedEvent: [
        "notification_type": .string("coach_message"),
        "time_to_tap_ms": .int(450),
        "timestamp_local": .string(timestamp),
        "screen": .string(config.routeScreen)
      ],
      normalizedUserState: [
        "profile": .dict([:])
      ],
      context: ["source": .string("device_e2e")]
    )
    let eventResult = try await apiClient.sendEvent(tapEvent)
    XCTAssertEqual(eventResult.status, "ok")
  }

  private enum DeviceE2EError: Error {
    case notificationPermissionNotReady
    case notificationPermissionUnknown
  }

  private func authenticate() async throws {
    let token = AuthViewModel.computeHMACToken(
      userId: config.userId,
      secret: config.authSecret
    )
    let auth = try await apiClient.authenticate(userId: config.userId, token: token)
    XCTAssertEqual(auth.tokenType.lowercased(), "bearer")
    tokenManager.setTokens(access: auth.accessToken, refresh: auth.refreshToken)
  }

  private func assertBackendHealth() async throws {
    let healthURL = config.backendURL.appendingPathComponent("/health")
    let (data, response) = try await session.data(from: healthURL)
    let httpResponse = try XCTUnwrap(response as? HTTPURLResponse)
    XCTAssertEqual(httpResponse.statusCode, 200)

    let payload = try XCTUnwrap(
      try JSONSerialization.jsonObject(with: data) as? [String: Any]
    )
    XCTAssertEqual(payload["status"] as? String, "ok")
  }

  private static var isSimulator: Bool {
    #if targetEnvironment(simulator)
      true
    #else
      false
    #endif
  }
}
