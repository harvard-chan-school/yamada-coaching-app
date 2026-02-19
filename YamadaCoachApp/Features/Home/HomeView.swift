import SwiftUI

/// Home screen — 3-layer structure per v3.0 SSOT.
///
/// Layer 1: Greeting + Status Bar (always visible)
/// Layer 2: Today's Focus Card (dynamic single-card)
/// Layer 3: Bottom Tab Bar (handled by MainTabView)
struct HomeView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel: HomeViewModel
    @State private var habitsViewModel = ActiveHabitsViewModel()
    @State private var evidenceViewModel = EvidenceHintViewModel()
    @State private var trustViewModel = TrustCalibrationViewModel()
    @State private var showScienceLibrary = false
    @State private var scienceLibrarySourceId: String?

    init(viewModel: HomeViewModel = HomeViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if viewModel.homeState == nil && viewModel.isLoading {
                    // Skeleton loading state
                    HomeSkeletonView()
                } else if let state = viewModel.homeState {
                    // Stale data indicator (§4.2)
                    if viewModel.isStaleData {
                        HStack(spacing: 4) {
                            ProgressView()
                                .scaleEffect(0.7)
                            Text("Updating...")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    // Layer 1: Greeting + Status Bar (§4.3)
                    if let greeting = state.greeting {
                        GreetingSection(greeting: greeting)
                    }
                    StatusBarView(
                        streakDays: state.streakDays,
                        consistencyRate: state.consistencyRate,
                        mealsLogged: state.mealsLogged,
                        mealsTarget: state.mealsTarget,
                        weeklyTrend: state.weeklyTrend
                    )

                    // Bookend (Morning Outlook / Evening Review, §4.3)
                    // Client-side time filtering via shouldShowBookend() (T121)
                    if let bookend = state.bookend, viewModel.shouldShowBookend(bookend) {
                        BookendCard(bookend: bookend)
                    }

                    // Layer 2: Today's Focus Card(s) — swipeable when multiple (§4.4)
                    let allCards = resolveFocusCards(from: state)
                    if allCards.count > 1 {
                        TabView {
                            ForEach(Array(allCards.enumerated()), id: \.offset) { _, card in
                                let confidenceCard = trustViewModel.applyConfidencePrefix(to: card)
                                FocusCardView(card: confidenceCard) { action in
                                    appState.eventLogger.logFocusCardAction(
                                        cardType: card.cardType ?? "unknown",
                                        eventType: action.eventType ?? "unknown",
                                        userId: appState.apiConfiguration.userId
                                    )
                                }
                                .padding(.horizontal, 4)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .automatic))
                        .frame(minHeight: 160)
                    } else if let focusCard = allCards.first {
                        let confidenceCard = trustViewModel.applyConfidencePrefix(to: focusCard)
                        FocusCardView(card: confidenceCard) { action in
                            appState.eventLogger.logFocusCardAction(
                                cardType: focusCard.cardType ?? "unknown",
                                eventType: action.eventType ?? "unknown",
                                userId: appState.apiConfiguration.userId
                            )
                        }
                    }

                    // Identity Reinforcement
                    if let identity = state.identityReinforcement {
                        IdentityReinforcementView(identity: identity)
                    }

                    // Active Habits
                    if !habitsViewModel.habits.isEmpty {
                        ActiveHabitsSection(
                            viewModel: habitsViewModel,
                            appState: appState
                        )
                    }

                    // Rewards Wallet (hide when empty)
                    if let wallet = state.rewards, wallet.hasContent {
                        RewardsWalletView(wallet: wallet)
                    }

                    // Proactive Suggestion (with confidence prefix from Trust Calibration)
                    // Filter out empty suggestions (type == "none" means no suggestion)
                    if let suggestion = state.proactiveSuggestion,
                       suggestion.type != "none",
                       suggestion.text != nil {
                        let confidenceSuggestion = trustViewModel.applyConfidencePrefix(to: suggestion)
                        ProactiveSuggestionView(
                            suggestion: confidenceSuggestion,
                            trustStage: trustViewModel.currentStage,
                            onAct: {
                                appState.eventLogger.logProactiveSuggestionActed(
                                    type: suggestion.type ?? "unknown",
                                    userId: appState.apiConfiguration.userId
                                )
                            },
                            onDismiss: {
                                appState.eventLogger.logProactiveSuggestionDismissed(
                                    type: suggestion.type ?? "unknown",
                                    userId: appState.apiConfiguration.userId
                                )
                            }
                        )
                    }

                    // Evidence Hint (Layer 1 → Layer 2 → Layer 3)
                    if evidenceViewModel.shouldShowHint {
                        EvidenceHintView(viewModel: evidenceViewModel) { sourceId in
                            scienceLibrarySourceId = sourceId
                            showScienceLibrary = true
                        }
                    }
                }

                // Error state
                if let error = viewModel.error, viewModel.homeState == nil {
                    ContentUnavailableView(
                        "Unable to load",
                        systemImage: "wifi.exclamationmark",
                        description: Text(error)
                    )
                }
            }
            .padding()
        }
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    appState.showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .refreshable {
            await viewModel.refresh(appState: appState)
        }
        .onAppear {
            // 同期読み込み: preloaded state があれば即座に表示
            habitsViewModel.loadHabits(from: viewModel.homeState)
            evidenceViewModel.loadEvidence(from: viewModel.homeState)
            // Session-scoped hint counter reset (§10D.2)
            evidenceViewModel.resetSessionCount()
            appState.eventLogger.logScreenView("home", userId: appState.apiConfiguration.userId)
        }
        .task {
            await viewModel.loadInitial(appState: appState)
            habitsViewModel.loadHabits(from: viewModel.homeState)
            evidenceViewModel.loadEvidence(from: viewModel.homeState)
            trustViewModel.updateStage(from: viewModel.homeState?.trustStage)
            viewModel.checkCelebrationTrigger()
        }
        .onChange(of: viewModel.homeState?.activeHabits?.count) {
            habitsViewModel.loadHabits(from: viewModel.homeState)
            evidenceViewModel.loadEvidence(from: viewModel.homeState)
        }
        // Evidence Layer 2: inline accordion (§10D.2, no modal)
        // Sheet removed — expansion is inline via EvidenceHintView
        .overlay {
            if let celebration = viewModel.activeCelebration {
                CelebrationView(
                    tier: celebration.tier,
                    message: celebration.message,
                    onDismiss: { viewModel.dismissCelebration() }
                )
                .onAppear {
                    appState.eventLogger.logCelebrationView(
                        tier: celebration.tier == .grand ? "grand" : "warm",
                        userId: appState.apiConfiguration.userId
                    )
                }
            }
        }
        .sheet(isPresented: $showScienceLibrary) {
            NavigationStack {
                ScienceLibraryView(initialSourceId: scienceLibrarySourceId)
                    .environment(appState)
            }
        }
    }

    /// Resolves focus cards: prefers array from backend, falls back to single card.
    /// Includes recovery fallback card when streak is broken (§14.2).
    private func resolveFocusCards(from state: HomeState) -> [FocusCard] {
        var cards: [FocusCard] = []
        if let backendCards = state.focusCards, !backendCards.isEmpty {
            cards = backendCards
        } else if let card = state.todayFocusCard {
            cards = [card]
        }

        // Add recovery fallback if needed and not already present
        if let recoveryCard = viewModel.recoveryFallbackCard() {
            cards.insert(recoveryCard, at: 0)
        }

        // Add Coach Feedback Card from recent meal confirmation (§4.4/§6.1)
        if let feedback = appState.lastMealFeedback,
           Date().timeIntervalSince(feedback.timestamp) < 3600 {
            let feedbackContent: [String: AnyCodable] = [
                "text": .string(feedback.praiseMessage),
                "dish_names": .string(feedback.dishNames.joined(separator: ", ")),
            ]
            let feedbackCard = FocusCard(
                cardType: "coach_feedback",
                priority: 90,
                content: feedbackContent,
                actions: nil
            )
            cards.insert(feedbackCard, at: 0)
        }

        return cards
    }
}

