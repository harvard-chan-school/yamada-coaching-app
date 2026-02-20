import XCTest

@testable import YamadaCoachApp

@MainActor
final class EventLoggerConvenienceTests: XCTestCase {

  private var appState: AppState!

  override func setUp() {
    super.setUp()
    appState = AppState()
    appState.isMockDataActive = true
  }

  // MARK: - Screen View Events

  func testLogScreenView() {
    let logger = appState.eventLogger
    // Should not crash
    logger.logScreenView("home", userId: "test_user")
    logger.logScreenView("chat", userId: "test_user")
    logger.logScreenView("meal_log", userId: "test_user")
    logger.logScreenView("journey", userId: "test_user")
    logger.logScreenView("settings", userId: "test_user")
  }

  // MARK: - Home Events

  func testLogCardTap() {
    appState.eventLogger.logCardTap(cardType: "celebration", userId: "test")
  }

  func testLogHabitCheck() {
    appState.eventLogger.logHabitCheck(habitId: "H1", completed: true, userId: "test")
    appState.eventLogger.logHabitCheck(habitId: "H1", completed: false, userId: "test")
  }

  func testLogCelebrationView() {
    appState.eventLogger.logCelebrationView(tier: "grand", userId: "test")
    appState.eventLogger.logCelebrationView(tier: "warm", userId: "test")
  }

  func testLogEvidenceHintTap() {
    appState.eventLogger.logEvidenceHintTap(sourceId: "SRC-001", userId: "test")
  }

  func testLogHomeRefreshFailed() {
    appState.eventLogger.logHomeRefreshFailed(
      error: "offline", usedCachedState: true, userId: "test")
    appState.eventLogger.logHomeRefreshFailed(
      error: "timeout", usedCachedState: false, userId: "test")
  }

  // MARK: - Chat Events

  func testLogMessageSent() {
    appState.eventLogger.logMessageSent(messageType: "text", userId: "test")
  }

  func testLogQuickReplyTap() {
    appState.eventLogger.logQuickReplyTap(value: "more_detail", userId: "test")
  }

  func testLogEvidenceCardOpen() {
    appState.eventLogger.logEvidenceCardOpen(sourceId: "SRC-001", userId: "test")
  }

  // MARK: - MealLog Events

  func testLogPhotoTaken() {
    appState.eventLogger.logPhotoTaken(source: "gallery", userId: "test")
    appState.eventLogger.logPhotoTaken(source: "camera", userId: "test")
  }

  func testLogVoiceStart() {
    appState.eventLogger.logVoiceStart(userId: "test")
  }

  func testLogSearchQuery() {
    appState.eventLogger.logSearchQuery(query: "chicken breast", userId: "test")
  }

  func testLogMealConfirmed() {
    appState.eventLogger.logMealConfirmed(userId: "test")
  }

  // MARK: - Journey Events

  func testLogTabSwitch() {
    appState.eventLogger.logTabSwitch(tab: "today", userId: "test")
    appState.eventLogger.logTabSwitch(tab: "week", userId: "test")
    appState.eventLogger.logTabSwitch(tab: "story", userId: "test")
  }

  func testLogChapterView() {
    appState.eventLogger.logChapterView(chapterId: "CH-001", userId: "test")
  }

  func testLogMilestoneTap() {
    appState.eventLogger.logMilestoneTap(milestoneId: "MS-001", userId: "test")
  }

  // MARK: - Settings Events

  func testLogMemoryView() {
    appState.eventLogger.logMemoryView(userId: "test")
  }

  func testLogNotificationToggle() {
    appState.eventLogger.logNotificationToggle(
      setting: "daily_reminder", enabled: true, userId: "test")
    appState.eventLogger.logNotificationToggle(
      setting: "daily_reminder", enabled: false, userId: "test")
  }

  func testLogPrivacyAction() {
    appState.eventLogger.logPrivacyAction(action: "export", userId: "test")
    appState.eventLogger.logPrivacyAction(action: "delete_account", userId: "test")
  }

  // MARK: - Onboarding Events

  func testLogOnboardingStepComplete() {
    for step in 1...7 {
      appState.eventLogger.logOnboardingStepComplete(step: step, userId: "test")
    }
  }

  func testLogGoalSelect() {
    appState.eventLogger.logGoalSelect(goal: "lose_weight", userId: "test")
  }

  func testLogHabitSelect() {
    appState.eventLogger.logHabitSelect(habit: "log_meals", userId: "test")
  }

  // MARK: - Meal Analysis Events (F40)

  func testLogMealAnalysisStarted() {
    appState.eventLogger.logMealAnalysisStarted(inputType: "photo", userId: "test")
    appState.eventLogger.logMealAnalysisStarted(inputType: "voice", userId: "test")
  }

  func testLogMealAnalysisProgress() {
    appState.eventLogger.logMealAnalysisProgress(stage: "vlm_start", progress: 25, userId: "test")
    appState.eventLogger.logMealAnalysisProgress(
      stage: "search_complete", progress: 75, userId: "test")
  }

  func testLogMealAnalysisComplete() {
    appState.eventLogger.logMealAnalysisComplete(
      analysisId: "analysis_123", dishCount: 3, userId: "test")
  }

  func testLogMealAnalysisError() {
    appState.eventLogger.logMealAnalysisError(error: "timeout", userId: "test")
  }

  func testLogVoiceTranscriptReceived() {
    appState.eventLogger.logVoiceTranscriptReceived(wordCount: 5, userId: "test")
  }

  // MARK: - Push Notification Events (F41)

  func testLogPushPermissionRequested() {
    appState.eventLogger.logPushPermissionRequested(userId: "test")
  }

  func testLogPushPermissionResult() {
    appState.eventLogger.logPushPermissionResult(granted: true, userId: "test")
    appState.eventLogger.logPushPermissionResult(granted: false, userId: "test")
  }

  func testLogPushNotificationReceived() {
    appState.eventLogger.logPushNotificationReceived(category: "meal_reminder", userId: "test")
  }

  func testLogPushNotificationTapped() {
    appState.eventLogger.logPushNotificationTapped(
      category: "meal_reminder", actionId: "log_meal", userId: "test")
    appState.eventLogger.logPushNotificationTapped(
      category: "habit_check_in", actionId: nil, userId: "test")
  }

  // MARK: - App Lifecycle Events (T181)

  func testLogAppRestore() {
    appState.eventLogger.logAppRestore(userId: "test")
  }

  func testLogAppTerminate() {
    appState.eventLogger.logAppTerminate(userId: "test")
  }

  // MARK: - EventEnvelope Structure

  func testEventEnvelopeHasRequestId() {
    let event = EventEnvelope(
      userId: "test",
      eventType: "screen_view",
      normalizedEvent: ["screen": .string("home")]
    )
    XCTAssertFalse(event.requestId.isEmpty)
    XCTAssertEqual(event.userId, "test")
    XCTAssertEqual(event.eventType, "screen_view")
  }

  func testEventEnvelopeEncoding() throws {
    let event = EventEnvelope(
      userId: "test",
      eventType: "habit_check",
      normalizedEvent: [
        "habit_id": .string("H1"),
        "completed": .bool(true)
      ]
    )
    let encoder = JSONEncoder()
    encoder.keyEncodingStrategy = .convertToSnakeCase
    let data = try encoder.encode(event)
    let json = String(data: data, encoding: .utf8)!

    XCTAssertTrue(json.contains("\"event_type\":\"habit_check\""))
    XCTAssertTrue(json.contains("\"user_id\":\"test\""))
  }
}
