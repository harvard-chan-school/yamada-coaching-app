import Foundation
import Observation

/// ViewModel for the 7-step onboarding flow.
///
/// Manages step navigation, input validation, and API submission.
/// Per SSOT §2: ≤5 minutes total, value-first approach.
@MainActor
@Observable
final class OnboardingViewModel {

    // MARK: - Step State

    private(set) var currentStep = 1
    let totalSteps = 7

    // MARK: - Profile Data

    var name = ""
    var age = ""
    var heightCm = ""
    var weightLbs = ""
    var activityLevel: ActivityLevel = .moderate
    var goal: OnboardingGoal = .eatHealthier
    var firstHabit: String = "log_meals"

    // MARK: - Step 5: First Meal Log State (§3.1)

    var firstMealLogged = false
    var firstMealPraise: String?
    var showOnboardingCamera = false
    var onboardingCapturedImageData: Data?

    // MARK: - UI State

    private(set) var isSubmitting = false
    private(set) var error: String?
    private(set) var validationErrors: [String: String] = [:]

    // MARK: - SLA Timer (§3.1: time_to_first_coaching ≤ 300s)

    /// Onboarding start time for SLA tracking.
    private let startTime = Date()

    /// Maximum allowed onboarding duration (5 minutes).
    static let slaTimeoutSeconds: TimeInterval = 300

    /// Whether the SLA timeout has been reached.
    var isSLAExpired: Bool {
        Date().timeIntervalSince(startTime) >= Self.slaTimeoutSeconds
    }

    /// Remaining seconds in the SLA budget.
    var slaRemainingSeconds: Int {
        max(0, Int(Self.slaTimeoutSeconds - Date().timeIntervalSince(startTime)))
    }

    // MARK: - Computed Properties

    /// Whether the current step's requirements are met to proceed.
    var canContinue: Bool {
        switch currentStep {
        case 2:
            return isProfileValid
        default:
            return true
        }
    }

    /// Whether profile fields pass validation (Step 2).
    var isProfileValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Progress as a fraction for the progress bar.
    var progressFraction: Double {
        Double(currentStep) / Double(totalSteps)
    }

    /// Label for the primary action button.
    var continueButtonTitle: String {
        if currentStep == totalSteps {
            return "Get Started"
        }
        if currentStep == 2 && isSubmitting {
            return "Saving..."
        }
        return "Continue"
    }

    // MARK: - Navigation

    /// Advances to the next step. On the final step, completes onboarding.
    /// Returns true if onboarding is complete and should be dismissed.
    func advance(appState: AppState) async -> Bool {
        error = nil
        validationErrors = [:]

        guard canContinue else {
            runValidation()
            return false
        }

        // Submit step data to API for steps with user input
        if shouldSubmitStep(currentStep) {
            await submitCurrentStep(appState: appState)
        }

        appState.eventLogger.logOnboardingStepComplete(step: currentStep, userId: appState.apiConfiguration.userId)

        if currentStep < totalSteps {
            currentStep += 1
            return false
        } else {
            // Final step — complete onboarding
            await completeOnboarding(appState: appState)
            return true
        }
    }

    /// Goes back one step.
    func goBack() {
        guard currentStep > 1 else { return }
        error = nil
        validationErrors = [:]
        currentStep -= 1
    }

    // MARK: - Validation

    /// Runs validation for the current step and populates validationErrors.
    func runValidation() {
        validationErrors = [:]

        switch currentStep {
        case 2:
            validateProfileStep()
        default:
            break
        }
    }

    private func validateProfileStep() {
        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            validationErrors["name"] = "Name is required"
        }

        if !age.isEmpty {
            if let ageNum = Int(age) {
                if ageNum < 13 || ageNum > 120 {
                    validationErrors["age"] = "Age must be between 13 and 120"
                }
            } else {
                validationErrors["age"] = "Enter a valid number"
            }
        }

