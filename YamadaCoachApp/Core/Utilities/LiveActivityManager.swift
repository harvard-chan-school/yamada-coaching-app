@preconcurrency import ActivityKit
import Foundation
import Observation

/// Coordinates Live Activity lifecycle and backend sync.
///
/// Keeps one local ActivityKit instance active while syncing both backend activity types:
/// `daily_coaching` and (when applicable) `milestone_countdown`.
@MainActor
@Observable
final class LiveActivityManager {

  private enum StorageKey {
    static let dailyRegistrationId = "live_activity_daily_registration_id"
    static let milestoneRegistrationId = "live_activity_milestone_registration_id"
    static let dailyPushToken = "live_activity_daily_push_token"
  }

  private struct MilestoneCountdownContext: Sendable {
    let targetStreak: Int
    let daysRemaining: Int

    var statusText: String {
      let suffix = daysRemaining == 1 ? "day" : "days"
      return "\(daysRemaining) more \(suffix) for \(targetStreak)-day streak!"
    }
  }

  private static let dailyActivityType = "daily_coaching"
  private static let milestoneActivityType = "milestone_countdown"
  private static let milestoneThresholds = [3, 7, 14, 21, 30]
  private static let staleSeconds: TimeInterval = 4 * 60 * 60

  private(set) var lastSyncAt: Date?

  private var observedActivityId: String?
  private var pushTokenTask: Task<Void, Never>?

  private var dailyRegistrationId: String?
  private var milestoneRegistrationId: String?
  private var lastPushToken: String?
  private var lastRenderedState: MealTrackingAttributes.ContentState?
  private var lastDailyBackendState: LiveActivityContentStatePayload?
  private var lastMilestoneBackendState: LiveActivityContentStatePayload?
  private var pendingMilestoneBackendState: LiveActivityContentStatePayload?

  init() {
    dailyRegistrationId = UserDefaults.standard.string(forKey: StorageKey.dailyRegistrationId)
    milestoneRegistrationId = UserDefaults.standard.string(
      forKey: StorageKey.milestoneRegistrationId)
    lastPushToken = UserDefaults.standard.string(forKey: StorageKey.dailyPushToken)
  }

  func syncDailyCoaching(from state: HomeState, apiClient: APIClient, userId: String) async {
    guard #available(iOS 16.2, *) else { return }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

    let milestoneContext = buildMilestoneCountdownContext(from: state)
    let activityState = buildActivityState(from: state, milestoneContext: milestoneContext)
    let dailyBackendState = buildBackendState(from: state, activityState: activityState)
    let milestoneBackendState = buildMilestoneBackendState(
      milestoneContext: milestoneContext,
      activityState: activityState
    )
    pendingMilestoneBackendState = milestoneBackendState

    do {
      let activity = try requestOrReuseActivity(
        userId: userId,
        initialState: activityState,
        apiClient: apiClient
      )
      await updateLockScreenActivity(activity, state: activityState)
      try await updateDailyBackendState(apiClient: apiClient, state: dailyBackendState)

      if let milestoneBackendState {
        try await ensureMilestoneRegistrationIfNeeded(apiClient: apiClient)
        try await updateMilestoneBackendState(
          apiClient: apiClient,
          state: milestoneBackendState
        )
      } else {
        lastMilestoneBackendState = nil
      }
      lastSyncAt = Date()
    } catch {
      // Live Activity sync failures are intentionally non-fatal.
    }
  }

  @available(iOS 16.2, *)
  private func requestOrReuseActivity(
    userId: String,
    initialState: MealTrackingAttributes.ContentState,
    apiClient: APIClient
  ) throws -> Activity<MealTrackingAttributes> {
    if let existing = Activity<MealTrackingAttributes>.activities.first(where: {
      $0.attributes.userId == userId
    }) {
      observePushTokenUpdates(for: existing, apiClient: apiClient)
      return existing
    }

    let attributes = MealTrackingAttributes(userId: userId, startDate: Date())
    let initialContent = ActivityContent(
      state: initialState,
      staleDate: Date().addingTimeInterval(Self.staleSeconds)
    )
    let activity = try Activity<MealTrackingAttributes>.request(
      attributes: attributes,
      content: initialContent,
      pushType: .token
    )
    observePushTokenUpdates(for: activity, apiClient: apiClient)
    return activity
  }

  @available(iOS 16.2, *)
  private func updateLockScreenActivity(
    _ activity: Activity<MealTrackingAttributes>,
    state: MealTrackingAttributes.ContentState
  ) async {
    guard state != lastRenderedState else { return }
    let content = ActivityContent(
      state: state,
      staleDate: Date().addingTimeInterval(Self.staleSeconds)
    )
    await activity.update(content)
    lastRenderedState = state
  }

  private func updateDailyBackendState(
    apiClient: APIClient,
    state: LiveActivityContentStatePayload
  ) async throws {
    guard state != lastDailyBackendState else { return }
    let response = try await apiClient.updateLiveActivity(
      registrationId: dailyRegistrationId,
      contentState: state
    )
    if let registrationId = response.registrationId, !registrationId.isEmpty {
      self.dailyRegistrationId = registrationId
      UserDefaults.standard.set(registrationId, forKey: StorageKey.dailyRegistrationId)
    }
    lastDailyBackendState = state
  }

  private func updateMilestoneBackendState(
    apiClient: APIClient,
    state: LiveActivityContentStatePayload
  ) async throws {
    guard state != lastMilestoneBackendState else { return }
    let response = try await apiClient.updateLiveActivity(
      registrationId: milestoneRegistrationId,
      contentState: state
    )
    if let registrationId = response.registrationId, !registrationId.isEmpty {
      milestoneRegistrationId = registrationId
      UserDefaults.standard.set(registrationId, forKey: StorageKey.milestoneRegistrationId)
    }
    lastMilestoneBackendState = state
  }

