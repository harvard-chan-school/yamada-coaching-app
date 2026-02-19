import Foundation
import Observation
import SwiftUI

/// ViewModel for the Evidence Hint (Layer 1) → Evidence Card (Layer 2) expansion.
///
/// Per SSOT §1.7 / §10D:
/// - Layer 1: Subtle hint text ("Based on [institution]")
/// - Layer 2: Tappable → bottom sheet with full evidence card
/// - Frequency guard: max 3 hints per session
@MainActor
@Observable
final class EvidenceHintViewModel {

    // MARK: - State

    private(set) var currentEvidence: Evidence?
    private(set) var selectedSource: EvidenceSource?
    var isCardPresented: Bool = false
    var isExpanded: Bool = false

    /// Number of hints shown in this session (frequency guard: max 3).
    private(set) var hintsShownCount: Int = 0

    private static let maxHintsPerSession = 3

    // MARK: - Load

    /// Loads evidence from HomeState if available and within frequency limit.
    func loadEvidence(from homeState: HomeState?) {
        guard let evidence = homeState?.evidence,
              evidence.displayLayer == "hint" else {
            currentEvidence = nil
            return
        }
        currentEvidence = evidence
    }

    // MARK: - Hint Display

    /// Whether the hint should be shown (within frequency guard).
    var shouldShowHint: Bool {
        currentEvidence != nil && hintsShownCount < Self.maxHintsPerSession
    }

    /// Records that a hint was displayed to the user.
    func recordHintShown() {
        hintsShownCount += 1
    }

    // MARK: - Layer 2 Expansion

    /// Expands from Layer 1 hint to Layer 2 evidence card (bottom sheet).
    func expandToCard() {
        guard let evidence = currentEvidence,
              let source = evidence.primarySource else { return }
        selectedSource = source
        isCardPresented = true
        HapticManager.evidenceTap()
    }

    /// Toggles inline accordion expansion (§10D.2: inline, no modal).
    func toggleInlineExpansion() {
        guard currentEvidence?.primarySource != nil else { return }
        withAnimation(YamadaTheme.Animation.standard) {
            isExpanded.toggle()
        }
        if isExpanded {
            selectedSource = currentEvidence?.primarySource
            HapticManager.evidenceTap()
        } else {
            selectedSource = nil
        }
    }

    /// Collapses the inline accordion.
    func collapseInline() {
        withAnimation(YamadaTheme.Animation.standard) {
            isExpanded = false
        }
        selectedSource = nil
    }

    /// Dismisses the Layer 2 card (bottom sheet).
    func dismissCard() {
        isCardPresented = false
        selectedSource = nil
    }

    // MARK: - Helpers

    /// Hint text to display (Layer 1).
    var hintText: String? {
        currentEvidence?.hintText
    }

    /// Institution short name for the hint.
    var institutionShort: String? {
        currentEvidence?.primarySource?.institutionShort
    }

    /// Evidence level of the primary source.
    var evidenceLevel: String? {
        currentEvidence?.primarySource?.evidenceLevel
    }

    /// Resets session hint counter (call on new session/day).
    func resetSessionCount() {
        hintsShownCount = 0
    }
}
