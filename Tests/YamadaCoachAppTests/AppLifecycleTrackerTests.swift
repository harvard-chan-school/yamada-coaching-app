import Foundation
import XCTest

@testable import YamadaCoachApp

@MainActor
final class AppLifecycleTrackerTests: XCTestCase {

  private final class TestClock {
    var now: Date

    init(now: Date) {
      self.now = now
    }

    func advance(seconds: TimeInterval) {
      now = now.addingTimeInterval(seconds)
    }
  }

  private struct LoggedEvent: Equatable {
    let name: String
    let durationSeconds: Int?
  }

  private final class LifecycleLoggerSpy: AppLifecycleEventLogging {
    var events: [LoggedEvent] = []

    func logAppOpen(userId: String) {
      events.append(LoggedEvent(name: "app_open", durationSeconds: nil))
    }

    func logAppBackground(userId: String) {
      events.append(LoggedEvent(name: "app_background", durationSeconds: nil))
    }

    func logAppRestore(userId: String) {
      events.append(LoggedEvent(name: "app_restore", durationSeconds: nil))
    }

    func logAppTerminate(userId: String) {
      events.append(LoggedEvent(name: "app_terminate", durationSeconds: nil))
    }

    func logSessionStart(userId: String) {
      events.append(LoggedEvent(name: "session_start", durationSeconds: nil))
    }

    func logSessionEnd(durationSeconds: Int, userId: String) {
      events.append(
        LoggedEvent(name: "session_end", durationSeconds: durationSeconds)
      )
    }
  }

  func testLaunchBackgroundRestoreTerminateScenario() {
    let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
    let logger = LifecycleLoggerSpy()
    let tracker = AppLifecycleTracker(
      userId: "test-user",
      eventLogger: logger,
      nowProvider: { clock.now }
    )

    tracker.handleLaunch()
    clock.advance(seconds: 45)
    tracker.handlePhaseChange(.background)
    clock.advance(seconds: 2)
    tracker.handlePhaseChange(.active)
    clock.advance(seconds: 15)
    tracker.handleWillTerminate()

    XCTAssertEqual(
      logger.events,
      [
        LoggedEvent(name: "app_open", durationSeconds: nil),
        LoggedEvent(name: "session_start", durationSeconds: nil),
        LoggedEvent(name: "app_background", durationSeconds: nil),
        LoggedEvent(name: "session_end", durationSeconds: 45),
        LoggedEvent(name: "app_restore", durationSeconds: nil),
        LoggedEvent(name: "session_start", durationSeconds: nil),
        LoggedEvent(name: "app_background", durationSeconds: nil),
        LoggedEvent(name: "session_end", durationSeconds: 15),
        LoggedEvent(name: "app_terminate", durationSeconds: nil)
      ]
    )
    XCTAssertEqual(tracker.state, .terminated)
  }

  func testDuplicateTransitionsDoNotEmitDuplicateEvents() {
    let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
    let logger = LifecycleLoggerSpy()
    let tracker = AppLifecycleTracker(
      userId: "test-user",
      eventLogger: logger,
      nowProvider: { clock.now }
    )

    tracker.handleLaunch()
    tracker.handlePhaseChange(.active)
    clock.advance(seconds: 10)
    tracker.handlePhaseChange(.background)
    tracker.handlePhaseChange(.background)
    tracker.handlePhaseChange(.active)
    tracker.handlePhaseChange(.active)

    let names = logger.events.map(\.name)
    XCTAssertEqual(
      names,
      [
        "app_open",
        "session_start",
        "app_background",
        "session_end",
        "app_restore",
        "session_start"
      ]
    )
  }

  func testTerminateFromBackgroundDoesNotDoubleCloseSession() {
    let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
    let logger = LifecycleLoggerSpy()
    let tracker = AppLifecycleTracker(
      userId: "test-user",
      eventLogger: logger,
      nowProvider: { clock.now }
    )

    tracker.handleLaunch()
    clock.advance(seconds: 5)
    tracker.handlePhaseChange(.background)
    tracker.handleWillTerminate()

    XCTAssertEqual(
      logger.events,
      [
        LoggedEvent(name: "app_open", durationSeconds: nil),
        LoggedEvent(name: "session_start", durationSeconds: nil),
        LoggedEvent(name: "app_background", durationSeconds: nil),
        LoggedEvent(name: "session_end", durationSeconds: 5),
        LoggedEvent(name: "app_terminate", durationSeconds: nil)
      ]
    )
  }
}
