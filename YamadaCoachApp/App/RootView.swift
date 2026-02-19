import SwiftUI

/// Root view that switches between login, onboarding, and main tab navigation.
struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            if appState.showOnboarding {
                OnboardingView()
            } else if !appState.tokenManager.isAuthenticated {
                LoginView()
            } else {
                MainTabView()
            }
        }
    }
}

/// Main 4-tab navigation (Home / +Log / Coach / Journey).
///
/// Per §4.5: Log tab uses a prominent "+" button, Coach tab shows unread badge.
struct MainTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var state = appState

        TabView(selection: $state.selectedTab) {
            NavigationStack {
                HomeView()
            }
            .tabItem {
                Label(AppTab.home.title, systemImage: AppTab.home.icon)
            }
            .tag(AppTab.home)

            NavigationStack {
                MealLogView()
            }
            .tabItem {
                Label(AppTab.log.title, systemImage: AppTab.log.icon)
            }
            .tag(AppTab.log)

            NavigationStack {
                ChatView()
            }
            .tabItem {
                Label(AppTab.coach.title, systemImage: AppTab.coach.icon)
            }
            .tag(AppTab.coach)
            .badge(appState.unreadCoachMessages > 0 ? "\(appState.unreadCoachMessages)" : nil)

            NavigationStack {
                JourneyView()
            }
            .tabItem {
                Label(AppTab.journey.title, systemImage: AppTab.journey.icon)
            }
            .tag(AppTab.journey)
        }
        .sheet(isPresented: $state.showSettings) {
            SettingsView()
        }
        .onChange(of: state.selectedTab) {
            if state.selectedTab == .coach {
                state.unreadCoachMessages = 0
            }
        }
    }
}
