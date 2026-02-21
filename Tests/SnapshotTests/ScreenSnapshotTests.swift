import SnapshotTesting
import SwiftUI
import XCTest

@testable import YamadaCoachApp

@MainActor
final class ScreenSnapshotTests: SnapshotTestCase {

  func testMealLogView() {
    let appState = AppState()
    let view = NavigationStack {
      MealLogView()
    }
    .environment(appState)
    .frame(width: 393, height: 852)

    assertSnapshot(of: makeHostingController(view), as: .image)
  }

  func testJourneyView() {
    let appState = AppState()
    let view = NavigationStack {
      JourneyView()
    }
    .environment(appState)
    .frame(width: 393, height: 852)

    assertSnapshot(of: makeHostingController(view), as: .image)
  }

  func testSettingsView() {
    let appState = AppState()
    let view = SettingsView()
      .environment(appState)
      .frame(width: 393, height: 852)

    assertSnapshot(of: makeHostingController(view), as: .image)
  }

  func testOnboardingView() {
    let appState = AppState()
    let view = OnboardingView()
      .environment(appState)
      .frame(width: 393, height: 852)

    assertSnapshot(of: makeHostingController(view), as: .image)
  }

}
