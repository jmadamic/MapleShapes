import SwiftUI

@main
struct MapleShapesApp: App {
    @State private var settings = AppSettings()
    @State private var store = ProgressStore()
    @State private var speaker = Speaker()
    @State private var unlock = Unlock()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(settings)
                .environment(store)
                .environment(speaker)
                .environment(unlock)
                .tint(Theme.maple)
        }
    }
}
