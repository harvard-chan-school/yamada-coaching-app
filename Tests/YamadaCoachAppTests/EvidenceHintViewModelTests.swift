import XCTest
@testable import YamadaCoachApp

@MainActor
final class EvidenceHintViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = EvidenceHintViewModel()
        XCTAssertNil(vm.currentEvidence)
        XCTAssertNil(vm.selectedSource)
        XCTAssertFalse(vm.isCardPresented)
        XCTAssertEqual(vm.hintsShownCount, 0)
        XCTAssertFalse(vm.shouldShowHint)
        XCTAssertNil(vm.hintText)
    }

    // MARK: - Load Evidence

    func testLoadEvidenceFromHomeState() {
        let vm = EvidenceHintViewModel()
        let state = makeHomeState(evidence: makeEvidence(displayLayer: "hint"))
        vm.loadEvidence(from: state)
        XCTAssertNotNil(vm.currentEvidence)
        XCTAssertTrue(vm.shouldShowHint)
        XCTAssertEqual(vm.hintText, "Based on Harvard research")
    }

    func testLoadEvidenceNonHintLayer() {
        let vm = EvidenceHintViewModel()
        let state = makeHomeState(evidence: makeEvidence(displayLayer: "card"))
        vm.loadEvidence(from: state)
        XCTAssertNil(vm.currentEvidence)
        XCTAssertFalse(vm.shouldShowHint)
    }

    func testLoadEvidenceNilState() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: nil)
        XCTAssertNil(vm.currentEvidence)
    }

    func testLoadEvidenceNoEvidence() {
        let vm = EvidenceHintViewModel()
        let state = makeHomeState(evidence: nil)
        vm.loadEvidence(from: state)
        XCTAssertNil(vm.currentEvidence)
    }

    // MARK: - Frequency Guard

    func testFrequencyGuardAllowsThreeHints() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: makeHomeState(evidence: makeEvidence(displayLayer: "hint")))

        XCTAssertTrue(vm.shouldShowHint)
        vm.recordHintShown()
        XCTAssertTrue(vm.shouldShowHint)
        vm.recordHintShown()
        XCTAssertTrue(vm.shouldShowHint)
        vm.recordHintShown()
        XCTAssertFalse(vm.shouldShowHint) // 3回目以降は非表示
    }

    func testResetSessionCount() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: makeHomeState(evidence: makeEvidence(displayLayer: "hint")))
        vm.recordHintShown()
        vm.recordHintShown()
        vm.recordHintShown()
        XCTAssertFalse(vm.shouldShowHint)

        vm.resetSessionCount()
        XCTAssertTrue(vm.shouldShowHint)
        XCTAssertEqual(vm.hintsShownCount, 0)
    }

    // MARK: - Layer 2 Expansion

    func testExpandToCard() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: makeHomeState(evidence: makeEvidence(displayLayer: "hint")))
        vm.expandToCard()

        XCTAssertTrue(vm.isCardPresented)
        XCTAssertNotNil(vm.selectedSource)
        XCTAssertEqual(vm.selectedSource?.institutionShort, "Harvard")
    }

    func testExpandWithoutEvidenceDoesNothing() {
        let vm = EvidenceHintViewModel()
        vm.expandToCard()
        XCTAssertFalse(vm.isCardPresented)
        XCTAssertNil(vm.selectedSource)
    }

    func testDismissCard() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: makeHomeState(evidence: makeEvidence(displayLayer: "hint")))
        vm.expandToCard()
        XCTAssertTrue(vm.isCardPresented)

        vm.dismissCard()
        XCTAssertFalse(vm.isCardPresented)
        XCTAssertNil(vm.selectedSource)
    }

    // MARK: - Helpers

    func testInstitutionShort() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: makeHomeState(evidence: makeEvidence(displayLayer: "hint")))
        XCTAssertEqual(vm.institutionShort, "Harvard")
    }

    func testEvidenceLevel() {
        let vm = EvidenceHintViewModel()
        vm.loadEvidence(from: makeHomeState(evidence: makeEvidence(displayLayer: "hint")))
        XCTAssertEqual(vm.evidenceLevel, "strong")
    }

    // MARK: - Factories

    private func makeEvidence(displayLayer: String) -> Evidence {
        Evidence(
            sourceIds: ["SRC-001"],
            displayLayer: displayLayer,
            hintText: "Based on Harvard research",
            primarySource: EvidenceSource(
                sourceId: "SRC-001",
                institution: "Harvard T.H. Chan School of Public Health",
                institutionShort: "Harvard",
                claimSummary: "Dietary fiber increases satiety",
                evidenceLevel: "strong",
                sourceUrl: "https://example.com"
            ),
            additionalSources: nil
        )
    }

    private func makeHomeState(evidence: Evidence?) -> HomeState {
        HomeState(
            schemaVersion: "3.0",
            userId: "test",
            locale: "US",
            timezone: "America/New_York",
            dateLocal: nil,
            coachingMaturityPhase: nil,
            trustStage: nil,
            greeting: nil,
            todayFocusCard: nil,
            focusCards: nil,
            activeHabits: nil,
            bookend: nil,
            identityReinforcement: nil,
            proactiveSuggestion: nil,
            evidence: evidence,
            onboardingState: nil,
            planState: nil,
            todos: nil,
            rewards: nil,
            signals: nil,
            coachResponse: nil,
            stateMeta: nil
        )
    }
}
