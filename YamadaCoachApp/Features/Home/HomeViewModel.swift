import Foundation
import Observation

/// ViewModel for the Home screen.
///
/// stale-while-revalidate パターン:
/// 1. キャッシュ読出し → hit なら即表示、staleHit なら表示しつつバックグラウンドで更新
/// 2. API取得 → 成功時にキャッシュ保存
/// 3. miss の場合のみローディング表示
@MainActor
@Observable
// swiftlint:disable:next type_body_length
final class HomeViewModel {
  var homeState: HomeState?
  var isLoading: Bool = false
  var isStaleData: Bool = false
  var error: String?
  var activeCelebration: (tier: CelebrationTier, message: String)?
  var backendCacheStatus: String?
  var backendRefreshReason: String?

  private static let cacheKey = "home"
  private static let cacheTTLSeconds = 300
  private static let maxFollowUpRefreshAttempts = 3
  private static let defaultRetryAfterMs = 2000
  private static let snapshotReferenceDateKey = "snapshot_reference_date_iso8601"

  private var backendRetryAfterMs: Int?
  private var followUpRefreshTask: Task<Void, Never>?
  private var followUpRefreshAttempts = 0

  /// True when any stale/degraded indicator should be rendered on Home.
  var shouldShowCacheStatusIndicator: Bool {
    shouldShowUpdatingIndicator || shouldShowUpdateFailedIndicator || shouldShowSavedDataIndicator
  }

  /// Spinner state for stale-while-revalidate and progressive generation.
  var shouldShowUpdatingIndicator: Bool {
    if isLoading && (isStaleData || isBackendStaleStatus || isBackendRefreshingStatus) {
      return true
    }
    return isBackendRefreshingStatus
  }

  /// Warning state when refresh actually failed and stale/fallback content is shown.
  var shouldShowUpdateFailedIndicator: Bool {
    (error != nil && homeState != nil) || isBackendRefreshFailure
  }

  /// Neutral stale state with no in-flight refresh and no failure.
  var shouldShowSavedDataIndicator: Bool {
    guard isStaleData || isBackendStaleStatus else { return false }
    return !shouldShowUpdatingIndicator && !shouldShowUpdateFailedIndicator
  }

  /// Default initializer — data loaded via loadInitial/refresh.
  init() {}

  /// Initializer with pre-loaded state (for previews and snapshot tests).
  init(preloaded: HomeState) {
    self.homeState = preloaded
    applyServerStateMeta(from: preloaded)
    isStaleData = isBackendStaleStatus
  }

  /// Checks the current focus card for a celebration trigger and shows the overlay.
  func checkCelebrationTrigger() {
    guard let card = homeState?.todayFocusCard,
      card.cardType == "celebration",
      let text = card.content?["text"]?.stringValue
    else {
      return
    }

    let tierString = card.content?["celebration_tier"]?.stringValue ?? "warm"
    let tier: CelebrationTier = tierString == "grand" ? .grand : .warm
    activeCelebration = (tier, text)
  }

  func dismissCelebration() {
    activeCelebration = nil
  }

  // MARK: - Recovery Flow (§14.2 Setback Handling)

  /// Recovery state: detected when streak is broken or grace period is active.
  /// 4 stages: notification → Recovery Card on Home → simplified action → normalization.
  var isInRecoveryFlow: Bool {
    guard let state = homeState else { return false }
    // Check if backend sent a recovery card
    let hasRecoveryCard =
      state.focusCards?.contains { $0.cardType == "recovery" } == true
      || state.todayFocusCard?.cardType == "recovery"
    if hasRecoveryCard { return true }
    // Detect broken streak locally: streakDays == 0 means gap
    if state.streakDays == 0 { return true }
    return false
  }

