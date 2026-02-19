import SwiftUI

/// 7-step onboarding flow (≤5 minutes total).
///
/// Per SSOT §2:
/// 1. Welcome (10s) → 2. Quick Profile (60s) → 3. Goal Setting (30s) →
/// 4. AI Coach Intro (20s) → 5. First Meal Log (90s) → 6. First Habit (30s) →
/// 7. Notification Permission (15s)
struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = OnboardingViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            ProgressView(value: viewModel.progressFraction)
                .tint(.accentColor)
                .padding(.horizontal)
                .padding(.top, YamadaTheme.Spacing.sm)
                .accessibilityLabel("Onboarding progress")
                .accessibilityValue("\(Int(viewModel.progressFraction * 100)) percent")

            Text("Step \(viewModel.currentStep) of \(viewModel.totalSteps)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
                .accessibilityLabel("Step \(viewModel.currentStep) of \(viewModel.totalSteps)")

            // Step content
            ScrollView {
                switch viewModel.currentStep {
                case 1: WelcomeStep()
                case 2: QuickProfileStep(viewModel: viewModel)
                case 3: GoalSettingStep(viewModel: viewModel)
                case 4: AICoachIntroStep()
                case 5: FirstMealLogStep(viewModel: viewModel, appState: appState)
                case 6: FirstHabitStep(viewModel: viewModel)
                case 7: NotificationPermissionStep()
                default: EmptyView()
                }
            }

            // SLA timeout notice (§3.2: graceful fallback when onboarding exceeds 5 min)
            if viewModel.isSLAExpired {
                HStack(spacing: 8) {
                    Image(systemName: "clock.badge.exclamationmark")
                        .foregroundStyle(.orange)
                    Text("Taking longer than expected? No worries — you can finish setup later in Settings.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(YamadaTheme.Spacing.sm)
                .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
            }

            // Error display
            if let error = viewModel.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
            }

            // Navigation buttons
            HStack(spacing: YamadaTheme.Spacing.md) {
                if viewModel.currentStep > 1 {
                    Button {
                        withAnimation { viewModel.goBack() }
                    } label: {
                        Text("Back")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                    .disabled(viewModel.isSubmitting)
                }

                Button {
                    Task {
                        let completed = await viewModel.advance(appState: appState)
                        if completed {
                            appState.showOnboarding = false
                        }
                    }
                } label: {
                    if viewModel.isSubmitting {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text(viewModel.continueButtonTitle)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(minHeight: YamadaTheme.minTouchTarget)
                .disabled(!viewModel.canContinue || viewModel.isSubmitting)
            }
            .padding(YamadaTheme.Spacing.screenPadding)
        }
        .fullScreenCover(isPresented: $viewModel.showOnboardingCamera, onDismiss: {
            guard let data = viewModel.onboardingCapturedImageData, !data.isEmpty else { return }
            Task {
                appState.eventLogger.logPhotoTaken(source: "onboarding_camera", userId: appState.apiConfiguration.userId)
                await viewModel.analyzeOnboardingMeal(data: data, appState: appState)
            }
        }) {
            CameraView(imageData: $viewModel.onboardingCapturedImageData)
                .ignoresSafeArea()
        }
    }
}

// MARK: - Onboarding Data Types

enum ActivityLevel: String, CaseIterable, Identifiable, Sendable {
    case sedentary, light, moderate, active, veryActive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sedentary: "Sedentary"
        case .light: "Lightly Active"
        case .moderate: "Moderately Active"
        case .active: "Active"
        case .veryActive: "Very Active"
        }
    }

    var description: String {
        switch self {
        case .sedentary: "Desk job, little exercise"
        case .light: "Light exercise 1-3 days/week"
        case .moderate: "Moderate exercise 3-5 days/week"
        case .active: "Hard exercise 6-7 days/week"
        case .veryActive: "Athlete or physical job"
        }
    }
}

enum OnboardingGoal: String, CaseIterable, Identifiable, Sendable {
    case loseWeight, eatHealthier, buildMuscle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .loseWeight: "Lose Weight"
        case .eatHealthier: "Eat Healthier"
        case .buildMuscle: "Build Muscle"
        }
    }

    var icon: String {
        switch self {
        case .loseWeight: "scalemass"
        case .eatHealthier: "leaf.fill"
        case .buildMuscle: "dumbbell.fill"
        }
    }

    var description: String {
        switch self {
        case .loseWeight: "Reach a healthier weight at your own pace"
        case .eatHealthier: "Build balanced eating habits that last"
        case .buildMuscle: "Optimize nutrition for strength and growth"
        }
    }
}

