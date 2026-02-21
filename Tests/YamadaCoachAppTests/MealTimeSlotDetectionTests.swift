import XCTest

@testable import YamadaCoachApp

@MainActor
final class MealTimeSlotDetectionTests: XCTestCase {
  private let referenceDateKey = "snapshot_reference_date_iso8601"

  override func tearDown() {
    UserDefaults.standard.removeObject(forKey: referenceDateKey)
    super.tearDown()
  }

  func testDetectDynamicSelectsClosestSlotWithin90Minutes() {
    let context = MealContext(
      typicalBreakfastTime: "07:30",
      typicalLunchTime: "12:15",
      typicalDinnerTime: "18:45",
      lastMealTime: nil,
      mostCommonFoods: nil,
      mostCommonPlaces: nil,
      mealTypeCounts7d: nil,
      loggingStreak7d: nil,
      breakfastSkips7d: nil
    )

    let nearLunch = makeDate(hour: 11, minute: 40)
    XCTAssertEqual(MealTimeSlot.detectDynamic(from: context, at: nearLunch), .lunch)
  }

  func testDetectDynamicFallsBackToClockWhenOutside90Minutes() {
    let context = MealContext(
      typicalBreakfastTime: "07:00",
      typicalLunchTime: "12:00",
      typicalDinnerTime: "19:00",
      lastMealTime: nil,
      mostCommonFoods: nil,
      mostCommonPlaces: nil,
      mealTypeCounts7d: nil,
      loggingStreak7d: nil,
      breakfastSkips7d: nil
    )

    let farFromAllSlots = makeDate(hour: 3, minute: 30)
    XCTAssertEqual(MealTimeSlot.detectDynamic(from: context, at: farFromAllSlots), .snack)
  }

  func testDetectDynamicIgnoresInvalidTypicalTimes() {
    let context = MealContext(
      typicalBreakfastTime: "invalid",
      typicalLunchTime: "12:00",
      typicalDinnerTime: nil,
      lastMealTime: nil,
      mostCommonFoods: nil,
      mostCommonPlaces: nil,
      mealTypeCounts7d: nil,
      loggingStreak7d: nil,
      breakfastSkips7d: nil
    )

    let nearLunch = makeDate(hour: 11, minute: 30)
    XCTAssertEqual(MealTimeSlot.detectDynamic(from: context, at: nearLunch), .lunch)
  }

  func testDetectFromClockUsesDeterministicReferenceDate() {
    let formatter = ISO8601DateFormatter()
    formatter.timeZone = .current
    let deterministicDate = makeDate(hour: 11, minute: 0)
    UserDefaults.standard.set(
      formatter.string(from: deterministicDate),
      forKey: referenceDateKey
    )

    XCTAssertEqual(MealTimeSlot.detectFromClock(), .lunch)
  }

  private func makeDate(hour: Int, minute: Int) -> Date {
    var components = DateComponents()
    components.year = 2026
    components.month = 2
    components.day = 21
    components.hour = hour
    components.minute = minute
    components.second = 0
    components.timeZone = .current
    return Calendar(identifier: .gregorian).date(from: components)!
  }
}