  /// Generates a fallback recovery FocusCard when backend doesn't provide one.
  /// Returns nil if no recovery is needed or backend already provides it.
  func recoveryFallbackCard() -> FocusCard? {
    guard let state = homeState else { return nil }
    let hasRecoveryCard =
      state.focusCards?.contains { $0.cardType == "recovery" } == true
      || state.todayFocusCard?.cardType == "recovery"
    guard !hasRecoveryCard, state.streakDays == 0 else { return nil }

    var content: [String: AnyCodable] = [
      "text": .string("We noticed you took a break. That's perfectly fine.")
    ]
    if let rate = state.consistencyRate {
      content["consistency_rate"] = .string("\(Int(rate * 100))%")
    }

    return FocusCard(
      cardType: "recovery",
      priority: 100,
      content: content,
      actions: [
        CardAction(label: "Log one thing", eventType: "recovery_micro_task", style: "primary")
      ]
    )
  }

  // MARK: - Bookend Time Logic (§4.3 Peak-End Rule)

  /// Determines whether the bookend should be shown based on time of day.
  ///
  /// - Morning Outlook: 5:00 – 11:59
  /// - Evening Review: 18:00 – 23:59
  /// - No bookend during afternoon (12:00 – 17:59)
  func shouldShowBookend(_ bookend: Bookend, at date: Date? = nil) -> Bool {
    guard let type = bookend.type, type != "none" else { return false }

    let resolvedDate = date ?? Self.currentDateForDeterministicUI()
    let hour = Self.calendarForDeterministicUI().component(.hour, from: resolvedDate)

    switch type {
    case "morning", "morning_outlook":
      return hour >= 5 && hour < 12
    case "evening", "evening_review":
      return hour >= 18 && hour < 24
    default:
      // Unknown types: show if backend sent them
      return true
    }
  }

  func loadInitial(appState: AppState) async {
    guard homeState == nil else { return }

    #if DEBUG
      if appState.isMockDataActive {
        loadMockData(variant: appState.mockVariant)
        return
      }
    #endif

    // キャッシュから読み出し
    let cacheResult = try? appState.databaseManager.loadCachedState(
      key: Self.cacheKey,
      as: HomeState.self
    )

    switch cacheResult {
    case .hit(let cached):
      homeState = cached
      applyServerStateMeta(from: cached)
      isStaleData = isBackendStaleStatus
      return
    case .staleHit(let stale):
      // stale データを即表示し、バックグラウンドで更新
      homeState = stale
      applyServerStateMeta(from: stale)
      isStaleData = true
      await fetchFromAPI(appState: appState)
    case .miss, nil:
      await fetchFromAPI(appState: appState)
    }
  }

  func refresh(appState: AppState) async {
    #if DEBUG
      if appState.isMockDataActive {
        loadMockData(variant: appState.mockVariant)
        return
      }
    #endif

    followUpRefreshAttempts = 0
    await fetchFromAPI(appState: appState)
  }

  // MARK: - Private

  private func fetchFromAPI(appState: AppState) async {
    isLoading = true
    error = nil
    do {
      let freshState = try await appState.apiClient.fetchHomeState()
      homeState = freshState
      applyServerStateMeta(from: freshState)
      isStaleData = isBackendStaleStatus

      // Propagate meal context for MealLog (T135/T138/T157)
      appState.mealContext = freshState.mealContext

      // キャッシュに保存
      try? appState.databaseManager.cacheState(
        key: Self.cacheKey,
        userId: appState.apiConfiguration.userId,
        value: freshState,
        ttlSeconds: Self.cacheTTLSeconds
      )

      // Widget データ更新
      updateWidgetData(from: freshState)

      // Live Activity更新（ロック画面 / Dynamic Island）
      await appState.liveActivityManager.syncDailyCoaching(
        from: freshState,
        apiClient: appState.apiClient,
        userId: appState.apiConfiguration.userId
      )
      scheduleFollowUpRefreshIfNeeded(appState: appState)
    } catch {
      let message = error.localizedDescription
      self.error = message
      cancelFollowUpRefresh(resetAttempts: false)
      appState.eventLogger.logHomeRefreshFailed(
        error: message,
        usedCachedState: homeState != nil,
        userId: appState.apiConfiguration.userId
      )
    }
    isLoading = false
  }

