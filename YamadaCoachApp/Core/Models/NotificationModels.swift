import Foundation

// MARK: - Notification Settings (UserDefaults-persisted)

/// User-configured notification preferences, persisted to UserDefaults.
struct NotificationSettings: Codable, Equatable, Sendable {
  var mealReminders: Bool = true
  var habitReminders: Bool = true
  var coachMessages: Bool = true
  var quietHoursEnabled: Bool = true
  var quietStartHour: Int = 22
  var quietStartMinute: Int = 0
  var quietEndHour: Int = 7
  var quietEndMinute: Int = 0

  private static let storageKey = "com.yamadacoach.notificationSettings"

  /// Loads settings from UserDefaults, or returns defaults if not yet saved.
  static func load() -> NotificationSettings {
    guard let data = UserDefaults.standard.data(forKey: storageKey) else {
      return NotificationSettings()
    }
    return (try? JSONDecoder().decode(NotificationSettings.self, from: data))
      ?? NotificationSettings()
  }

  /// Persists current settings to UserDefaults.
  func save() {
    guard let data = try? JSONEncoder().encode(self) else { return }
    UserDefaults.standard.set(data, forKey: Self.storageKey)
  }
}

// MARK: - Notification Frequency (§9.4)

enum NotificationFrequency: String, CaseIterable, Identifiable, Codable, Sendable {
  case once, twice, threeTimes

  var id: String { rawValue }

  var title: String {
    switch self {
    case .once: "1x per day"
    case .twice: "2x per day"
    case .threeTimes: "3x per day"
    }
  }

  var dailyCount: Int {
    switch self {
    case .once: 1
    case .twice: 2
    case .threeTimes: 3
    }
  }
}

// MARK: - Push Token Registration

/// Request body for POST /push/register.
struct PushTokenRegistrationRequest: Codable, Sendable {
  let userId: String
  let deviceToken: String
  let platform: String = "ios"
  let environment: String

  enum CodingKeys: String, CodingKey {
    case userId = "user_id"
    case deviceToken = "device_token"
    case platform
    case environment
  }
}

/// Response from POST /push/register.
struct PushTokenRegistrationResponse: Codable, Sendable {
  let status: String
}

// MARK: - Live Activity

/// Response from POST /live-activity/register.
struct LiveActivityRegistrationResponse: Codable, Sendable {
  let registrationId: String
  let activityType: String?
  let expiresAt: String?
}

/// Payload for PATCH /live-activity/update content_state.
struct LiveActivityContentStatePayload: Codable, Sendable, Equatable {
  let progressPct: Double
  let mealsLogged: Int
  let statusText: String
}

/// Response from PATCH /live-activity/update.
struct LiveActivityUpdateResponse: Codable, Sendable {
  let registrationId: String?
  let updated: Bool?
  let queued: Bool?
}

// MARK: - Notification Category

/// Categories of push notifications the app handles.
enum NotificationCategory: String, CaseIterable, Sendable {
  case mealReminder = "MEAL_REMINDER"
  case habitCheckIn = "HABIT_CHECK_IN"
  case coachMessage = "COACH_MESSAGE"
  case celebration = "CELEBRATION"
  case weeklyReport = "WEEKLY_REPORT"
}

// MARK: - Notification Action

/// Actionable buttons displayed on notifications.
enum NotificationAction: String, Sendable {
  case logMeal = "LOG_MEAL_ACTION"
  case completeHabit = "COMPLETE_HABIT_ACTION"
  case reply = "REPLY_ACTION"
  case dismiss = "DISMISS_ACTION"
}

// MARK: - Authorization Status

/// Simplified notification authorization state for UI display.
enum NotificationAuthorizationStatus: Sendable {
  case notDetermined
  case authorized
  case denied
  case provisional

  var displayText: String {
    switch self {
    case .notDetermined: "Not Set"
    case .authorized: "Enabled"
    case .denied: "Disabled"
    case .provisional: "Provisional"
    }
  }

  var isEnabled: Bool {
    switch self {
    case .authorized, .provisional: true
    case .notDetermined, .denied: false
    }
  }
}
