import XCTest
@testable import YamadaCoachApp

// MARK: - TrustStage Model Tests

final class TrustStageTests: XCTestCase {

    func testRawStringParsing() {
        XCTAssertEqual(TrustStage(rawString: "exploring"), .exploring)
        XCTAssertEqual(TrustStage(rawString: "building"), .building)
        XCTAssertEqual(TrustStage(rawString: "established"), .established)
        XCTAssertEqual(TrustStage(rawString: "mature"), .mature)
    }

    func testUnknownStringDefaultsToExploring() {
        XCTAssertEqual(TrustStage(rawString: "unknown"), .exploring)
        XCTAssertEqual(TrustStage(rawString: ""), .exploring)
        XCTAssertEqual(TrustStage(rawString: nil), .exploring)
    }

    func testOrdinalOrder() {
        XCTAssertEqual(TrustStage.exploring.ordinal, 0)
        XCTAssertEqual(TrustStage.building.ordinal, 1)
        XCTAssertEqual(TrustStage.established.ordinal, 2)
        XCTAssertEqual(TrustStage.mature.ordinal, 3)
    }

    func testHasNextStage() {
        XCTAssertTrue(TrustStage.exploring.hasNextStage)
        XCTAssertTrue(TrustStage.building.hasNextStage)
        XCTAssertTrue(TrustStage.established.hasNextStage)
        XCTAssertFalse(TrustStage.mature.hasNextStage)
    }

    func testDisplayLabel() {
        XCTAssertFalse(TrustStage.exploring.displayLabel.isEmpty)
        XCTAssertFalse(TrustStage.mature.displayLabel.isEmpty)
    }

    func testPeriodDescription() {
        XCTAssertTrue(TrustStage.exploring.periodDescription.contains("1"))
        XCTAssertTrue(TrustStage.mature.periodDescription.contains("3"))
    }
}

// MARK: - ConfidenceLevel Tests

final class ConfidenceLevelTests: XCTestCase {

    func testRawStringParsing() {
        XCTAssertEqual(ConfidenceLevel(rawString: "high"), .high)
        XCTAssertEqual(ConfidenceLevel(rawString: "medium"), .medium)
        XCTAssertEqual(ConfidenceLevel(rawString: "low"), .low)
    }

    func testUnknownDefaultsToMedium() {
        XCTAssertEqual(ConfidenceLevel(rawString: "unknown"), .medium)
        XCTAssertEqual(ConfidenceLevel(rawString: nil), .medium)
    }
}

// MARK: - TrustCalibrationViewModel Tests

@MainActor
final class TrustCalibrationViewModelTests: XCTestCase {

    func testInitialStateIsExploring() {
        let vm = TrustCalibrationViewModel()
        XCTAssertEqual(vm.currentStage, .exploring)
        XCTAssertNil(vm.previousStage)
        XCTAssertFalse(vm.stageTransitioned)
    }

    // MARK: - Stage Updates

