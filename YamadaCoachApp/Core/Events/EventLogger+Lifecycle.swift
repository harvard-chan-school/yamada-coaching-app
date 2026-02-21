import Foundation

extension EventLogger {
  // MARK: - App Lifecycle Events (T181)

  func logAppRestore(userId: String) {
    log(
      event: EventEnvelope(
        userId: userId,
        eventType: "app_restore"
      ))
  }

  func logAppTerminate(userId: String) {
    log(
      event: EventEnvelope(
        userId: userId,
        eventType: "app_terminate"
      ))
  }
}