  @available(iOS 16.2, *)
  private func observePushTokenUpdates(
    for activity: Activity<MealTrackingAttributes>,
    apiClient: APIClient
  ) {
    guard observedActivityId != activity.id else { return }

    observedActivityId = activity.id
    pushTokenTask?.cancel()
    let activityId = activity.id
    pushTokenTask = Task { @MainActor [weak self] in
      guard let self else { return }
      await self.consumePushTokenUpdates(activityId: activityId, apiClient: apiClient)
    }
  }

  @available(iOS 16.2, *)
  private func consumePushTokenUpdates(activityId: String, apiClient: APIClient) async {
    guard
      let activity = Activity<MealTrackingAttributes>.activities.first(where: {
        $0.id == activityId
      })
    else {
      return
    }

    for await tokenData in activity.pushTokenUpdates {
      await registerPushTokenIfNeeded(
        Self.hexEncoded(tokenData),
        apiClient: apiClient
      )
    }
  }

  private func registerPushTokenIfNeeded(_ token: String, apiClient: APIClient) async {
    guard !token.isEmpty else { return }
    let tokenChanged = token != lastPushToken

    if tokenChanged || dailyRegistrationId == nil {
      do {
        let response = try await apiClient.registerLiveActivity(
          activityType: Self.dailyActivityType,
          pushToken: token
        )
        dailyRegistrationId = response.registrationId
        UserDefaults.standard.set(response.registrationId, forKey: StorageKey.dailyRegistrationId)
      } catch {
        // Keep local state and retry on next token update or app sync.
      }
    }

    if pendingMilestoneBackendState != nil && (tokenChanged || milestoneRegistrationId == nil) {
      do {
        let response = try await apiClient.registerLiveActivity(
          activityType: Self.milestoneActivityType,
          pushToken: token
        )
        milestoneRegistrationId = response.registrationId
        UserDefaults.standard.set(
          response.registrationId, forKey: StorageKey.milestoneRegistrationId)
      } catch {
        // Non-fatal: retry on next sync.
      }
    }

    if tokenChanged {
      lastPushToken = token
      UserDefaults.standard.set(token, forKey: StorageKey.dailyPushToken)
    }
  }

  private func ensureMilestoneRegistrationIfNeeded(apiClient: APIClient) async throws {
    guard milestoneRegistrationId == nil else { return }
    guard let token = lastPushToken, !token.isEmpty else { return }
    let response = try await apiClient.registerLiveActivity(
      activityType: Self.milestoneActivityType,
      pushToken: token
    )
    milestoneRegistrationId = response.registrationId
    UserDefaults.standard.set(response.registrationId, forKey: StorageKey.milestoneRegistrationId)
  }

  private func buildActivityState(
    from state: HomeState,
    milestoneContext: MilestoneCountdownContext?
  ) -> MealTrackingAttributes.ContentState {
    let mealsLogged = max(0, state.mealsLogged ?? 0)
    let mealsTarget = max(1, state.mealsTarget ?? 3)
    let streakDays = max(0, state.streakDays ?? 0)
    let mealHint = state.mealContext?.mostCommonFoods?.first
    let focusText = state.todayFocusCard?.content?["text"]?.stringValue
    let statusText =
      milestoneContext?.statusText
      ?? focusText
      ?? "\(mealsLogged)/\(mealsTarget) meals today"

    return MealTrackingAttributes.ContentState(
      mealsLogged: mealsLogged,
      mealsTarget: mealsTarget,
      lastMealName: mealHint,
      streakDays: streakDays,
      statusText: statusText
    )
  }

  private func buildBackendState(
    from state: HomeState,
    activityState: MealTrackingAttributes.ContentState
  ) -> LiveActivityContentStatePayload {
    let progress = min(
      1,
      max(0, Double(activityState.mealsLogged) / Double(max(1, activityState.mealsTarget)))
    )
    let status =
      activityState.statusText
      ?? state.todayFocusCard?.content?["text"]?.stringValue
      ?? "\(activityState.mealsLogged)/\(activityState.mealsTarget) meals today"

    return LiveActivityContentStatePayload(
      progressPct: progress,
      mealsLogged: activityState.mealsLogged,
      statusText: status
    )
  }

  private func buildMilestoneCountdownContext(from state: HomeState) -> MilestoneCountdownContext? {
    let streakDays = max(0, state.streakDays ?? 0)
    guard let nextTarget = Self.milestoneThresholds.first(where: { $0 > streakDays }) else {
      return nil
    }
    let daysRemaining = nextTarget - streakDays
    guard daysRemaining > 0 && daysRemaining <= 2 else {
      return nil
    }
    return MilestoneCountdownContext(
      targetStreak: nextTarget,
      daysRemaining: daysRemaining
    )
  }

  private func buildMilestoneBackendState(
    milestoneContext: MilestoneCountdownContext?,
    activityState: MealTrackingAttributes.ContentState
  ) -> LiveActivityContentStatePayload? {
    guard let milestoneContext else { return nil }

    let progress = min(
      1,
      max(
        0,
        1 - (Double(milestoneContext.daysRemaining) / Double(max(1, milestoneContext.targetStreak)))
      )
    )
    return LiveActivityContentStatePayload(
      progressPct: progress,
      mealsLogged: activityState.mealsLogged,
      statusText: milestoneContext.statusText
    )
  }

  private static func hexEncoded(_ data: Data) -> String {
    data.map { String(format: "%02x", $0) }.joined()
  }
}