  private var isBackendRefreshingStatus: Bool {
    switch backendCacheStatus {
    case "generating", "stale_revalidate":
      return true
    default:
      return false
    }
  }

  private var isBackendStaleStatus: Bool {
    switch backendCacheStatus {
    case "stale_hit", "stale_revalidate":
      return true
    case "fallback":
      return backendRefreshReason == "refresh_failed"
    default:
      return false
    }
  }

  private var isBackendRefreshFailure: Bool {
    if backendRefreshReason == "refresh_failed" {
      return true
    }
    if backendCacheStatus == "fallback", backendRefreshReason != "onboarding_incomplete" {
      return true
    }
    return false
  }

  private func applyServerStateMeta(from state: HomeState?) {
    backendCacheStatus = state?.stateMeta?.cache?.status
    backendRefreshReason = state?.stateMeta?.cache?.refreshReason
    backendRetryAfterMs = state?.stateMeta?.cache?.retryAfterMs
  }

  private func scheduleFollowUpRefreshIfNeeded(appState: AppState) {
    guard isBackendRefreshingStatus else {
      cancelFollowUpRefresh(resetAttempts: true)
      return
    }
    guard followUpRefreshAttempts < Self.maxFollowUpRefreshAttempts else {
      return
    }
    followUpRefreshTask?.cancel()
    followUpRefreshAttempts += 1
    let retryAfterMs = max(backendRetryAfterMs ?? Self.defaultRetryAfterMs, 500)
    followUpRefreshTask = Task { [weak self] in
      do {
        try await Task.sleep(for: .milliseconds(retryAfterMs))
      } catch {
        return
      }
      guard let self, !Task.isCancelled else {
        return
      }
      await self.fetchFromAPI(appState: appState)
    }
  }

  private func cancelFollowUpRefresh(resetAttempts: Bool) {
    followUpRefreshTask?.cancel()
    followUpRefreshTask = nil
    if resetAttempts {
      followUpRefreshAttempts = 0
    }
  }

  private func updateWidgetData(from state: HomeState) {
    let habits = state.activeHabits ?? []
    let completed = habits.filter { $0.resolvedCompletedToday }.count
    let focusText =
      state.todayFocusCard?.content?["text"]?.stringValue
      ?? "Log one meal to keep momentum."
    let streakDays = state.streakDays ?? 0
    let dayLabel = "Day \(max(1, streakDays))"
    WidgetDataManager.updateFromHomeState(
      mealsLogged: state.mealsLogged ?? 0,
      mealsTarget: state.mealsTarget ?? 3,
      habitsCompleted: completed,
      habitsTotal: habits.count,
      streakDays: streakDays,
      dayLabel: dayLabel,
      focusText: focusText
    )
  }

  private static func currentDateForDeterministicUI(defaults: UserDefaults = .standard) -> Date {
    if let fixedDate = defaults.string(forKey: Self.snapshotReferenceDateKey) {
      if let parsedDate = parseISO8601(fixedDate) {
        return parsedDate
      }
    }
    return Date()
  }

  private static func calendarForDeterministicUI(defaults: UserDefaults = .standard) -> Calendar {
    guard defaults.string(forKey: Self.snapshotReferenceDateKey) != nil else {
      return Calendar.current
    }
    var deterministicCalendar = Calendar(identifier: .gregorian)
    deterministicCalendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
    return deterministicCalendar
  }

  private static func parseISO8601(_ text: String) -> Date? {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    return formatter.date(from: text)
  }

  #if DEBUG
    private func loadMockData(variant: String) {
      switch variant {
      case "celebration":
        homeState = MockDataProvider.celebrationHomeState
      case "evening":
        homeState = MockDataProvider.eveningHomeState
      case "onboarding":
        homeState = MockDataProvider.onboardingIncomplete
      default:
        homeState = MockDataProvider.homeState
      }
      applyServerStateMeta(from: homeState)
      isStaleData = isBackendStaleStatus
      cancelFollowUpRefresh(resetAttempts: true)
    }
  #endif
}
