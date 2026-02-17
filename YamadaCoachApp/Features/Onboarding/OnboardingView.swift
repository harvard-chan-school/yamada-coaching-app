import SwiftUI

/// 7-step onboarding flow (≤5 minutes total).
///
/// Per SSOT §2:
/// 1. Welcome (10s) → 2. Quick Profile (60s) → 3. Goal Setting (30s) →
/// 4. AI Coach Intro (20s) → 5. First Meal Log (90s) → 6. First Habit (30s) →
/// 7. Notification Permission (15s)
struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @State private var currentStep = 1
    @State private var profileData = OnboardingProfileData()
    private let totalSteps = 7

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            ProgressView(value: Double(currentStep), total: Double(totalSteps))
                .tint(.accentColor)
                .padding(.horizontal)
                .padding(.top, YamadaTheme.Spacing.sm)

            Text("Step \(currentStep) of \(totalSteps)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            // Step content
            ScrollView {
                switch currentStep {
                case 1: WelcomeStep()
                case 2: QuickProfileStep(data: $profileData)
                case 3: GoalSettingStep(selectedGoal: $profileData.goal)
                case 4: AICoachIntroStep()
                case 5: FirstMealLogStep()
                case 6: FirstHabitStep(selectedHabit: $profileData.firstHabit)
                case 7: NotificationPermissionStep()
                default: EmptyView()
                }
            }

            // Navigation buttons
            HStack(spacing: YamadaTheme.Spacing.md) {
                if currentStep > 1 {
                    Button {
                        withAnimation { currentStep -= 1 }
                    } label: {
                        Text("Back")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                }

                Button {
                    if currentStep < totalSteps {
                        withAnimation { currentStep += 1 }
                    } else {
                        appState.showOnboarding = false
                    }
                } label: {
                    Text(currentStep < totalSteps ? "Continue" : "Get Started")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(minHeight: YamadaTheme.minTouchTarget)
            }
            .padding(YamadaTheme.Spacing.screenPadding)
        }
    }
}

// MARK: - Onboarding Data

struct OnboardingProfileData {
    var name = ""
    var age = ""
    var heightCm = ""
    var weightLbs = ""
    var activityLevel: ActivityLevel = .moderate
    var goal: OnboardingGoal = .eatHealthier
    var firstHabit: String = "log_meals"
}

enum ActivityLevel: String, CaseIterable, Identifiable {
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

enum OnboardingGoal: String, CaseIterable, Identifiable {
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
                .font(.system(size: 72))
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
    @Binding var data: OnboardingProfileData

    var body: some View {
        VStack(alignment: .leading, spacing: YamadaTheme.Spacing.lg) {
            Text("Tell us about yourself")
                .font(.title2.bold())

            Text("This helps personalize your experience")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: YamadaTheme.Spacing.md) {
                ProfileField(title: "Name", text: $data.name, placeholder: "Your name", keyboard: .default)
                ProfileField(title: "Age", text: $data.age, placeholder: "25", keyboard: .numberPad)
                ProfileField(title: "Height (cm)", text: $data.heightCm, placeholder: "170", keyboard: .decimalPad)
                ProfileField(title: "Weight (lbs)", text: $data.weightLbs, placeholder: "150", keyboard: .decimalPad)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Activity Level")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Picker("Activity", selection: $data.activityLevel) {
                        ForEach(ActivityLevel.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }
                    .pickerStyle(.menu)
                    Text(data.activityLevel.description)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(YamadaTheme.Spacing.screenPadding)
    }
}

private struct ProfileField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    let keyboard: UIKeyboardType

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .textFieldStyle(.roundedBorder)
        }
    }
}

// MARK: - Step 3: Goal Setting

private struct GoalSettingStep: View {
    @Binding var selectedGoal: OnboardingGoal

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
                        isSelected: selectedGoal == goal,
                        onTap: { selectedGoal = goal }
                    )
                }
            }
        }
        .padding(YamadaTheme.Spacing.screenPadding)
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
    }
}

// MARK: - Step 4: AI Coach Intro

private struct AICoachIntroStep: View {
    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Spacer().frame(height: 20)

            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 60))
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
    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Text("Log Your First Meal")
                .font(.title2.bold())

            Text("Don't worry about being perfect — just get started!")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: YamadaTheme.Spacing.md) {
                MealLogOptionRow(icon: "camera.fill", title: "Take a Photo", description: "Snap a pic, AI does the rest")
                MealLogOptionRow(icon: "mic.fill", title: "Use Your Voice", description: "\"I had chicken and rice for lunch\"")
                MealLogOptionRow(icon: "magnifyingglass", title: "Search", description: "Find foods by name")
            }

            Text("You can skip this for now and log your first meal from the home screen.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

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
    @Binding var selectedHabit: String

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
                        isSelected: selectedHabit == habit.0,
                        onTap: { selectedHabit = habit.0 }
                    )
                }
            }

            Text("Your coach will check in to see how it's going!")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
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
    }
}

// MARK: - Step 7: Notification Permission

private struct NotificationPermissionStep: View {
    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.lg) {
            Spacer().frame(height: 20)

            Image(systemName: "bell.badge.fill")
                .font(.system(size: 60))
                .foregroundStyle(.orange)

            Text("Stay on Track")
                .font(.title2.bold())

            Text("Get gentle reminders at the right moments to help you build lasting habits")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: YamadaTheme.Spacing.md) {
                NotificationBenefit(icon: "clock.fill", text: "Smart timing based on your schedule")
                NotificationBenefit(icon: "moon.fill", text: "Quiet hours respected — never disturb your sleep")
                NotificationBenefit(icon: "slider.horizontal.3", text: "Fully customizable — change anytime in Settings")
            }
            .padding(.top, YamadaTheme.Spacing.sm)

            Spacer()
        }
        .padding(YamadaTheme.Spacing.screenPadding)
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
