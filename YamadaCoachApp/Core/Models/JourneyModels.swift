import Foundation

// MARK: - Today Snapshot (§8.2 Today Tab)

struct TodaySnapshot: Codable, Sendable {
    let mealsLogged: Int?
    let mealsTarget: Int?
    let habitsCompleted: Int?
    let habitsTotal: Int?
    let coachNote: String?
    let caloriesConsumed: Int?
    let caloriesTarget: Int?
    let macros: MacroSummary?
}

struct MacroSummary: Codable, Sendable {
    let proteinG: Double?
    let fatG: Double?
    let carbsG: Double?
    let proteinTarget: Double?
    let fatTarget: Double?
    let carbsTarget: Double?
}

// MARK: - Weekly Trends (§8.2 This Week Tab)

struct WeeklyTrends: Codable, Sendable {
    let days: [DayStatus]?
    let weeklyWin: String?
    let weeklyTip: String?
    let weightTrend: WeightTrend?
    let streakCurrent: Int?
}

struct DayStatus: Codable, Sendable, Identifiable {
    let dayLabel: String
    let logged: Bool?
    let habitsCompleted: Bool?
    let isToday: Bool?

    var id: String { dayLabel }
}

struct WeightTrend: Codable, Sendable {
    let direction: String?
    let changeLbs: Double?
    let periodDays: Int?
}

// MARK: - My Story (§8.2 My Story Tab)

struct MyStory: Codable, Sendable {
    let chapters: [StoryChapter]?
    let milestones: [Milestone]?
    let totalDaysActive: Int?
}

struct StoryChapter: Codable, Sendable, Identifiable {
    let chapterId: String
    let weekNumber: Int?
    let title: String?
    let narrative: String?
    let isCurrentWeek: Bool?

    var id: String { chapterId }
}

struct Milestone: Codable, Sendable, Identifiable {
    let milestoneId: String
    let title: String?
    let description: String?
    let achievedAt: String?
    let isAchieved: Bool?
    let progressCurrent: Int?
    let progressTarget: Int?

    var id: String { milestoneId }
}

// MARK: - Coach Memory (Settings §9.2)

struct CoachMemory: Codable, Sendable {
    let items: [CoachMemoryItem]?
    let lastUpdated: String?
}

struct CoachMemoryItem: Codable, Sendable, Identifiable {
    let memoryId: String
    let category: String?
    let content: String?
    let learnedAt: String?
    let source: String?

    var id: String { memoryId }
}
