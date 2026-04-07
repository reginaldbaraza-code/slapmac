import SwiftUI

@main
struct SlapMacApp: App {
    @StateObject private var model = AppViewModel()

    var body: some Scene {
        MenuBarExtra("SlapMac", systemImage: "hand.raised.fill") {
            MenuBarRootView(model: model)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsWindow(model: model)
        }
    }
}
