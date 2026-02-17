import SwiftUI

@main
struct YamadaCoachApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .onOpenURL { url in
                    appState.handleDeepLink(url)
                }
        }
    }
}