// MARK: - Step 1: Welcome

private struct WelcomeStep: View {
    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Spacer().frame(height: 40)

            Image(systemName: "heart.fill")
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(.pink)

            Text("Welcome to\nYamada Coach")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text("Your personal AI health coach,\nbacked by science")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }
}

// MARK: - Step 2: Quick Profile

private struct QuickProfileStep: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: YamadaTheme.Spacing.lg) {
            Text("Tell us about yourself")
                .font(.title2.bold())

            Text("This helps personalize your experience")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: YamadaTheme.Spacing.md) {
                ValidatedProfileField(
                    title: "Name",
                    text: $viewModel.name,
                    placeholder: "Your name",
                    keyboard: .default,
                    error: viewModel.validationError(for: "name"),
                    hint: "So your coach can address you personally"
                )
                ValidatedProfileField(
                    title: "Age",
                    text: $viewModel.age,
                    placeholder: "25",
                    keyboard: .numberPad,
                    error: viewModel.validationError(for: "age"),
                    hint: "Helps calculate your daily calorie needs"
                )
                ValidatedProfileField(
                    title: "Height (cm)",
                    text: $viewModel.heightCm,
                    placeholder: "170",
                    keyboard: .decimalPad,
                    error: viewModel.validationError(for: "heightCm"),
                    hint: "Used with weight to estimate your metabolism"
                )
                ValidatedProfileField(
                    title: "Weight (lbs)",
                    text: $viewModel.weightLbs,
                    placeholder: "150",
                    keyboard: .decimalPad,
                    error: viewModel.validationError(for: "weightLbs"),
                    hint: "Helps set a safe, personalized pace"
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("Activity Level")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("Adjusts your daily energy target")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Picker("Activity", selection: $viewModel.activityLevel) {
                        ForEach(ActivityLevel.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }
                    .pickerStyle(.menu)
                    Text(viewModel.activityLevel.description)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }
}

private struct ValidatedProfileField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    let keyboard: UIKeyboardType
    let error: String?
    var hint: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            if let hint {
                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .textFieldStyle(.roundedBorder)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(error != nil ? Color.red : .clear, lineWidth: 1)
                )
            if let error {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - Step 3: Goal Setting

private struct GoalSettingStep: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Text("What's your goal?")
                .font(.title2.bold())

            Text("You can always change this later")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: YamadaTheme.Spacing.sm) {
                ForEach(OnboardingGoal.allCases) { goal in
                    GoalOptionCard(
                        goal: goal,
                        isSelected: viewModel.goal == goal,
                        onTap: { viewModel.goal = goal }
                    )
                }
            }

            // 12-week prediction timeline (§3.2) — personalized based on user input
            GoalTimelineView(
                goal: viewModel.goal,
                currentWeight: Double(viewModel.weightLbs) ?? 0,
                goalWeight: nil
            )
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }
}

// MARK: - Goal Timeline (§3.2)

/// 12-week prediction timeline based on selected goal.
///
/// Per SSOT §3.2: Show a visual timeline of expected progress
/// with authority tags to build initial trust and drive conversion.
private struct GoalTimelineView: View {
    let goal: OnboardingGoal
    var currentWeight: Double = 0
    var goalWeight: Double?

    private struct Milestone: Identifiable {
        let week: Int
        let label: String
        var id: Int { week }
    }

    /// Personalized pace note based on user input (§3.3).
    private var paceNote: String? {
        guard goal == .loseWeight, currentWeight > 0 else { return nil }
        // Safe rate: 1-2 lbs/week → 12-24 lbs in 12 weeks
        let safeMin = currentWeight - 24
        let safeMax = currentWeight - 12
        guard safeMin > 0 else { return nil }
        return "At a safe pace of 1-2 lbs/week, you could reach \(Int(safeMax))-\(Int(safeMin)) lbs by week 12."
    }

