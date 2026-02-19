import SwiftUI

/// Journey screen — Today / This Week / My Story tabs.
///
/// Per SSOT §8: 3 time horizons with narrative-first design.
struct JourneyView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = JourneyViewModel()
    @State private var selectedTab: JourneyTab = .today

    var body: some View {
        VStack(spacing: 0) {
            Picker("View", selection: $selectedTab) {
                ForEach(JourneyTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            switch selectedTab {
            case .today:
                todayContent
            case .week:
                weekContent
            case .story:
                storyContent
            case .science:
                scienceContent
            }
        }
        .navigationTitle("Journey")
        .task {
            await viewModel.loadData(appState: appState)
        }
        .onAppear {
            appState.eventLogger.logScreenView("journey", userId: appState.apiConfiguration.userId)
        }
        .onChange(of: selectedTab) {
            appState.eventLogger.logTabSwitch(tab: selectedTab.rawValue, userId: appState.apiConfiguration.userId)
        }
    }

    // MARK: - Tab Content

    @ViewBuilder
    private var todayContent: some View {
        if let snapshot = viewModel.todaySnapshot {
            TodaySnapshotContentView(snapshot: snapshot)
        } else if viewModel.isLoading {
            ProgressView("Loading...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView(
                "No data yet",
                systemImage: "chart.bar",
                description: Text("Log meals and complete habits to see your progress")
            )
        }
    }

    @ViewBuilder
    private var weekContent: some View {
        if let trends = viewModel.weeklyTrends {
            WeeklyTrendsContentView(trends: trends)
        } else if viewModel.isLoading {
            ProgressView("Loading...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView(
                "Coming soon",
                systemImage: "chart.line.uptrend.xyaxis",
                description: Text("Weekly trends will appear after your first full week")
            )
        }
    }

    @ViewBuilder
    private var scienceContent: some View {
        ScienceLibraryView()
    }

    @ViewBuilder
    private var storyContent: some View {
        if let story = viewModel.myStory {
            MyStoryContentView(story: story)
        } else if viewModel.isLoading {
            ProgressView("Loading...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView(
                "Your story begins",
                systemImage: "book",
                description: Text("AI-generated chapters of your health journey will appear here")
            )
        }
    }
}

// MARK: - JourneyTab

enum JourneyTab: String, CaseIterable, Identifiable {
    case today, week, story, science

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "Today"
        case .week: "This Week"
        case .story: "My Story"
        case .science: "Science"
        }
    }
}
