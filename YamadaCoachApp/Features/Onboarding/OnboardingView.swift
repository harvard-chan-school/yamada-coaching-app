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
    .accessibilityIdentifier("screen.onboarding")
    .fullScreenCover(
      isPresented: $viewModel.showOnboardingCamera,
      onDismiss: {
        guard let data = viewModel.onboardingCapturedImageData, !data.isEmpty else { return }
        Task {
          appState.eventLogger.logPhotoTaken(
            source: "onboarding_camera", userId: appState.apiConfiguration.userId)
          await viewModel.analyzeOnboardingMeal(data: data, appState: appState)
        }
      }
    ) {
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