    func testUpdateStageFromString() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "building")
        XCTAssertEqual(vm.currentStage, .building)
    }

    func testUpdateStageDetectsTransition() {
        let vm = TrustCalibrationViewModel()
        let transitioned = vm.updateStage(from: "building")
        XCTAssertTrue(transitioned)
        XCTAssertTrue(vm.stageTransitioned)
        XCTAssertEqual(vm.previousStage, .exploring)
    }

    func testUpdateSameStageNoTransition() {
        let vm = TrustCalibrationViewModel()
        let transitioned = vm.updateStage(from: "exploring")
        XCTAssertFalse(transitioned)
        XCTAssertFalse(vm.stageTransitioned)
        XCTAssertNil(vm.previousStage)
    }

    func testUpdateNilDefaultsToExploring() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "building")
        vm.updateStage(from: nil)
        XCTAssertEqual(vm.currentStage, .exploring)
    }

    func testClearTransition() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "building")
        XCTAssertTrue(vm.stageTransitioned)
        vm.clearTransition()
        XCTAssertFalse(vm.stageTransitioned)
        XCTAssertNil(vm.previousStage)
    }

    // MARK: - Behavior per Stage

    func testExploringBehavior() {
        let b = TrustCalibrationViewModel.behavior(for: .exploring)
        XCTAssertTrue(b.requiresConfirmation)
        XCTAssertFalse(b.canSetDefaults)
        XCTAssertFalse(b.canAutoAct)
        XCTAssertEqual(b.maxSuggestionOptions, 3)
        XCTAssertEqual(b.suggestionTemplate, .choicePresentation)
    }

    func testBuildingBehavior() {
        let b = TrustCalibrationViewModel.behavior(for: .building)
        XCTAssertTrue(b.requiresConfirmation)
        XCTAssertFalse(b.canSetDefaults)
        XCTAssertEqual(b.maxSuggestionOptions, 2)
        XCTAssertEqual(b.suggestionTemplate, .recommendationWithReason)
    }

    func testEstablishedBehavior() {
        let b = TrustCalibrationViewModel.behavior(for: .established)
        XCTAssertFalse(b.requiresConfirmation)
        XCTAssertTrue(b.canSetDefaults)
        XCTAssertFalse(b.canAutoAct)
        XCTAssertEqual(b.suggestionTemplate, .defaultWithOptOut)
    }

    func testMatureBehavior() {
        let b = TrustCalibrationViewModel.behavior(for: .mature)
        XCTAssertFalse(b.requiresConfirmation)
        XCTAssertTrue(b.canSetDefaults)
        XCTAssertTrue(b.canAutoAct)
        XCTAssertEqual(b.suggestionTemplate, .autoActionWithReport)
    }

    // MARK: - Confidence Formatting

    func testFormatSuggestionHighConfidence() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "building")
        let result = vm.formatSuggestion("try a salad", confidence: .high)
        XCTAssertTrue(result.contains("I'd recommend"))
        XCTAssertTrue(result.contains("try a salad"))
    }

    func testFormatSuggestionLowConfidence() {
        let vm = TrustCalibrationViewModel()
        let result = vm.formatSuggestion("walking after dinner", confidence: .low)
        XCTAssertTrue(result.contains("still learning"))
        XCTAssertTrue(result.contains("walking after dinner"))
    }

    // MARK: - Suggestion Prompts

    func testSuggestionPromptExploring() {
        let vm = TrustCalibrationViewModel()
        let prompt = vm.suggestionPrompt(optionCount: 3)
        XCTAssertTrue(prompt.contains("3 options"))
    }

    func testSuggestionPromptBuilding() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "building")
        let prompt = vm.suggestionPrompt(optionCount: 2)
        XCTAssertTrue(prompt.contains("suggest"))
    }

    func testSuggestionPromptEstablished() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "established")
        let prompt = vm.suggestionPrompt(optionCount: 1)
        XCTAssertTrue(prompt.contains("set this"))
    }

    func testSuggestionPromptMature() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "mature")
        let prompt = vm.suggestionPrompt(optionCount: 1)
        XCTAssertTrue(prompt.contains("adjusted"))
    }

    // MARK: - UI Hints

    func testShouldShowConfirmation() {
        let vm = TrustCalibrationViewModel()
        XCTAssertTrue(vm.shouldShowConfirmation)
        vm.updateStage(from: "established")
        XCTAssertFalse(vm.shouldShowConfirmation)
    }

    func testShouldShowOptOut() {
        let vm = TrustCalibrationViewModel()
        XCTAssertFalse(vm.shouldShowOptOut)
        vm.updateStage(from: "established")
        XCTAssertTrue(vm.shouldShowOptOut)
    }

    func testPrimaryActionLabel() {
        let vm = TrustCalibrationViewModel()
        XCTAssertEqual(vm.primaryActionLabel, "Choose")
        vm.updateStage(from: "building")
        XCTAssertEqual(vm.primaryActionLabel, "OK")
        vm.updateStage(from: "established")
        XCTAssertEqual(vm.primaryActionLabel, "Change")
        vm.updateStage(from: "mature")
        XCTAssertEqual(vm.primaryActionLabel, "See why")
    }

    // MARK: - Multiple Transitions

    func testMultipleTransitions() {
        let vm = TrustCalibrationViewModel()
        vm.updateStage(from: "building")
        XCTAssertEqual(vm.previousStage, .exploring)

        vm.updateStage(from: "established")
        XCTAssertEqual(vm.previousStage, .building)
        XCTAssertEqual(vm.currentStage, .established)

        vm.updateStage(from: "mature")
        XCTAssertEqual(vm.previousStage, .established)
        XCTAssertEqual(vm.currentStage, .mature)
    }
}
