import Foundation

// swiftlint:disable file_length type_body_length
/// Provides realistic mock data for UI development and Claude Code verification.
///
/// Activated via launch argument `--mock-data`. All screens display
/// representative content without requiring a running backend.
#if DEBUG
  enum MockDataProvider {

    // MARK: - HomeState

    static var homeState: HomeState {
      HomeState(
        schemaVersion: "3.0",
        userId: "mock_user_001",
        locale: "US",
        timezone: "America/New_York",
        dateLocal: todayISO,
        coachingMaturityPhase: "active_coaching",
        trustStage: "building",
        greeting: Greeting(
          text: "Good morning, Alex! Ready for a great day?",
          timeContext: "morning",
          specialContext: nil
        ),
        todayFocusCard: FocusCard(
          cardType: "coach_feedback",
          priority: 1,
          content: [
            "text": .string(
              "You've been consistent with your protein intake this week. That's building a strong foundation for your goals."
            ),
            "tone": .string("warm_encouraging")
          ],
          actions: [
            CardAction(label: "Thanks!", eventType: "feedback_acknowledged", style: "primary"),
            CardAction(
              label: "Tell me more", eventType: "feedback_detail_requested", style: "secondary")
          ]
        ),
        focusCards: nil,
        activeHabits: [
          ActiveHabit(
            habitId: "H001",
            title: "Drink water with breakfast",
            description: "Start your day hydrated — before coffee",
            status: nil,
            completedToday: nil,
            implementationIntention: HabitImplementationIntention(
              when: "After breakfast",
              what: "Drink one glass of water",
              whereField: "Kitchen"
            ),
            lifecycleStatus: "active",
            progress: HabitProgress(
              current: nil,
              target: nil,
              completedToday: true,
              streakDays: 5,
              consistencyRate7d: 0.87
            )
          ),
          ActiveHabit(
            habitId: "H002",
            title: "Add one vegetable to lunch",
            description: "Any vegetable counts — even a side salad",
            status: nil,
            completedToday: nil,
            implementationIntention: HabitImplementationIntention(
              when: "At lunch",
              what: "Add one vegetable",
              whereField: "Work cafeteria"
            ),
            lifecycleStatus: "active",
            progress: HabitProgress(
              current: nil,
              target: nil,
              completedToday: false,
              streakDays: 3,
              consistencyRate7d: 0.57
            )
          ),
          ActiveHabit(
            habitId: "H003",
            title: "10-minute walk after dinner",
            description: "A gentle walk to aid digestion",
            status: nil,
            completedToday: nil,
            implementationIntention: HabitImplementationIntention(
              when: "After dinner",
              what: "Take a 10-minute walk",
              whereField: "Neighborhood"
            ),
            lifecycleStatus: "active",
            progress: HabitProgress(
              current: nil,
              target: nil,
              completedToday: false,
              streakDays: 4,
              consistencyRate7d: 0.71
            )
          )
        ],
        bookend: Bookend(
          type: "morning",
          highlightText: "Yesterday you logged 3 meals and completed 2 habits. Solid work!",
          tomorrowTip: nil,
          focusText: "Today's focus: Try adding that extra vegetable at lunch."
        ),
        identityReinforcement: IdentityReinforcement(
          enabled: true,
          currentIdentity: "someone who makes healthy choices",
          phase: "introduction"
        ),
        proactiveSuggestion: ProactiveSuggestion(
          type: "meal_prep",
          confidenceLevel: "medium",
          explanation: "Based on your pattern, you tend to skip lunch prep on Wednesdays.",
          text: "Want to plan a quick lunch for tomorrow?"
        ),
        evidence: Evidence(
          sourceIds: ["SRC-001", "SRC-002"],
          displayLayer: "hint",
          hintText: "Based on Harvard T.H. Chan School research",
          primarySource: EvidenceSource(
            sourceId: "SRC-001",
            institution: "Harvard T.H. Chan School of Public Health",
            institutionShort: "Harvard",
            claimSummary:
              "The Healthy Eating Plate emphasizes vegetables, whole grains, healthy protein, and healthy fats.",
            evidenceLevel: "strong",
            sourceUrl: "https://www.hsph.harvard.edu/nutritionsource/healthy-eating-plate/"
          ),
          additionalSources: [
            EvidenceSource(
              sourceId: "SRC-002",
              institution: "American Heart Association",
              institutionShort: "AHA",
              claimSummary:
                "A dietary pattern rich in fruits, vegetables, and whole grains supports cardiovascular health.",
              evidenceLevel: "strong"
            )
          ]
        ),
        onboardingState: OnboardingState(
          currentStep: nil,
          totalSteps: 7,
          completed: true
        ),
        mealsLogged: 2,
        mealsTarget: 3,
        streakDays: 7,
        weeklyTrend: "improving",
        consistencyRate: 0.875,
        skipDaysRemaining: 1,
        mealContext: MealContext(
          typicalBreakfastTime: "07:30",
          typicalLunchTime: "12:15",
          typicalDinnerTime: "18:45",
          lastMealTime: "12:15",
          mostCommonFoods: ["chicken", "rice", "salad", "oatmeal", "coffee"],
          mostCommonPlaces: ["home", "office"],
          mealTypeCounts7d: ["breakfast": 5, "lunch": 6, "dinner": 7],
          loggingStreak7d: 5,
          breakfastSkips7d: 2
        ),
        planState: PlanState(
          planVersion: 1,
          focusTag: "nutrition_basics",
          activePrimaryTodoInstanceId: "TODO-001"
        ),
        todos: TodoBundle(
          primary: TodoItem(
            todoInstanceId: "TODO-001",
            title: "Log your lunch",
            instruction: "Take a photo or describe what you ate",
            status: "active",
            type: "meal_log"
          ),
          secondary: [
            TodoItem(
              todoInstanceId: "TODO-002",
              title: "Check in with your coach",
              instruction: "Share how you're feeling about your progress",
              status: "pending",
              type: "check_in"
            )
          ],
          suggested: nil
        ),
        rewards: RewardWallet(
          coinsBalance: 340,
          xpBalance: 200,
          badgesUnlocked: [
            Badge(badgeId: "B001", name: "First Week Complete", earnedAt: "2026-02-10T10:00:00Z"),
            Badge(badgeId: "B002", name: "Hydration Hero", earnedAt: "2026-02-14T08:30:00Z")
          ],
          lastClaimedAt: nil
        ),
        signals: nil,
        coachResponse: CoachResponse(
          schemaVersion: "3.0",
          exposureId: "EXP-mock-001",
          message: CoachMessage(
            tone: "warm",
            blocks: [
              MessageBlock(
                kind: "text",
                text:
                  "Hey Alex! I noticed you've been really consistent this week. That's exactly the kind of momentum that builds lasting habits."
              )
            ]
          ),
          ask: nil,
          quickReplies: [
            QuickReply(label: "Tell me more", value: "more_detail"),
            QuickReply(label: "What should I focus on?", value: "next_focus")
          ],
          citations: [
            Citation(
              snippetId: "SNP-001", source: "Harvard Nutrition Source",
              url: "https://nutritionsource.hsph.harvard.edu/")
          ],
          safety: SafetyInfo(level: "normal", disclaimer: nil)
        ),
        stateMeta: StateMeta(
          generatedAt: nowISO,
          cache: CacheInfo(status: "miss", ttlSeconds: 300),
          performance: PerformanceInfo(latencyMs: 45, llmLatencyMs: 0)
        )
      )
    }

    // MARK: - Chat History

    static var chatHistory: [ChatHistoryMessage] {
      [
        ChatHistoryMessage(
          messageId: "MSG-001",
          role: "coach",
          content: "Welcome back, Alex! How did dinner go last night?",
          messageType: "text",
          exposureId: "EXP-001",
          institutionShort: nil,
          createdAt: yesterday(hours: 18, minutes: 30)
        ),
        ChatHistoryMessage(
          messageId: "MSG-002",
          role: "user",
          content: "It was good! I tried making grilled salmon with roasted vegetables.",
          messageType: "text",
          exposureId: nil,
          institutionShort: nil,
          createdAt: yesterday(hours: 18, minutes: 31)
        ),
        ChatHistoryMessage(
          messageId: "MSG-003",
          role: "coach",
          content:
            "That sounds delicious and really nutritious! Salmon is an excellent source of omega-3 fatty acids, and pairing it with vegetables is a great balanced approach. 🐟",
          messageType: "text",
          exposureId: "EXP-002",
          institutionShort: "AHA",
          createdAt: yesterday(hours: 18, minutes: 31)
        ),
        ChatHistoryMessage(
          messageId: "MSG-004",
          role: "user",
          content: "Thanks! I'm trying to cook more at home.",
          messageType: "text",
          exposureId: nil,
          institutionShort: nil,
          createdAt: yesterday(hours: 18, minutes: 32)
        ),
        ChatHistoryMessage(
          messageId: "MSG-005",
          role: "coach",
          content:
            "That's a wonderful goal. Home cooking gives you so much more control over ingredients and portions. Research from Harvard shows that people who cook at home tend to consume fewer calories overall. Would you like some quick recipe ideas for this week?",
          messageType: "text",
          exposureId: "EXP-003",
          institutionShort: "Harvard T.H. Chan",
          createdAt: yesterday(hours: 18, minutes: 33)
        ),
        ChatHistoryMessage(
          messageId: "MSG-006",
          role: "coach",
          content:
            "Good morning, Alex! Ready to tackle today? You're on a 5-day streak — let's keep that going! 💪",
          messageType: "text",
          exposureId: "EXP-004",
          institutionShort: nil,
          createdAt: today(hours: 8, minutes: 0)
        )
      ]
    }

    // MARK: - Onboarding State (incomplete)

    static var onboardingIncomplete: HomeState {
      let state = homeState
      return HomeState(
        schemaVersion: state.schemaVersion,
        userId: state.userId,
        locale: state.locale,
        timezone: state.timezone,
        dateLocal: state.dateLocal,
        coachingMaturityPhase: "onboarding",
        trustStage: "exploring",
        greeting: Greeting(text: "Welcome!", timeContext: "morning", specialContext: "first_visit"),
        todayFocusCard: nil,
        focusCards: nil,
        activeHabits: nil,
        bookend: nil,
        identityReinforcement: nil,
        proactiveSuggestion: nil,
        evidence: nil,
        onboardingState: OnboardingState(currentStep: 1, totalSteps: 7, completed: false),
        planState: nil,
        todos: nil,
        rewards: nil,
        signals: nil,
        coachResponse: nil,
        stateMeta: state.stateMeta
      )
    }

    // MARK: - Celebration mock

    static var celebrationHomeState: HomeState {
      HomeState(
        schemaVersion: "3.0",
        userId: "mock_user_001",
        locale: "US",
        timezone: "America/New_York",
        dateLocal: todayISO,
        coachingMaturityPhase: "active_coaching",
        trustStage: "established",
        greeting: Greeting(
          text: "What an incredible milestone, Alex!",
          timeContext: "anytime",
          specialContext: "celebration"
        ),
        todayFocusCard: FocusCard(
          cardType: "celebration",
          priority: 0,
          content: [
            "text": .string(
              "You just completed your first full week! 7 days of building healthier habits. You're proving that you're someone who follows through."
            ),
            "celebration_tier": .string("grand"),
            "milestone": .string("first_week_complete")
          ],
          actions: [
            CardAction(
              label: "Share my achievement", eventType: "celebration_shared", style: "primary"),
            CardAction(
              label: "Keep going!", eventType: "celebration_acknowledged", style: "secondary")
          ]
        ),
        focusCards: nil,
        activeHabits: MockDataProvider.homeState.activeHabits,
        bookend: nil,
        identityReinforcement: IdentityReinforcement(
          enabled: true,
          currentIdentity: "someone who follows through on commitments",
          phase: "reinforcement"
        ),
        proactiveSuggestion: nil,
        evidence: nil,
        onboardingState: OnboardingState(currentStep: nil, totalSteps: 7, completed: true),
        planState: nil,
        todos: nil,
        rewards: RewardWallet(
          coinsBalance: 500,
          xpBalance: 350,
          badgesUnlocked: [
            Badge(badgeId: "B001", name: "First Week Complete", earnedAt: todayISO),
            Badge(badgeId: "B002", name: "Hydration Hero", earnedAt: "2026-02-14T08:30:00Z"),
            Badge(badgeId: "B003", name: "Consistency Champion", earnedAt: todayISO)
          ],
          lastClaimedAt: nil
        ),
        signals: nil,
        coachResponse: nil,
        stateMeta: StateMeta(
          generatedAt: nowISO,
          cache: CacheInfo(status: "miss", ttlSeconds: 300),
          performance: PerformanceInfo(latencyMs: 30, llmLatencyMs: 0)
        )
      )
    }

    // MARK: - Evening Bookend

    static var eveningHomeState: HomeState {
      HomeState(
        schemaVersion: "3.0",
        userId: "mock_user_001",
        locale: "US",
        timezone: "America/New_York",
        dateLocal: todayISO,
        coachingMaturityPhase: "active_coaching",
        trustStage: "building",
        greeting: Greeting(
          text: "Great job today, Alex!",
          timeContext: "evening",
          specialContext: nil
        ),
        todayFocusCard: FocusCard(
          cardType: "habit",
          priority: 1,
          content: [
            "text": .string("You completed 2 out of 3 habits today. That's progress!"),
            "completed_count": .int(2),
            "total_count": .int(3)
          ],
          actions: nil
        ),
        focusCards: nil,
        activeHabits: [
          ActiveHabit(
            habitId: "H001", title: "Drink water with breakfast", description: nil,
            status: nil,
            completedToday: nil,
            implementationIntention: nil,
            lifecycleStatus: "active",
            progress: HabitProgress(
              current: nil,
              target: nil,
              completedToday: true,
              streakDays: 6,
              consistencyRate7d: 0.86
            )),
          ActiveHabit(
            habitId: "H002", title: "Add one vegetable to lunch", description: nil,
            status: nil,
            completedToday: nil,
            implementationIntention: nil,
            lifecycleStatus: "active",
            progress: HabitProgress(
              current: nil,
              target: nil,
              completedToday: true,
              streakDays: 4,
              consistencyRate7d: 0.57
            )),
          ActiveHabit(
            habitId: "H003", title: "10-minute walk after dinner", description: nil,
            status: nil,
            completedToday: nil,
            implementationIntention: nil,
            lifecycleStatus: "active",
            progress: HabitProgress(
              current: nil,
              target: nil,
              completedToday: false,
              streakDays: 4,
              consistencyRate7d: 0.57
            ))
        ],
        bookend: Bookend(
          type: "evening",
          highlightText: "Today: 3 meals logged, 2 habits done, 340 points earned.",
          tomorrowTip: "Tomorrow, try fitting in that post-dinner walk — even 5 minutes counts.",
          focusText: "Rest well tonight. You're building something great."
        ),
        identityReinforcement: nil,
        proactiveSuggestion: nil,
        evidence: nil,
        onboardingState: OnboardingState(currentStep: nil, totalSteps: 7, completed: true),
        planState: nil,
        todos: nil,
        rewards: RewardWallet(
          coinsBalance: 340, xpBalance: 200, badgesUnlocked: nil, lastClaimedAt: nil),
        signals: nil,
        coachResponse: nil,
        stateMeta: StateMeta(
          generatedAt: nowISO,
          cache: CacheInfo(status: "miss", ttlSeconds: 300),
          performance: PerformanceInfo(latencyMs: 35, llmLatencyMs: 0)
        )
      )
    }

    // MARK: - Journey

    static var todaySnapshot: TodaySnapshot {
      TodaySnapshot(
        mealsLogged: 2,
        mealsTarget: 3,
        habitsCompleted: 2,
        habitsTotal: 3,
        coachNote: "Great protein choices today! Keep it up.",
        caloriesConsumed: 1450,
        caloriesTarget: 1800,
        macros: MacroSummary(
          proteinG: 85,
          fatG: 45,
          carbsG: 160,
          proteinTarget: 120,
          fatTarget: 60,
          carbsTarget: 225
        )
      )
    }

    static var weeklyTrends: WeeklyTrends {
      WeeklyTrends(
        days: [
          DayStatus(dayLabel: "Mon", logged: true, habitsCompleted: true, isToday: false),
          DayStatus(dayLabel: "Tue", logged: true, habitsCompleted: true, isToday: false),
          DayStatus(dayLabel: "Wed", logged: true, habitsCompleted: false, isToday: false),
          DayStatus(
            dayLabel: "Thu", logged: false, habitsCompleted: false, isToday: false, isSkipDay: true,
            skipReason: "Busy day"),
          DayStatus(dayLabel: "Fri", logged: nil, habitsCompleted: nil, isToday: true),
          DayStatus(dayLabel: "Sat", logged: nil, habitsCompleted: nil, isToday: false),
          DayStatus(dayLabel: "Sun", logged: nil, habitsCompleted: nil, isToday: false)
        ],
        weeklyWin: "3-day veggie streak!",
        weeklyTip: "Fish hasn't appeared this week — try it once?",
        weightTrend: WeightTrend(direction: "down", changeLbs: -0.5, periodDays: 7),
        streakCurrent: 5,
        consistencyRate: 0.875,
        daysCompletedInWindow: 7,
        windowDays: 8,
        skipDaysRemaining: 1
      )
    }

    static var myStory: MyStory {
      MyStory(
        chapters: [
          StoryChapter(
            chapterId: "CH-004",
            weekNumber: 4,
            title: "The Breakthrough",
            narrative:
              "You started planning your dinners in advance — a sign of real mastery. Your protein consistency has been remarkable.",
            isCurrentWeek: true,
            chapterType: nil,
            narrativeArcType: "growth"
          ),
          StoryChapter(
            chapterId: "CH-003",
            weekNumber: 3,
            title: "Finding Your Rhythm",
            narrative:
              "This week you found a lunch routine that works. Three days of home-cooked meals was a turning point.",
            isCurrentWeek: false,
            chapterType: "recovery",
            narrativeArcType: "recovery"
          ),
          StoryChapter(
            chapterId: "CH-002b",
            weekNumber: 2,
            title: "A Brief Pause",
            narrative:
              "Life got busy and meals went untracked for a couple of days. That's part of the process — not a failure, just a pause in your story.",
            isCurrentWeek: false,
            chapterType: "setback",
            narrativeArcType: "reflection"
          ),
          StoryChapter(
            chapterId: "CH-002",
            weekNumber: 2,
            title: "Building Momentum",
            narrative:
              "You logged consistently and started adding vegetables to lunch. Small changes, big impact.",
            isCurrentWeek: false,
            chapterType: nil,
            narrativeArcType: "streak"
          ),
          StoryChapter(
            chapterId: "CH-001",
            weekNumber: 1,
            title: "The Beginning",
            narrative:
              "Your journey started with curiosity and openness. You completed your first full week of logging.",
            isCurrentWeek: false,
            chapterType: nil,
            narrativeArcType: "origin"
          )
        ],
        milestones: [
          Milestone(
            milestoneId: "MS-001", milestoneType: "first_log", title: "First Log",
            description: "Completed your first meal log", achievedAt: "2026-02-10",
            isAchieved: true, progressCurrent: nil, progressTarget: nil),
          Milestone(
            milestoneId: "MS-002", milestoneType: "3_day_streak", title: "3-Day Streak",
            description: "Logged 3 days in a row", achievedAt: "2026-02-12", isAchieved: true,
            progressCurrent: nil, progressTarget: nil),
          Milestone(
            milestoneId: "MS-003", milestoneType: "7_day_streak", title: "7-Day Streak",
            description: "A full week of consistency!", achievedAt: "2026-02-16", isAchieved: true,
            progressCurrent: nil, progressTarget: nil),
          Milestone(
            milestoneId: "MS-004", milestoneType: "30_day_streak", title: "30-Day Consistency",
            description: "30 days of building healthier habits", achievedAt: nil, isAchieved: false,
            progressCurrent: 22, progressTarget: 30)
        ],
        skillsGained: [
          SkillGrowth(
            skillId: "SK-001", name: "Meal Logging", level: 4, unlockedAt: "2026-02-12",
            description: "You consistently track meals without missing days."),
          SkillGrowth(
            skillId: "SK-002", name: "Protein Awareness", level: 3, unlockedAt: "2026-02-14",
            description: "You naturally pick protein-rich options at meals."),
          SkillGrowth(
            skillId: "SK-003", name: "Portion Estimation", level: 2, unlockedAt: "2026-02-16",
            description: "Getting better at eyeballing serving sizes.")
        ],
        totalDaysActive: 22
      )
    }

    // MARK: - Coach Memory

    static var coachMemory: CoachMemory {
      CoachMemory(
        userId: "dev_user_001",
        consent: MemoryConsent(
          preferences: true, episodic: true, wins: true, frictions: true, notes: true),
        items: CoachMemoryItems(
          preferences: [
            CoachMemoryItem(
              memoryId: "MEM-001", category: "preferences",
              content: "Prefers morning workouts over evening", learnedAt: "2026-02-11",
              source: "chat"),
            CoachMemoryItem(
              memoryId: "MEM-005", category: "preferences",
              content: "Dislikes being told to count calories precisely", learnedAt: "2026-02-13",
              source: "chat")
          ],
          episodic: [
            CoachMemoryItem(
              memoryId: "MEM-004", category: "episodic",
              content: "Usually eats lunch between 12-1pm", learnedAt: "2026-02-14",
              source: "meal_log")
          ],
          wins: [
            CoachMemoryItem(
              memoryId: "MEM-002", category: "wins", content: "Trying to eat more protein at lunch",
              learnedAt: "2026-02-12", source: "meal_log")
          ],
          frictions: nil,
          notes: [
            CoachMemoryItem(
              memoryId: "MEM-003", category: "notes", content: "Wants to lose 10 lbs by April",
              learnedAt: "2026-02-10", source: "onboarding")
          ]
        ),
        proposals: nil
      )
    }

    // MARK: - Profile

    static var userProfile: UserProfile {
      UserProfile(
        name: "Alex",
        age: 28,
        heightCm: 175,
        weightLbs: 165,
        goalWeightLbs: 155,
        activityLevel: "moderate",
        goal: "lose_weight"
      )
    }

    // MARK: - Meal Analysis

    static var mealAnalysisResponse: MealAnalysisResponse {
      MealAnalysisResponse(
        analysisId: "MOCK-MEAL-001",
        inputType: "image",
        mealTitle: "Grilled Chicken with Salad",
        totalDishes: 2,
        totalIngredients: 4,
        processingTimeSeconds: 12.5,
        dishes: [
          DishResult(
            dishName: "Grilled Chicken Breast",
            ingredients: [
              IngredientResult(
                ingredientName: "Chicken breast, grilled",
                vlmQuery: "grilled chicken breast",
                matchedDbDescription: "Chicken, broilers or fryers, breast, meat only, grilled",
                weightG: 150,
                nutritionPer100G: NutritionInfo(
                  calories: 165, protein: 31, fat: 3.6, carbs: 0, fiber: 0, sugar: 0, sodium: 74),
                calculatedNutrition: NutritionInfo(
                  calories: 248, protein: 46.5, fat: 5.4, carbs: 0, fiber: 0, sugar: 0, sodium: 111),
                sourceDb: "usda_fndds",
                fdcId: "167782",
                calculationNotes: ["Scaled from 100g base using factor 1.5"]
              )
            ],
            totalNutrition: NutritionInfo(
              calories: 248, protein: 46.5, fat: 5.4, carbs: 0, fiber: 0, sugar: 0, sodium: 111),
            calculationMetadata: CalculationMetadata(
              ingredientCount: 1, totalWeightG: 150, calculationMethod: "weight_based_scaling")
          ),
          DishResult(
            dishName: "Garden Salad",
            ingredients: [
              IngredientResult(
                ingredientName: "Mixed greens",
                vlmQuery: "mixed salad greens",
                matchedDbDescription: "Lettuce, green leaf, raw",
                weightG: 100,
                nutritionPer100G: NutritionInfo(
                  calories: 15, protein: 1.4, fat: 0.2, carbs: 2.9, fiber: 1.3, sugar: 0.8,
                  sodium: 28),
                calculatedNutrition: NutritionInfo(
                  calories: 15, protein: 1.4, fat: 0.2, carbs: 2.9, fiber: 1.3, sugar: 0.8,
                  sodium: 28),
                sourceDb: "usda_fndds",
                fdcId: "169247",
                calculationNotes: nil
              ),
              IngredientResult(
                ingredientName: "Cherry tomatoes",
                vlmQuery: "cherry tomatoes",
                matchedDbDescription: "Tomatoes, red, ripe, raw",
                weightG: 50,
                nutritionPer100G: NutritionInfo(
                  calories: 18, protein: 0.9, fat: 0.2, carbs: 3.9, fiber: 1.2, sugar: 2.6,
                  sodium: 5),
                calculatedNutrition: NutritionInfo(
                  calories: 9, protein: 0.45, fat: 0.1, carbs: 1.95, fiber: 0.6, sugar: 1.3,
                  sodium: 2.5),
                sourceDb: "usda_fndds",
                fdcId: "170457",
                calculationNotes: nil
              ),
              IngredientResult(
                ingredientName: "Olive oil dressing",
                vlmQuery: "olive oil dressing",
                matchedDbDescription: "Oil, olive, salad or cooking",
                weightG: 15,
                nutritionPer100G: NutritionInfo(
                  calories: 884, protein: 0, fat: 100, carbs: 0, fiber: 0, sugar: 0, sodium: 2),
                calculatedNutrition: NutritionInfo(
                  calories: 133, protein: 0, fat: 15, carbs: 0, fiber: 0, sugar: 0, sodium: 0.3),
                sourceDb: "usda_fndds",
                fdcId: "171413",
                calculationNotes: nil
              )
            ],
            totalNutrition: NutritionInfo(
              calories: 157, protein: 1.85, fat: 15.3, carbs: 4.85, fiber: 1.9, sugar: 2.1,
              sodium: 30.8),
            calculationMetadata: CalculationMetadata(
              ingredientCount: 3, totalWeightG: 165, calculationMethod: "weight_based_scaling")
          )
        ],
        totalNutrition: NutritionInfo(
          calories: 405, protein: 48.35, fat: 20.7, carbs: 4.85, fiber: 1.9, sugar: 2.1,
          sodium: 141.8),
        aiModelUsed: "Qwen/Qwen2-VL-72B-Instruct",
        matchRatePercent: 100,
        transcript: nil,
        warnings: []
      )
    }

    static var foodSearchResults: [FoodSearchResult] {
      [
        FoodSearchResult(
          fdcId: "167782",
          description: "Chicken, broilers or fryers, breast, meat only, grilled",
          mainName: "Chicken breast",
          descriptors: "grilled",
          source: "survey",
          score: 0.95,
          nutritionPer100G: NutritionInfo(
            calories: 165, protein: 31, fat: 3.6, carbs: 0, fiber: 0, sugar: 0, sodium: 74),
          availableUnits: [
            FoodUnit(
              name: "g", abbreviation: "g", gramsPerUnit: 1.0, originalDescription: "gram",
              isBaseUnit: true),
            FoodUnit(
              name: "oz", abbreviation: "oz", gramsPerUnit: 28.35, originalDescription: "ounce",
              isBaseUnit: false)
          ]
        ),
        FoodSearchResult(
          fdcId: "174608",
          description: "Rice, white, long-grain, regular, cooked",
          mainName: "White rice",
          descriptors: "cooked",
          source: "survey",
          score: 0.88,
          nutritionPer100G: NutritionInfo(
            calories: 130, protein: 2.7, fat: 0.3, carbs: 28, fiber: 0.4, sugar: 0, sodium: 1),
          availableUnits: [
            FoodUnit(
              name: "g", abbreviation: "g", gramsPerUnit: 1.0, originalDescription: "gram",
              isBaseUnit: true),
            FoodUnit(
              name: "cup", abbreviation: "cup", gramsPerUnit: 186.0,
              originalDescription: "1 cup, cooked", isBaseUnit: false)
          ]
        ),
        FoodSearchResult(
          fdcId: "170457",
          description: "Tomatoes, red, ripe, raw",
          mainName: "Tomatoes",
          descriptors: "raw",
          source: "foundation",
          score: 0.82,
          nutritionPer100G: NutritionInfo(
            calories: 18, protein: 0.9, fat: 0.2, carbs: 3.9, fiber: 1.2, sugar: 2.6, sodium: 5),
          availableUnits: nil
        ),
        FoodSearchResult(
          fdcId: "171413",
          description: "Oil, olive, salad or cooking",
          mainName: "Olive oil",
          descriptors: "salad or cooking",
          source: "foundation",
          score: 0.78,
          nutritionPer100G: NutritionInfo(
            calories: 884, protein: 0, fat: 100, carbs: 0, fiber: 0, sugar: 0, sodium: 2),
          availableUnits: nil
        )
      ]
    }

    // MARK: - Helpers

    private enum DeterministicKeys {
      static let referenceDateISO8601 = "snapshot_reference_date_iso8601"
    }

    private static var nowISO: String {
      formatISO8601(now)
    }

    private static var now: Date {
      let defaults = UserDefaults.standard
      if let fixedDate = defaults.string(forKey: DeterministicKeys.referenceDateISO8601) {
        if let date = parseISO8601(fixedDate) {
          return date
        }
      }
      return Date()
    }

    private static var calendar: Calendar {
      if UserDefaults.standard.string(forKey: DeterministicKeys.referenceDateISO8601) != nil {
        var deterministicCalendar = Calendar(identifier: .gregorian)
        deterministicCalendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return deterministicCalendar
      }
      return Calendar.current
    }

    private static var todayISO: String {
      nowISO
    }

    private static func yesterday(hours: Int, minutes: Int) -> String {
      var comps = calendar.dateComponents([.year, .month, .day], from: now)
      comps.day = (comps.day ?? 1) - 1
      comps.hour = hours
      comps.minute = minutes
      guard let date = calendar.date(from: comps) else { return nowISO }
      return formatISO8601(date)
    }

    private static func today(hours: Int, minutes: Int) -> String {
      var comps = calendar.dateComponents([.year, .month, .day], from: now)
      comps.hour = hours
      comps.minute = minutes
      guard let date = calendar.date(from: comps) else { return nowISO }
      return formatISO8601(date)
    }

    private static func parseISO8601(_ text: String) -> Date? {
      let formatter = ISO8601DateFormatter()
      formatter.formatOptions = [.withInternetDateTime]
      formatter.timeZone = TimeZone(secondsFromGMT: 0)
      return formatter.date(from: text)
    }

    private static func formatISO8601(_ date: Date) -> String {
      let formatter = ISO8601DateFormatter()
      formatter.formatOptions = [.withInternetDateTime]
      formatter.timeZone = TimeZone(secondsFromGMT: 0)
      return formatter.string(from: date)
    }
  }
#endif
// swiftlint:enable file_length type_body_length
