import SwiftUI

/// Home screen — 3-layer structure per v3.0 SSOT.
///
/// Layer 1: Greeting + Status Bar (always visible)
/// Layer 2: Today's Focus Card (dynamic single-card)
/// Layer 3: Bottom Tab Bar (handled by MainTabView)
struct HomeView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel: HomeViewModel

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
                    // Layer 1: Greeting
                    if let greeting = state.greeting {
                        GreetingSection(greeting: greeting)
                    }

                    // Bookend (Morning Outlook / Evening Review)
                    if let bookend = state.bookend, bookend.type != "none" {
                        BookendCard(bookend: bookend)
                    }

                    // Layer 2: Today's Focus Card
                    if let focusCard = state.todayFocusCard {
                        FocusCardView(card: focusCard)
                    }

                    // Identity Reinforcement
                    if let identity = state.identityReinforcement {
                        IdentityReinforcementView(identity: identity)
                    }

                    // Active Habits
                    if let habits = state.activeHabits, !habits.isEmpty {
                        ActiveHabitsSection(habits: habits)
                    }

                    // Rewards Wallet
                    if let wallet = state.rewards {
                        RewardsWalletView(wallet: wallet)
                    }

                    // Proactive Suggestion
                    if let suggestion = state.proactiveSuggestion {
                        ProactiveSuggestionView(suggestion: suggestion)
                    }

                    // Evidence Hint
                    if let evidence = state.evidence,
                       evidence.displayLayer == "hint" {
                        EvidenceHintView(evidence: evidence)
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
        .task {
            await viewModel.loadInitial(appState: appState)
            viewModel.checkCelebrationTrigger()
        }
        .overlay {
            if let celebration = viewModel.activeCelebration {
                CelebrationView(
                    tier: celebration.tier,
                    message: celebration.message,
                    onDismiss: { viewModel.dismissCelebration() }
                )
            }
        }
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
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct ActiveHabitsSection: View {
    let habits: [ActiveHabit]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Today's Habits")
                .font(.headline)
            ForEach(habits) { habit in
                HabitRow(habit: habit)
            }
        }
    }
}

private struct HabitRow: View {
    let habit: ActiveHabit

    var body: some View {
        HStack {
            Image(systemName: habit.completedToday == true ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(habit.completedToday == true ? .green : .secondary)
            VStack(alignment: .leading) {
                Text(habit.title ?? habit.habitId)
                    .font(.subheadline)
                if let desc = habit.description {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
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
    let evidence: Evidence

    var body: some View {
        if let hint = evidence.hintText {
            Button {
                HapticManager.evidenceTap()
            } label: {
                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
