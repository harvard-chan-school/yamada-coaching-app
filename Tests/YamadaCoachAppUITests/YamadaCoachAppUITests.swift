import Foundation
import XCTest

private enum ExpectedSurface: String {
  case home
  case log
  case coach
  case journey
  case onboarding
  case settings
}

private struct MatrixScenario: Decodable {
  let caseId: String
  let screen: String
  let mockVariant: String
  let locale: String
  let timezone: String
  let dynamicType: String

  enum CodingKeys: String, CodingKey {
    case caseId = "case_id"
    case screen
    case mockVariant = "mock_variant"
    case locale
    case timezone
    case dynamicType = "dynamic_type"
  }

  var expectedSurface: ExpectedSurface {
    switch screen {
    case "home":
      return .home
    case "log":
      return .log
    case "coach", "chat":
      return .coach
    case "journey":
      return .journey
    case "onboarding":
      return .onboarding
    case "settings":
      return .settings
    default:
      return .home
    }
  }
}

@MainActor
final class YamadaCoachAppUITests: XCTestCase {

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  func testMainTabsNavigateCoreScreens() throws {
    let app = launchApp(screen: "home")

    XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 10))

    let tabBar = app.tabBars.firstMatch
    XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

    func tapTab(_ label: String, expect navTitle: String) {
      app.activate()
      let button = tabBar.buttons[label]
      XCTAssertTrue(button.waitForExistence(timeout: 5))
      button.tap()
      XCTAssertTrue(app.navigationBars[navTitle].waitForExistence(timeout: 6))
    }

    tapTab("Log", expect: "Log Meal")
    tapTab("Coach", expect: "Coach")
    tapTab("Journey", expect: "Journey")
    tapTab("Home", expect: "Home")
  }

  func testSettingsSheetOpenAndClose() throws {
    let app = launchApp(screen: "home")

    let settingsButton = app.buttons["button.open_settings"]
    XCTAssertTrue(settingsButton.waitForExistence(timeout: 10))
    settingsButton.tap()

    XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    app.buttons["Done"].tap()
    XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 5))
  }

  func testOnboardingRouteLaunchesStepFlow() throws {
    let app = launchApp(screen: "onboarding")

    XCTAssertTrue(app.staticTexts["Step 1 of 7"].waitForExistence(timeout: 5))
  }

  /// One-time helper test for physical-device lanes to trigger the
  /// notification permission dialog and accept it when shown.
  func testPrimeNotificationPermission() throws {
    let app = XCUIApplication()
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    addUIInterruptionMonitor(withDescription: "Notification Permission Prompt") { alert in
      Self.tapFirstExistingButton(in: alert, titles: ["Allow", "許可", "OK"])
    }

    app.launchArguments = [
      "--ui-testing",
      "--mock-data",
      "--screen", "home",
      "--request-notification-permission"
    ]
    app.launch()

    XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 10))

    // Trigger interruption monitor if the system prompt is currently visible.
    for _ in 0..<3 {
      app.tap()
      RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    _ = Self.tapFirstExistingButton(in: springboard, titles: ["Allow", "許可", "OK"], timeout: 1.0)
    app.activate()
    XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 5))
  }

  func testMatrixScenarioLaunchesExpectedSurface() throws {
    let scenario =
      loadMatrixScenarioFromEnvironment()
      ?? MatrixScenario(
        caseId: "fallback_local",
        screen: "home",
        mockVariant: "default",
        locale: "en_US",
        timezone: "UTC",
        dynamicType: "UICTContentSizeCategoryM"
      )

    let app = launchApp(
      screen: scenario.screen,
      variant: scenario.mockVariant,
      locale: scenario.locale,
      timezone: scenario.timezone,
      dynamicType: scenario.dynamicType,
      scenarioId: scenario.caseId
    )

    assertSurface(scenario.expectedSurface, in: app)
  }

  private func loadMatrixScenarioFromEnvironment() -> MatrixScenario? {
    let env = ProcessInfo.processInfo.environment
    guard let rawJSON = env["YAMADA_UI_TEST_MATRIX_CASE_JSON"], !rawJSON.isEmpty else {
      return nil
    }
    guard let data = rawJSON.data(using: .utf8) else {
      XCTFail("YAMADA_UI_TEST_MATRIX_CASE_JSON is not valid UTF-8")
      return nil
    }
    do {
      return try JSONDecoder().decode(MatrixScenario.self, from: data)
    } catch {
      XCTFail("Failed to decode matrix scenario JSON: \(error)")
      return nil
    }
  }

  private func assertSurface(_ surface: ExpectedSurface, in app: XCUIApplication) {
    switch surface {
    case .home:
      XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 6))
    case .log:
      XCTAssertTrue(app.navigationBars["Log Meal"].waitForExistence(timeout: 6))
    case .coach:
      XCTAssertTrue(app.navigationBars["Coach"].waitForExistence(timeout: 6))
    case .journey:
      XCTAssertTrue(app.navigationBars["Journey"].waitForExistence(timeout: 6))
    case .onboarding:
      XCTAssertTrue(app.staticTexts["Step 1 of 7"].waitForExistence(timeout: 6))
    case .settings:
      XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 6))
    }
  }

  private static func tapFirstExistingButton(
    in container: XCUIElement,
    titles: [String],
    timeout: TimeInterval = 0
  ) -> Bool {
    for title in titles {
      let button = container.buttons[title]
      if timeout > 0 {
        if button.waitForExistence(timeout: timeout) {
          button.tap()
          return true
        }
      } else if button.exists {
        button.tap()
        return true
      }
    }
    return false
  }

  @discardableResult
  private func launchApp(
    screen: String,
    variant: String = "default",
    locale: String = "en_US",
    timezone: String = "UTC",
    dynamicType: String = "UICTContentSizeCategoryM",
    scenarioId: String? = nil
  ) -> XCUIApplication {
    let app = XCUIApplication()
    let language = locale.split(separator: "_").first.map(String.init) ?? "en"
    app.launchArguments = [
      "--ui-testing",
      "--mock-data",
      "--mock-variant", variant,
      "--screen", screen,
      "-AppleLanguages", "(\(language))",
      "-AppleLocale", locale,
      "-UIPreferredContentSizeCategoryName", dynamicType
    ]
    app.launchEnvironment["TZ"] = timezone
    if let scenarioId {
      app.launchEnvironment["YAMADA_UI_TEST_SCENARIO_ID"] = scenarioId
    }
    app.launch()
    return app
  }
}
