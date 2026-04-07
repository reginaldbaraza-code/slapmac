import SwiftUI

@main
struct SlapMacApp: App {
    @StateObject private var model = AppViewModel()

    var body: some Scene {
        Window("SlapMac", id: "launcher") {
            LauncherView(model: model)
        }
        .defaultPosition(.center)

        MenuBarExtra("SlapMac", systemImage: "hand.raised.fill") {
            MenuBarRootView(model: model)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsWindow(model: model)
        }
    }
}
