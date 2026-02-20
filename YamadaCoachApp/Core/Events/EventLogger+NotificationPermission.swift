import Foundation

extension EventLogger {
  func logPushPermissionStatus(status: NotificationAuthorizationStatus, userId: String) {
    guard let payload = Self.pushPermissionEventPayload(for: status) else {
      return
    }
    log(
      event: EventEnvelope(
        userId: userId,
        eventType: payload.eventType,
        normalizedEvent: payload.normalizedEvent
      ))
  }

  nonisolated static func pushPermissionEventPayload(
    for status: NotificationAuthorizationStatus
  ) -> (eventType: String, normalizedEvent: [String: AnyCodable])? {
    switch status {
    case .authorized:
      return (
        eventType: "NOTIFICATION_PERMISSION_GRANTED",
        normalizedEvent: [
          "granted": .bool(true),
          "permission_status": .string("authorized")
        ]
      )
    case .provisional:
      return (
        eventType: "NOTIFICATION_PERMISSION_GRANTED",
        normalizedEvent: [
          "granted": .bool(true),
          "permission_status": .string("provisional")
        ]
      )
    case .denied:
      return (
        eventType: "NOTIFICATION_PERMISSION_DENIED",
        normalizedEvent: [
          "granted": .bool(false),
          "permission_status": .string("denied")
        ]
      )
    case .notDetermined:
      return nil
    }
  }
}
