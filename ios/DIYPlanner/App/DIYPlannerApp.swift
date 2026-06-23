import SwiftUI

@main
struct DIYPlannerApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(appState)
                .task {
                    await appState.bootstrap()
                }
        }
    }
}