    private var milestones: [Milestone] {
        switch goal {
        case .loseWeight:
            return [
                Milestone(week: 2, label: "First habits established"),
                Milestone(week: 4, label: "Consistent logging patterns"),
                Milestone(week: 8, label: "Noticeable progress"),
                Milestone(week: 12, label: "Sustainable habits formed"),
            ]
        case .eatHealthier:
            return [
                Milestone(week: 2, label: "Awareness of eating patterns"),
                Milestone(week: 4, label: "Regular balanced meals"),
                Milestone(week: 8, label: "Intuitive healthy choices"),
                Milestone(week: 12, label: "Lasting healthy habits"),
            ]
        case .buildMuscle:
            return [
                Milestone(week: 2, label: "Nutrition tracking started"),
                Milestone(week: 4, label: "Protein intake optimized"),
                Milestone(week: 8, label: "Visible strength gains"),
                Milestone(week: 12, label: "Sustained muscle growth"),
            ]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Your 12-week outlook")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            ForEach(milestones) { milestone in
                HStack(spacing: 10) {
                    Text("Week \(milestone.week)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 54, alignment: .leading)
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 6, height: 6)
                    Text(milestone.label)
                        .font(.caption)
                        .foregroundStyle(.primary)
                }
            }

            // Personalized pace (§3.3)
            if let pace = paceNote {
                Text(pace)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }

            // Authority tag (§3.2: evidence-backed with source attribution)
            HStack(spacing: 4) {
                Image(systemName: "book.fill")
                    .font(.caption2)
                Text("Based on habit formation research (Lally et al., 2010)")
                    .font(.caption2)
                EvidenceStrengthIndicator(level: "strong")
            }
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
    }
}

private struct GoalOptionCard: View {
    let goal: OnboardingGoal
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: YamadaTheme.Spacing.md) {
                Image(systemName: goal.icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(goal.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(YamadaTheme.Spacing.cardPadding)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
            .overlay(
                RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card)
                    .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .frame(minHeight: YamadaTheme.minTouchTarget)
        .accessibilityLabel("\(goal.title), \(goal.description)")
        .accessibilityHint(isSelected ? "Selected" : "Double tap to select this goal")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Step 4: AI Coach Intro

private struct AICoachIntroStep: View {
    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Spacer().frame(height: 20)

            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(.tint)

            Text("Meet Your AI Coach")
                .font(.title2.bold())

            VStack(alignment: .leading, spacing: YamadaTheme.Spacing.md) {
                CoachFeatureRow(icon: "brain", text: "Personalized guidance based on your goals")
                CoachFeatureRow(icon: "book.fill", text: "Evidence-based nutrition advice")
                CoachFeatureRow(icon: "heart.fill", text: "Supportive, never judgmental")
                CoachFeatureRow(icon: "lock.fill", text: "Your data stays private and secure")
            }

            Text("This is an AI assistant, not a medical professional. Always consult your doctor for medical advice.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.top, YamadaTheme.Spacing.sm)

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }
}

private struct CoachFeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            Text(text)
                .font(.subheadline)
        }
    }
}

// MARK: - Step 5: First Meal Log

private struct FirstMealLogStep: View {
    @Bindable var viewModel: OnboardingViewModel
    let appState: AppState

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Text("Log Your First Meal")
                .font(.title2.bold())

            if let praise = viewModel.firstMealPraise {
                // Success state — show praise
                VStack(spacing: YamadaTheme.Spacing.md) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.green)

                    Text(praise)
                        .font(.title3.bold())
                        .multilineTextAlignment(.center)

                    Text("You're all set — tap Continue to finish setup.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if viewModel.isSubmitting {
                // Analyzing state
                VStack(spacing: YamadaTheme.Spacing.md) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Analyzing your meal...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                // Input options
                Text("Don't worry about being perfect — just get started!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(spacing: YamadaTheme.Spacing.md) {
                    Button {
                        viewModel.showOnboardingCamera = true
                    } label: {
                        MealLogOptionRow(icon: "camera.fill", title: "Take a Photo", description: "Snap a pic, AI does the rest")
                    }
                    .buttonStyle(.plain)

                    MealLogOptionRow(icon: "mic.fill", title: "Use Your Voice", description: "Available from Log tab")
                    MealLogOptionRow(icon: "magnifyingglass", title: "Search", description: "Available from Log tab")
                }

                Text("You can skip this and log your first meal from the home screen.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }
}

private struct MealLogOptionRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: YamadaTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.opacity(0.1))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
    }
}

// MARK: - Step 6: First Habit

private struct FirstHabitStep: View {
    @Bindable var viewModel: OnboardingViewModel

    private let habits = [
        ("log_meals", "Log all meals for 3 days", "Take a photo after each meal", "camera.fill"),
        ("drink_water", "Drink water with breakfast", "Start your day hydrated", "drop.fill"),
        ("add_veggie", "Add a vegetable to one meal", "Any vegetable counts", "leaf.fill"),
    ]

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Text("Your First Habit")
                .font(.title2.bold())

