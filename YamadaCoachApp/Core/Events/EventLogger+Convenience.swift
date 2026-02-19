import Foundation

/// Convenience methods for logging common app events.
///
/// Each method creates a properly-typed EventEnvelope and enqueues it.
extension EventLogger {

    // MARK: - Screen Views

    func logScreenView(_ screen: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "screen_view",
            normalizedEvent: ["screen": .string(screen)]
        ))
    }

    // MARK: - Home Events

    func logCardTap(cardType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "card_tap",
            normalizedEvent: ["card_type": .string(cardType)]
        ))
    }

    func logFocusCardAction(cardType: String, eventType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "focus_card_action",
            normalizedEvent: [
                "card_type": .string(cardType),
                "event_type": .string(eventType),
            ]
        ))
    }

    func logProactiveSuggestionActed(type: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "proactive_suggestion_acted",
            normalizedEvent: ["type": .string(type)]
        ))
    }

    func logProactiveSuggestionDismissed(type: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "proactive_suggestion_dismissed",
            normalizedEvent: ["type": .string(type)]
        ))
    }

    func logHabitCheck(habitId: String, completed: Bool, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "habit_check",
            normalizedEvent: [
                "habit_id": .string(habitId),
                "completed": .bool(completed),
            ]
        ))
    }

    func logHabitSkipDayUsed(habitId: String, skipDaysRemaining: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "habit_skip_day_used",
            normalizedEvent: [
                "habit_id": .string(habitId),
                "skip_days_remaining": .int(skipDaysRemaining),
            ]
        ))
    }

    func logStreakGracePeriodActivated(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "streak_grace_period_activated",
            normalizedEvent: [:]
        ))
    }

    func logStreakEarnBackCompleted(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "streak_earn_back_completed",
            normalizedEvent: [:]
        ))
    }

    func logCelebrationView(tier: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "celebration_view",
            normalizedEvent: ["tier": .string(tier)]
        ))
    }

    func logEvidenceHintTap(sourceId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "evidence_hint_tap",
            normalizedEvent: ["source_id": .string(sourceId)]
        ))
    }

    // MARK: - Chat Events

    func logMessageSent(messageType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "message_sent",
            normalizedEvent: ["message_type": .string(messageType)]
        ))
    }

    func logQuickReplyTap(value: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "quick_reply_tap",
            normalizedEvent: ["value": .string(value)]
        ))
    }

    func logEvidenceCardOpen(sourceId: String?, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "evidence_card_open",
            normalizedEvent: ["source_id": .string(sourceId ?? "unknown")]
        ))
    }

    /// Logs evidence card view duration for KPI tracking (§10D.4).
    func logEvidenceCardViewed(sourceId: String?, durationMs: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "evidence_card_viewed",
            normalizedEvent: [
                "source_id": .string(sourceId ?? "unknown"),
                "duration_ms": .int(durationMs),
            ]
        ))
    }

    func logChatFeedback(messageId: String, rating: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "chat_feedback",
            normalizedEvent: [
                "message_id": .string(messageId),
                "rating": .int(rating),
            ]
        ))
    }

    // MARK: - MealLog Events

    func logPhotoTaken(source: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "photo_taken",
            normalizedEvent: ["source": .string(source)]
        ))
    }

    func logVoiceStart(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "voice_start"
        ))
    }

    func logSearchQuery(query: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "search_query",
            normalizedEvent: ["query": .string(query)]
        ))
    }

    func logMealConfirmed(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_confirmed"
        ))
    }

    /// T145: Praise First Rate KPI tracking (§11.3)
    func logPraiseShown(praiseContent: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "praise_shown",
            normalizedEvent: ["praise_content": .string(praiseContent)]
        ))
    }

    // MARK: - Meal Analysis Events (F40)

    func logMealLogStarted(inputType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_log_started",
            normalizedEvent: ["input_type": .string(inputType)]
        ))
    }

    func logMealLogCompleted(durationMs: Int?, userId: String) {
        var event: [String: AnyCodable] = [:]
        if let ms = durationMs { event["duration_ms"] = .int(ms) }
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_log_completed",
            normalizedEvent: event.isEmpty ? nil : event
        ))
    }

    func logMealAnalysisStarted(inputType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_analysis_started",
            normalizedEvent: ["input_type": .string(inputType)]
        ))
    }

    func logMealAnalysisProgress(stage: String, progress: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_analysis_progress",
            normalizedEvent: [
                "stage": .string(stage),
                "progress": .int(progress),
            ]
        ))
    }

    func logMealAnalysisComplete(analysisId: String, dishCount: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_analysis_complete",
            normalizedEvent: [
                "analysis_id": .string(analysisId),
                "dish_count": .int(dishCount),
            ]
        ))
    }

    func logMealAnalysisError(error: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "meal_analysis_error",
            normalizedEvent: ["error": .string(error)]
        ))
    }

    func logVoiceTranscriptReceived(wordCount: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "voice_transcript_received",
            normalizedEvent: ["word_count": .int(wordCount)]
        ))
    }

    // MARK: - Push Notification Events (F41)

    func logPushPermissionRequested(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "push_permission_requested"
        ))
    }

    func logPushPermissionResult(granted: Bool, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "push_permission_result",
            normalizedEvent: ["granted": .bool(granted)]
        ))
    }

    func logPushNotificationReceived(category: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "push_notification_received",
            normalizedEvent: ["category": .string(category)]
        ))
    }

    func logPushNotificationTapped(category: String, actionId: String?, userId: String) {
        var data: [String: AnyCodable] = ["category": .string(category)]
        if let actionId {
            data["action_id"] = .string(actionId)
        }
        log(event: EventEnvelope(
            userId: userId,
            eventType: "push_notification_tapped",
            normalizedEvent: data
        ))
    }

    // MARK: - Journey Events

    func logTabSwitch(tab: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "tab_switch",
            normalizedEvent: ["tab": .string(tab)]
        ))
    }

    func logChapterView(chapterId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "chapter_view",
            normalizedEvent: ["chapter_id": .string(chapterId)]
        ))
    }

    func logMilestoneTap(milestoneId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "milestone_tap",
            normalizedEvent: ["milestone_id": .string(milestoneId)]
        ))
    }

    // MARK: - Settings Events

    func logMemoryView(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "memory_view"
        ))
    }

    func logMemoryEdit(memoryId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "memory_edit",
            normalizedEvent: ["memory_id": .string(memoryId)]
        ))
    }

    func logMemoryDelete(memoryId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "memory_delete",
            normalizedEvent: ["memory_id": .string(memoryId)]
        ))
    }

    func logCoachingStyleChanged(style: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "coaching_style_changed",
            normalizedEvent: ["style": .string(style)]
        ))
    }

    func logNotificationToggle(setting: String, enabled: Bool, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "notification_toggle",
            normalizedEvent: [
                "setting": .string(setting),
                "enabled": .bool(enabled),
            ]
        ))
    }

    func logPrivacyAction(action: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "privacy_action",
            normalizedEvent: ["action": .string(action)]
        ))
    }

    // MARK: - Onboarding Events

    func logOnboardingStepComplete(step: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "onboarding_step_complete",
            normalizedEvent: ["step": .int(step)]
        ))
    }

    func logGoalSelect(goal: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "goal_select",
            normalizedEvent: ["goal": .string(goal)]
        ))
    }

    func logHabitSelect(habit: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "habit_select",
            normalizedEvent: ["habit": .string(habit)]
        ))
    }

    func logOnboardingCompleted(durationMs: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "onboarding_completed",
            normalizedEvent: ["duration_ms": .int(durationMs)]
        ))
    }

    // MARK: - App Lifecycle Events (T123)

    func logAppOpen(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "app_open"
        ))
    }

    func logAppBackground(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "app_background"
        ))
    }

    func logSessionStart(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "session_start"
        ))
    }

    func logSessionEnd(durationSeconds: Int, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "session_end",
            normalizedEvent: ["duration_seconds": .int(durationSeconds)]
        ))
    }

    // MARK: - Navigation Events (T123)

    func logDeepLinkOpened(destination: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "deep_link_opened",
            normalizedEvent: ["destination": .string(destination)]
        ))
    }

    func logBottomTabTap(tab: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "bottom_tab_tap",
            normalizedEvent: ["tab": .string(tab)]
        ))
    }

    // MARK: - FocusCard Evidence Events (T123)

    func logWhyThisTap(cardType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "why_this_tap",
            normalizedEvent: ["card_type": .string(cardType)]
        ))
    }

    func logEvidenceLayerOpen(layer: Int, sourceId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "evidence_layer_open",
            normalizedEvent: [
                "layer": .int(layer),
                "source_id": .string(sourceId),
            ]
        ))
    }

    // MARK: - Bookend Events (T123)

    func logBookendView(bookendType: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "bookend_view",
            normalizedEvent: ["bookend_type": .string(bookendType)]
        ))
    }

    // MARK: - Journey Events (T123)

    func logMilestoneView(milestoneId: String, milestoneType: String?, userId: String) {
        var data: [String: AnyCodable] = ["milestone_id": .string(milestoneId)]
        if let type = milestoneType {
            data["milestone_type"] = .string(type)
        }
        log(event: EventEnvelope(
            userId: userId,
            eventType: "milestone_view",
            normalizedEvent: data
        ))
    }

    func logSkillView(skillId: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "skill_view",
            normalizedEvent: ["skill_id": .string(skillId)]
        ))
    }

    func logStoryChapterExpand(chapterId: String, chapterType: String?, userId: String) {
        var data: [String: AnyCodable] = ["chapter_id": .string(chapterId)]
        if let type = chapterType {
            data["chapter_type"] = .string(type)
        }
        log(event: EventEnvelope(
            userId: userId,
            eventType: "story_chapter_expand",
            normalizedEvent: data
        ))
    }

    // MARK: - Recovery Events (T123)

    func logRecoveryCardView(userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "recovery_card_view"
        ))
    }

    func logRecoveryActionTaken(action: String, userId: String) {
        log(event: EventEnvelope(
            userId: userId,
            eventType: "recovery_action_taken",
            normalizedEvent: ["action": .string(action)]
        ))
    }

    // MARK: - Reward Events (T123)

    func logRewardClaimed(rewardId: String, coins: Int?, userId: String) {
        var data: [String: AnyCodable] = ["reward_id": .string(rewardId)]
        if let coins { data["coins"] = .int(coins) }
        log(event: EventEnvelope(
            userId: userId,
            eventType: "reward_claimed",
            normalizedEvent: data
        ))
    }

    func logBadgeEarned(badgeId: String, badgeName: String?, userId: String) {
        var data: [String: AnyCodable] = ["badge_id": .string(badgeId)]
        if let name = badgeName { data["badge_name"] = .string(name) }
        log(event: EventEnvelope(
            userId: userId,
            eventType: "badge_earned",
            normalizedEvent: data
        ))
    }
}