        if !heightCm.isEmpty {
            if let height = Double(heightCm) {
                if height < 50 || height > 300 {
                    validationErrors["heightCm"] = "Height must be between 50 and 300 cm"
                }
            } else {
                validationErrors["heightCm"] = "Enter a valid number"
            }
        }

        if !weightLbs.isEmpty {
            if let weight = Double(weightLbs) {
                if weight < 30 || weight > 1000 {
                    validationErrors["weightLbs"] = "Weight must be between 30 and 1000 lbs"
                }
            } else {
                validationErrors["weightLbs"] = "Enter a valid number"
            }
        }
    }

    /// Returns the validation error for a given field, or nil if valid.
    func validationError(for field: String) -> String? {
        validationErrors[field]
    }

    // MARK: - API Submission

    private func shouldSubmitStep(_ step: Int) -> Bool {
        switch step {
        case 2, 3, 6: return true
        default: return false
        }
    }

    private func submitCurrentStep(appState: AppState) async {
        isSubmitting = true
        defer { isSubmitting = false }

        #if DEBUG
        if appState.isMockDataActive { return }
        #endif

        // SLA guard: if already expired, skip API call and proceed
        if isSLAExpired { return }

        let stepData = buildStepData()
        let step = currentStep

        do {
            _ = try await appState.apiClient.completeOnboardingStep(
                step: step,
                data: stepData
            )
        } catch {
            // ステップ送信失敗はサイレントに処理（オフラインでも進行可能）
            self.error = nil
        }
    }

    private func buildStepData() -> [String: Any]? {
        switch currentStep {
        case 2:
            var data: [String: Any] = [
                "name": name.trimmingCharacters(in: .whitespaces),
                "activity_level": activityLevel.rawValue,
            ]
            if let ageNum = Int(age) { data["age"] = ageNum }
            if let height = Double(heightCm) { data["height_cm"] = height }
            if let weight = Double(weightLbs) { data["weight_lbs"] = weight }
            return data
        case 3:
            return ["goal": goal.rawValue]
        case 6:
            return ["first_habit": firstHabit]
        default:
            return nil
        }
    }

    // MARK: - Step 5: First Meal Analysis (§3.1)

    func analyzeOnboardingMeal(data: Data, appState: AppState) async {
        isSubmitting = true
        defer { isSubmitting = false }

        #if DEBUG
        if appState.isMockDataActive {
            try? await Task.sleep(for: .seconds(1))
            firstMealPraise = "Great start! You logged your first meal. That's all it takes."
            firstMealLogged = true
            return
        }
        #endif

        do {
            let response = try await appState.apiClient.uploadMealAnalysis(imageData: data)
            // T142: Onboarding-specific first meal praise (§3.2)
            let dishName = response.dishes?.first?.dishName ?? response.mealTitle ?? "your meal"
            firstMealPraise = "Amazing first step! You just logged \(dishName). This is how healthy habits start."
            firstMealLogged = true
            appState.eventLogger.logMealAnalysisComplete(
                analysisId: response.analysisId,
                dishCount: response.dishes?.count ?? 0,
                userId: appState.apiConfiguration.userId
            )
        } catch {
            // Onboarding meal log failure — don't block, just skip
            firstMealPraise = "Nice try! You can always log meals later from the home screen."
            firstMealLogged = true
        }
    }

    private func completeOnboarding(appState: AppState) async {
        isSubmitting = true
        defer { isSubmitting = false }

        let durationMs = Int(Date().timeIntervalSince(startTime) * 1000)
        appState.eventLogger.logOnboardingCompleted(durationMs: durationMs, userId: appState.apiConfiguration.userId)

        #if DEBUG
        if appState.isMockDataActive { return }
        #endif

        // SLA guard: skip API if expired
        if isSLAExpired { return }

        do {
            _ = try await appState.apiClient.completeOnboardingStep(
                step: totalSteps,
                data: ["completed": true]
            )
        } catch {
            // 完了送信失敗もサイレント処理（次回起動時にリトライ可能）
            self.error = nil
        }
    }
}

// MARK: - SLA Error

private enum OnboardingSLAError: Error {
    case stepTimeout
}