// MARK: - Sub-views

private struct GreetingSection: View {
    let greeting: Greeting

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting.text ?? "Welcome back")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Status Bar — 3 at-a-glance indicators below greeting (§4.3).
/// Shows consistency rate (Compassionate Streak §7.4), meals logged, and weekly trend.
private struct StatusBarView: View {
    let streakDays: Int?
    let consistencyRate: Double?
    let mealsLogged: Int?
    let mealsTarget: Int?
    let weeklyTrend: String?

    var body: some View {
        HStack(spacing: 16) {
            // Consistency indicator (§7.4 Compassionate Streak)
            if let rate = consistencyRate {
                StatusPill(
                    icon: "flame.fill",
                    iconColor: .orange,
                    text: "\(Int(rate * 100))% consistent"
                )
            } else if let streak = streakDays, streak > 0 {
                // Fallback to raw streak if consistency rate not available
                StatusPill(
                    icon: "flame.fill",
                    iconColor: .orange,
                    text: "Day \(streak)"
                )
            }

            // Meals logged progress
            if let logged = mealsLogged, let target = mealsTarget, target > 0 {
                StatusPill(
                    icon: "fork.knife",
                    iconColor: .green,
                    text: "\(logged)/\(target) meals"
                )
            }

            // Weekly trend
            if let trend = weeklyTrend {
                StatusPill(
                    icon: trendIcon(for: trend),
                    iconColor: trendColor(for: trend),
                    text: trendLabel(for: trend)
                )
            }

            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }

    private func trendIcon(for trend: String) -> String {
        switch trend {
        case "improving": return "arrow.up.right"
        case "stable": return "arrow.right"
        case "declining": return "arrow.down.right"
        default: return "minus"
        }
    }

    private func trendColor(for trend: String) -> Color {
        switch trend {
        case "improving": return .green
        case "stable": return .blue
        case "declining": return .orange
        default: return .secondary
        }
    }

    private func trendLabel(for trend: String) -> String {
        switch trend {
        case "improving": return "Improving"
        case "stable": return "Stable"
        case "declining": return "Needs a nudge"
        default: return trend.capitalized
        }
    }

    private var accessibilityDescription: String {
        var parts: [String] = []
        if let rate = consistencyRate {
            parts.append("\(Int(rate * 100)) percent consistent")
        } else if let streak = streakDays, streak > 0 {
            parts.append("Day \(streak) streak")
        }
        if let logged = mealsLogged, let target = mealsTarget {
            parts.append("\(logged) of \(target) meals logged")
        }
        if let trend = weeklyTrend {
            parts.append("Weekly trend: \(trendLabel(for: trend))")
        }
        return parts.joined(separator: ", ")
    }
}

private struct StatusPill: View {
    let icon: String
    let iconColor: Color
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(iconColor)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.systemGray6), in: Capsule())
    }
}