            Text("Start small — one simple habit to build momentum")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: YamadaTheme.Spacing.sm) {
                ForEach(habits, id: \.0) { habit in
                    HabitOptionCard(
                        id: habit.0,
                        title: habit.1,
                        description: habit.2,
                        icon: habit.3,
                        isSelected: viewModel.firstHabit == habit.0,
                        onTap: { viewModel.firstHabit = habit.0 }
                    )
                }
            }

            // Implementation Intention (§3.6): When/Where/What structure (T140)
            if !viewModel.firstHabit.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your plan:")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .font(.caption)
                                .foregroundStyle(Color.accentColor)
                            Text("When I \(triggerText(for: viewModel.firstHabit))")
                                .font(.subheadline)
                        }
                        HStack(spacing: 6) {
                            Image(systemName: "location")
                                .font(.caption)
                                .foregroundStyle(Color.accentColor)
                            Text("At \(locationText(for: viewModel.firstHabit))")
                                .font(.subheadline)
                        }
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.right.circle")
                                .font(.caption)
                                .foregroundStyle(Color.accentColor)
                            Text("I will \(actionText(for: viewModel.firstHabit))")
                                .font(.subheadline)
                        }
                    }
                }
                .padding(YamadaTheme.Spacing.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.accentColor.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
            }

            Text("Your coach will check in to see how it's going!")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }

    private func triggerText(for habit: String) -> String {
        switch habit {
        case "log_meals": "sit down for a meal"
        case "drink_water": "wake up in the morning"
        case "add_veggie": "prepare lunch or dinner"
        default: "notice my cue"
        }
    }

    private func locationText(for habit: String) -> String {
        switch habit {
        case "log_meals": "my dining table or desk"
        case "drink_water": "the kitchen"
        case "add_veggie": "the kitchen while cooking"
        default: "my usual spot"
        }
    }

    private func actionText(for habit: String) -> String {
        switch habit {
        case "log_meals": "take a photo before eating"
        case "drink_water": "drink a glass of water before coffee"
        case "add_veggie": "add one vegetable to my plate"
        default: "do my habit"
        }
    }
}

private struct HabitOptionCard: View {
    let id: String
    let title: String
    let description: String
    let icon: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: YamadaTheme.Spacing.md) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(YamadaTheme.Spacing.cardPadding)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium)
                    .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .frame(minHeight: YamadaTheme.minTouchTarget)
        .accessibilityLabel("\(title), \(description)")
        .accessibilityHint(isSelected ? "Selected" : "Double tap to select this habit")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Step 7: Notification Permission

private struct NotificationPermissionStep: View {
    @Environment(AppState.self) private var appState
    @State private var permissionGranted: Bool?

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Spacer().frame(height: 20)

            Image(systemName: "bell.badge.fill")
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(permissionGranted == true ? .green : .orange)
                .contentTransition(.symbolEffect(.replace))

            Text("Stay on Track")
                .font(.title2.bold())

            Text("Get gentle reminders at the right moments to help you build lasting habits")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            // T141: Default frequency disclosure (§3.2)
            Text("Default: 2 check-ins per day")
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.1), in: Capsule())

            VStack(alignment: .leading, spacing: YamadaTheme.Spacing.md) {
                NotificationBenefit(icon: "clock.fill", text: "Smart timing based on your schedule")
                NotificationBenefit(icon: "moon.fill", text: "Quiet hours respected — never disturb your sleep")
                NotificationBenefit(icon: "slider.horizontal.3", text: "Fully customizable — change anytime in Settings")
            }
            .padding(.top, YamadaTheme.Spacing.sm)

            if permissionGranted == nil {
                Button {
                    Task {
                        let granted = await appState.notificationManager.requestAuthorization()
                        withAnimation { permissionGranted = granted }
                    }
                } label: {
                    Label("Enable Notifications", systemImage: "bell.badge")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .controlSize(.large)
                .frame(minHeight: YamadaTheme.minTouchTarget)
                .padding(.top, YamadaTheme.Spacing.sm)
            } else if permissionGranted == true {
                Label("Notifications Enabled", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.subheadline.weight(.medium))
                    .padding(.top, YamadaTheme.Spacing.sm)
            } else {
                Text("You can enable notifications later in Settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, YamadaTheme.Spacing.sm)
            }

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
        .task {
            await appState.notificationManager.refreshAuthorizationStatus()
            if appState.notificationManager.authorizationStatus.isEnabled {
                permissionGranted = true
            }
        }
    }
}

private struct NotificationBenefit: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(.orange)
                .frame(width: 28)
            Text(text)
                .font(.subheadline)
        }
    }
}
