import XCTest
@testable import YamadaCoachApp

@MainActor
final class VoiceInputViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = VoiceInputViewModel()
        XCTAssertFalse(vm.isRecording)
        XCTAssertFalse(vm.isProcessing)
        XCTAssertFalse(vm.isDone)
        XCTAssertTrue(vm.transcript.isEmpty)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.hasTranscript)
    }

    // MARK: - State Helpers

    func testIsRecording() {
        let vm = VoiceInputViewModel()
        // Default is idle, not recording
        XCTAssertFalse(vm.isRecording)
    }

    func testHasTranscriptWhenEmpty() {
        let vm = VoiceInputViewModel()
        XCTAssertFalse(vm.hasTranscript)
    }

    // MARK: - Reset

    func testReset() {
        let vm = VoiceInputViewModel()
        vm.reset()
        XCTAssertTrue(vm.transcript.isEmpty)
        XCTAssertFalse(vm.isRecording)
        XCTAssertFalse(vm.isDone)
    }

    // MARK: - Start Without Authorization

    func testStartRecordingWithoutAuthorizationShowsError() {
        let vm = VoiceInputViewModel()
        // isAuthorized is false by default
        vm.startRecording()
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertTrue(vm.errorMessage?.contains("Permissions") == true)
    }

    // MARK: - RecordingState enum

    func testRecordingStateIdle() {
        let state = VoiceInputViewModel.RecordingState.idle
        // Verify enum variant is accessible
        if case .idle = state {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected idle state")
        }
    }

    func testRecordingStateDone() {
        let state = VoiceInputViewModel.RecordingState.done("Test transcript")
        if case .done(let text) = state {
            XCTAssertEqual(text, "Test transcript")
        } else {
            XCTFail("Expected done state")
        }
    }

    func testRecordingStateError() {
        let state = VoiceInputViewModel.RecordingState.error("Test error")
        if case .error(let msg) = state {
            XCTAssertEqual(msg, "Test error")
        } else {
            XCTFail("Expected error state")
        }
    }

    // MARK: - MealLogViewModel Voice Handling

    func testHandleVoiceTranscript() {
        let vm = MealLogViewModel()
        let appState = AppState()
        #if DEBUG
        appState.isMockDataActive = true
        #endif

        vm.handleVoiceTranscript("grilled chicken with rice", appState: appState)
        XCTAssertEqual(vm.searchText, "grilled chicken with rice")
        XCTAssertEqual(vm.selectedMode, .search)
    }
}
