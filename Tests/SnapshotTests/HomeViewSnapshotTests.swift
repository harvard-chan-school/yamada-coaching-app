import SnapshotTesting
import SwiftUI
import XCTest

@testable import YamadaCoachApp

@MainActor
final class HomeViewSnapshotTests: XCTestCase {

    override func setUp() {
        super.setUp()
        // Set to true once to re-record all snapshots after intentional UI changes.
        // isRecording = true
    }

    // MARK: - Home Screen Variants

    func testHomeDefault() {
        let view = makeHomeView(data: MockDataProvider.homeState)
        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testHomeCelebration() {
        let view = makeHomeView(data: MockDataProvider.celebrationHomeState)
        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testHomeEvening() {
        let view = makeHomeView(data: MockDataProvider.eveningHomeState)
        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Focus Card Variants

    func testFocusCardCoachFeedback() {
        let card = FocusCard(
            cardType: "coach_feedback",
            priority: 1,
            content: ["text": .string("Great job staying consistent with your meals this week!")],
            actions: [
                CardAction(label: "Thanks!", eventType: "ack", style: "primary"),
                CardAction(label: "Tell me more", eventType: "detail", style: "secondary")
            ]
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFocusCardCelebration() {
        let card = FocusCard(
            cardType: "celebration",
            priority: 0,
            content: [
                "text": .string("You completed your first week! 7 days of building healthier habits."),
                "celebration_tier": .string("grand")
            ],
            actions: [CardAction(label: "Keep going!", eventType: "ack", style: "primary")]
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFocusCardHabit() {
        let card = FocusCard(
            cardType: "habit",
            priority: 1,
            content: ["text": .string("You completed 2 out of 3 habits today.")],
            actions: nil
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Helpers

    private func makeHomeView(data: HomeState) -> some View {
        let vm = HomeViewModel(preloaded: data)
        return NavigationStack {
            HomeView(viewModel: vm)
        }
        .environment(AppState())
        .frame(width: 393, height: 852)
    }

    private func makeHostingController<V: View>(_ view: V) -> UIHostingController<V> {
        let controller = UIHostingController(rootView: view)
        controller.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        controller.view.layoutIfNeeded()
        return controller
    }
}
