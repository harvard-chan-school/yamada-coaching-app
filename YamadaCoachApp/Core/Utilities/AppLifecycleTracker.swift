import Foundation

@MainActor
protocol AppLifecycleEventLogging: AnyObject {
  func logAppOpen(userId: String)
  func logAppBackground(userId: String)
  func logAppRestore(userId: String)
  func logAppTerminate(userId: String)
  func logSessionStart(userId: String)
  func logSessionEnd(durationSeconds: Int, userId: String)
}

enum AppLifecyclePhase {
  case active
  case inactive
  case background
}

@MainActor
final class AppLifecycleTracker {
  enum State: Equatable {
    case notStarted
    case active
    case background
    case terminated
  }

  typealias NowProvider = () -> Date

  private let userId: String
  private let eventLogger: any AppLifecycleEventLogging
  private let nowProvider: NowProvider

  private(set) var state: State = .notStarted
  private var sessionStartedAt: Date?

  init(
    userId: String,
    eventLogger: any AppLifecycleEventLogging,
    nowProvider: @escaping NowProvider = Date.init
  ) {
    self.userId = userId
    self.eventLogger = eventLogger
    self.nowProvider = nowProvider
  }

  func handleLaunch() {
    guard state == .notStarted || state == .terminated else { return }
    eventLogger.logAppOpen(userId: userId)
    startSessionIfNeeded()
    state = .active
  }

  func handlePhaseChange(_ phase: AppLifecyclePhase) {
    switch phase {
    case .active:
      handleBecameActive()
    case .inactive:
      break
    case .background:
      handleDidEnterBackground()
    }
  }

  func handleWillTerminate() {
    if state == .active {
      eventLogger.logAppBackground(userId: userId)
      endSessionIfNeeded()
    }
    eventLogger.logAppTerminate(userId: userId)
    state = .terminated
  }

  private func handleBecameActive() {
    switch state {
    case .notStarted, .terminated:
      eventLogger.logAppOpen(userId: userId)
      startSessionIfNeeded()
      state = .active
    case .background:
      eventLogger.logAppRestore(userId: userId)
      startSessionIfNeeded()
      state = .active
    case .active:
      break
    }
  }

  private func handleDidEnterBackground() {
    guard state == .active else { return }
    eventLogger.logAppBackground(userId: userId)
    endSessionIfNeeded()
    state = .background
  }

  private func startSessionIfNeeded() {
    guard sessionStartedAt == nil else { return }
    sessionStartedAt = nowProvider()
    eventLogger.logSessionStart(userId: userId)
  }

  private func endSessionIfNeeded() {
    guard let startedAt = sessionStartedAt else { return }
    let elapsed = Int(nowProvider().timeIntervalSince(startedAt))
    let durationSeconds = max(1, elapsed)
    eventLogger.logSessionEnd(durationSeconds: durationSeconds, userId: userId)
    sessionStartedAt = nil
  }
}

extension EventLogger: AppLifecycleEventLogging {}
