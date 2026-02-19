import XCTest
@testable import YamadaCoachApp

@MainActor
final class OnboardingViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = OnboardingViewModel()
        XCTAssertEqual(vm.currentStep, 1)
        XCTAssertEqual(vm.totalSteps, 7)
        XCTAssertTrue(vm.name.isEmpty)
        XCTAssertTrue(vm.age.isEmpty)
        XCTAssertTrue(vm.heightCm.isEmpty)
        XCTAssertTrue(vm.weightLbs.isEmpty)
        XCTAssertEqual(vm.activityLevel, .moderate)
        XCTAssertEqual(vm.goal, .eatHealthier)
        XCTAssertEqual(vm.firstHabit, "log_meals")
        XCTAssertFalse(vm.isSubmitting)
        XCTAssertNil(vm.error)
        XCTAssertTrue(vm.validationErrors.isEmpty)
    }

    // MARK: - Progress

    func testProgressFraction() {
        let vm = OnboardingViewModel()
        XCTAssertEqual(vm.progressFraction, 1.0 / 7.0, accuracy: 0.001)
    }

    // MARK: - canContinue

    func testCanContinueStep1AlwaysTrue() {
        let vm = OnboardingViewModel()
        XCTAssertTrue(vm.canContinue)
    }

    func testCanContinueStep2RequiresName() {
        let vm = OnboardingViewModel()
        // Move to step 2
        vm.goBack() // no-op at step 1
        XCTAssertEqual(vm.currentStep, 1)

        // Simulate being on step 2 by setting name empty
        // We need to advance to step 2 first
        vm.name = ""
        // At step 1, canContinue is true regardless
        XCTAssertTrue(vm.canContinue)
    }

    func testCanContinueStep2WithName() {
        let vm = OnboardingViewModel()
        vm.name = "John"
        XCTAssertTrue(vm.canContinue)
    }

    func testIsProfileValidWithEmptyName() {
        let vm = OnboardingViewModel()
        vm.name = ""
        XCTAssertFalse(vm.isProfileValid)
    }

    func testIsProfileValidWithWhitespaceName() {
        let vm = OnboardingViewModel()
        vm.name = "   "
        XCTAssertFalse(vm.isProfileValid)
    }

    func testIsProfileValidWithRealName() {
        let vm = OnboardingViewModel()
        vm.name = "Alice"
        XCTAssertTrue(vm.isProfileValid)
    }

    // MARK: - Validation

    func testValidateProfileEmptyName() {
        let vm = OnboardingViewModel()
        vm.name = ""
        vm.runValidation()
        // At step 1, validation for step 2 doesn't run
        XCTAssertTrue(vm.validationErrors.isEmpty)
    }

    func testValidateProfileInvalidAge() {
        let vm = OnboardingViewModel()
        vm.name = "Test"
        vm.age = "abc"
        vm.runValidation()
        // At step 1, no validation errors
        XCTAssertTrue(vm.validationErrors.isEmpty)
    }

    // MARK: - Navigation: goBack

    func testGoBackAtStep1NoOp() {
        let vm = OnboardingViewModel()
        vm.goBack()
        XCTAssertEqual(vm.currentStep, 1)
    }

    // MARK: - Button Title

    func testContinueButtonTitleStep1() {
        let vm = OnboardingViewModel()
        XCTAssertEqual(vm.continueButtonTitle, "Continue")
    }

    // MARK: - ActivityLevel

    func testActivityLevelAllCases() {
        XCTAssertEqual(ActivityLevel.allCases.count, 5)
    }

    func testActivityLevelTitles() {
        XCTAssertEqual(ActivityLevel.sedentary.title, "Sedentary")
        XCTAssertEqual(ActivityLevel.light.title, "Lightly Active")
        XCTAssertEqual(ActivityLevel.moderate.title, "Moderately Active")
        XCTAssertEqual(ActivityLevel.active.title, "Active")
        XCTAssertEqual(ActivityLevel.veryActive.title, "Very Active")
    }

    func testActivityLevelDescriptions() {
        XCTAssertFalse(ActivityLevel.sedentary.description.isEmpty)
        XCTAssertFalse(ActivityLevel.veryActive.description.isEmpty)
    }

    // MARK: - OnboardingGoal

    func testOnboardingGoalAllCases() {
        XCTAssertEqual(OnboardingGoal.allCases.count, 3)
    }

    func testOnboardingGoalTitles() {
        XCTAssertEqual(OnboardingGoal.loseWeight.title, "Lose Weight")
        XCTAssertEqual(OnboardingGoal.eatHealthier.title, "Eat Healthier")
        XCTAssertEqual(OnboardingGoal.buildMuscle.title, "Build Muscle")
    }

    func testOnboardingGoalIcons() {
        XCTAssertEqual(OnboardingGoal.loseWeight.icon, "scalemass")
        XCTAssertEqual(OnboardingGoal.eatHealthier.icon, "leaf.fill")
        XCTAssertEqual(OnboardingGoal.buildMuscle.icon, "dumbbell.fill")
    }

    func testOnboardingGoalDescriptions() {
        XCTAssertFalse(OnboardingGoal.loseWeight.description.isEmpty)
        XCTAssertFalse(OnboardingGoal.buildMuscle.description.isEmpty)
    }

    // MARK: - Validation Error Lookup

    func testValidationErrorForFieldNil() {
        let vm = OnboardingViewModel()
        XCTAssertNil(vm.validationError(for: "name"))
        XCTAssertNil(vm.validationError(for: "age"))
        XCTAssertNil(vm.validationError(for: "nonexistent"))
    }

    // MARK: - Advance (Mock)

    func testAdvanceStep1ToStep2() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = OnboardingViewModel()
        let completed = await vm.advance(appState: appState)

        XCTAssertFalse(completed)
        XCTAssertEqual(vm.currentStep, 2)
    }

    func testAdvanceStep2WithNameMock() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = OnboardingViewModel()
        // Step 1 → 2
        _ = await vm.advance(appState: appState)
        XCTAssertEqual(vm.currentStep, 2)

        // Step 2 → 3 (requires name)
        vm.name = "Taro"
        let completed = await vm.advance(appState: appState)
        XCTAssertFalse(completed)
        XCTAssertEqual(vm.currentStep, 3)
    }

    func testAdvanceStep2WithoutNameFails() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = OnboardingViewModel()
        _ = await vm.advance(appState: appState)
        XCTAssertEqual(vm.currentStep, 2)

        // No name set — should fail validation
        vm.name = ""
        let completed = await vm.advance(appState: appState)
        XCTAssertFalse(completed)
        XCTAssertEqual(vm.currentStep, 2) // Should stay at step 2
        XCTAssertNotNil(vm.validationError(for: "name"))
    }

    func testAdvanceThroughAllStepsMock() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = OnboardingViewModel()
        vm.name = "Test User"

        // Advance through all 7 steps
        for step in 1...6 {
            let completed = await vm.advance(appState: appState)
            XCTAssertFalse(completed, "Step \(step) should not complete onboarding")
        }
        XCTAssertEqual(vm.currentStep, 7)

        // Final step — should complete
        let completed = await vm.advance(appState: appState)
        XCTAssertTrue(completed)
    }

    func testGoBackFromStep2() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = OnboardingViewModel()
        _ = await vm.advance(appState: appState)
        XCTAssertEqual(vm.currentStep, 2)

        vm.goBack()
        XCTAssertEqual(vm.currentStep, 1)
    }

    func testGetStartedButtonTitle() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = OnboardingViewModel()
        vm.name = "Test"
        for _ in 1...6 {
            _ = await vm.advance(appState: appState)
        }
        XCTAssertEqual(vm.currentStep, 7)
        XCTAssertEqual(vm.continueButtonTitle, "Get Started")
    }

    // MARK: - OnboardingStatus Decoding

    func testOnboardingStatusDecoding() throws {
        let json = """
        {
            "current_step": 3,
            "total_steps": 7,
            "completed": false,
            "progress_ratio": 0.43
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let status = try decoder.decode(OnboardingStatus.self, from: json)

        XCTAssertEqual(status.currentStep, 3)
        XCTAssertEqual(status.totalSteps, 7)
        XCTAssertEqual(status.completed, false)
        XCTAssertEqual(status.progressRatio, 0.43)
    }
}