private struct BookendCard: View {
    let bookend: Bookend

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let highlight = bookend.highlightText {
                Text(highlight)
                    .font(.subheadline)
            }
            if let focus = bookend.focusText {
                Text(focus)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            // Tomorrow's tip (§4.3 Evening Review)
            if let tip = bookend.tomorrowTip {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                    Text(tip)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct ActiveHabitsSection: View {
    let viewModel: ActiveHabitsViewModel
    let appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today's Habits")
                    .font(.headline)
                Spacer()
                Text("\(viewModel.completedCount)/\(viewModel.habits.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Compassionate skip budget (§7.4)
            if viewModel.skipsRemaining > 0 {
                Text("\(viewModel.skipsRemaining) rest days available this week")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            ForEach(viewModel.habits) { habit in
                HabitRow(
                    habit: habit,
                    isCompleting: viewModel.isCompleting(habit.habitId),
                    canSkip: viewModel.skipsRemaining > 0
                        && habit.completedToday != true
                        && habit.status != "skipped",
                    onToggle: {
                        Task {
                            await viewModel.toggleHabitCompletion(
                                habitId: habit.habitId,
                                appState: appState
                            )
                        }
                    },
                    onSkip: {
                        Task {
                            await viewModel.skipHabit(
                                habitId: habit.habitId,
                                appState: appState
                            )
                        }
                    }
                )
            }

            // Inline celebration message (§4.4)
            if let celebration = viewModel.celebrationMessage {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text(celebration)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
                .onAppear {
                    Task {
                        try? await Task.sleep(for: .seconds(3))
                        withAnimation { viewModel.clearCelebration() }
                    }
                }
            }

            if let error = viewModel.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

private struct HabitRow: View {
    let habit: ActiveHabit
    let isCompleting: Bool
    let canSkip: Bool
    let onToggle: () -> Void
    let onSkip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var checkScale: CGFloat = 1.0

    private var isSkipped: Bool { habit.status == "skipped" }

    var body: some View {
        HStack {
            Button(action: onToggle) {
                HStack {
                    if isCompleting {
                        ProgressView()
                            .frame(width: 22, height: 22)
                    } else if isSkipped {
                        Image(systemName: "moon.zzz.fill")
                            .foregroundStyle(.orange.opacity(0.6))
                            .font(.title3)
                    } else {
                        Image(systemName: habit.completedToday == true ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(habit.completedToday == true ? .green : .secondary)
                            .font(.title3)
                            .scaleEffect(checkScale)
                    }
                    VStack(alignment: .leading) {
                        Text(habit.title ?? habit.habitId)
                            .font(.subheadline)
                            .strikethrough(habit.completedToday == true, color: .secondary)
                        if isSkipped {
                            Text("Rest day — and that's OK")
                                .font(.caption)
                                .foregroundStyle(.orange.opacity(0.7))
                        } else if let desc = habit.description {
                            Text(desc)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if let progress = habit.progress,
                       let current = progress.current,
                       let target = progress.target {
                        Text("\(current)/\(target)")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isSkipped)

            // Skip button (§7.4: "Rest is part of the process")
            if canSkip {
                Button(action: onSkip) {
                    Image(systemName: "moon.zzz")
                        .font(.caption)
                        .foregroundStyle(.orange.opacity(0.6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Skip habit, mark as rest day")
            }
        }
        .frame(minHeight: YamadaTheme.minTouchTarget)
        .onChange(of: habit.completedToday) {
            if habit.completedToday == true {
                HapticManager.subtleNod()
                if !reduceMotion {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                        checkScale = 1.3
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5).delay(0.15)) {
                        checkScale = 1.0
                    }
                }
            }
        }
    }
}

private struct HomeSkeletonView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Greeting skeleton
            SkeletonView(width: 260, height: 24)
            // Bookend skeleton
            SkeletonCard()
            // Focus card skeleton
            SkeletonCard()
            // Habits skeleton
            VStack(alignment: .leading, spacing: 8) {
                SkeletonView(width: 140, height: 18)
                ForEach(0..<3, id: \.self) { _ in
                    HStack {
                        SkeletonView(width: 24, height: 24)
                        VStack(alignment: .leading, spacing: 4) {
                            SkeletonView(width: 180, height: 14)
                            SkeletonView(width: 220, height: 12)
                        }
                    }
                }
            }
        }
    }
}

private struct EvidenceHintView: View {
    let viewModel: EvidenceHintViewModel
    var onExploreMore: ((String?) -> Void)?

    var body: some View {
        if let hint = viewModel.hintText {
            VStack(alignment: .leading, spacing: 0) {
                // Layer 1: Hint (always visible)
                Button {
                    viewModel.toggleInlineExpansion()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "info.circle")
                            .font(.caption2)
                        Text(hint)
                            .font(.caption2)
                        Spacer()
                        Image(systemName: viewModel.isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
                .onAppear {
                    viewModel.recordHintShown()
                }

                // Layer 2: Inline accordion (§10D.2)
                if viewModel.isExpanded, let source = viewModel.selectedSource {
                    EvidenceCardView(source: source) {
                        viewModel.collapseInline()
                    } onExploreMore: { sourceId in
                        onExploreMore?(sourceId)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }
}
