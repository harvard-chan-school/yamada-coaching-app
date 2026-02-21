import XCTest

@testable import YamadaCoachApp

@MainActor
final class ActiveHabitsViewModelTests: XCTestCase {

  // MARK: - Initial State

  func testInitialState() {
    let vm = ActiveHabitsViewModel()
    XCTAssertTrue(vm.habits.isEmpty)
    XCTAssertTrue(vm.completingHabitIds.isEmpty)
    XCTAssertNil(vm.celebrationMessage)
    XCTAssertNil(vm.error)
    XCTAssertEqual(vm.completionRate, 0)
    XCTAssertEqual(vm.completedCount, 0)
  }

  // MARK: - Load Habits

  func testLoadHabitsFromHomeState() {
    let vm = ActiveHabitsViewModel()
    let state = makeHomeState(habits: [
      makeHabit(id: "H1", completed: false),
      makeHabit(id: "H2", completed: true)
    ])
    vm.loadHabits(from: state)
    XCTAssertEqual(vm.habits.count, 2)
  }

  func testLoadHabitsFromNilState() {
    let vm = ActiveHabitsViewModel()
    vm.loadHabits(from: nil)
    XCTAssertTrue(vm.habits.isEmpty)
  }

  func testLoadHabitsFromStateWithNoHabits() {
    let vm = ActiveHabitsViewModel()
    let state = makeHomeState(habits: nil)
    vm.loadHabits(from: state)
    XCTAssertTrue(vm.habits.isEmpty)
  }

  // MARK: - Completion Rate

  func testCompletionRate() {
    let vm = ActiveHabitsViewModel()
    let state = makeHomeState(habits: [
      makeHabit(id: "H1", completed: true),
      makeHabit(id: "H2", completed: false),
      makeHabit(id: "H3", completed: true)
    ])
    vm.loadHabits(from: state)
    XCTAssertEqual(vm.completionRate, 2.0 / 3.0, accuracy: 0.001)
    XCTAssertEqual(vm.completedCount, 2)
  }

  func testCompletionRateEmpty() {
    let vm = ActiveHabitsViewModel()
    XCTAssertEqual(vm.completionRate, 0)
  }

  func testCompletionRateAllDone() {
    let vm = ActiveHabitsViewModel()
    let state = makeHomeState(habits: [
      makeHabit(id: "H1", completed: true),
      makeHabit(id: "H2", completed: true)
    ])
    vm.loadHabits(from: state)
    XCTAssertEqual(vm.completionRate, 1.0, accuracy: 0.001)
  }

  // MARK: - Is Completing

  func testIsCompletingInitially() {
    let vm = ActiveHabitsViewModel()
    XCTAssertFalse(vm.isCompleting("H1"))
  }

  // MARK: - Clear Methods

  func testClearCelebration() {
    let vm = ActiveHabitsViewModel()
    vm.clearCelebration()
    XCTAssertNil(vm.celebrationMessage)
  }

  func testClearError() {
    let vm = ActiveHabitsViewModel()
    vm.clearError()
    XCTAssertNil(vm.error)
  }

  // MARK: - ActiveHabit Extension

  func testWithCompletedToday() {
    let habit = makeHabit(id: "H1", completed: false)
    let updated = habit.withCompletedToday(true)
    XCTAssertEqual(updated.habitId, "H1")
    XCTAssertEqual(updated.completedToday, true)
    XCTAssertEqual(updated.progress?.completedToday, true)
    XCTAssertEqual(updated.title, habit.title)
    XCTAssertEqual(updated.description, habit.description)
    XCTAssertEqual(updated.lifecycleStatus, habit.lifecycleStatus)
  }

  func testWithCompletedTodayToggleBack() {
    let habit = makeHabit(id: "H1", completed: true)
    let updated = habit.withCompletedToday(false)
    XCTAssertEqual(updated.completedToday, false)
  }

  // MARK: - Helpers

  private func makeHabit(id: String, completed: Bool, title: String = "Test Habit") -> ActiveHabit {
    ActiveHabit(
      habitId: id,
      title: nil,
      description: title,
      status: nil,
      completedToday: nil,
      implementationIntention: HabitImplementationIntention(
        when: "After breakfast",
        what: title,
        whereField: "Kitchen"
      ),
      lifecycleStatus: "active",
      progress: HabitProgress(
        current: nil,
        target: nil,
        completedToday: completed,
        streakDays: 3,
        consistencyRate7d: 0.7
      )
    )
  }

  private func makeHomeState(habits: [ActiveHabit]?) -> HomeState {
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
      activeHabits: habits,
      bookend: nil,
      identityReinforcement: nil,
      proactiveSuggestion: nil,
      evidence: nil,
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
