import AppKit
import SwiftUI

/// Shown on launch so users discover the menu bar UI (LSUIElement hides the Dock and main window).
struct LauncherView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: "hand.raised.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 4) {
                    Text("SlapMac is running")
                        .font(.title2.weight(.semibold))
                    Text("Menu bar app")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Text("There is no Dock icon. Look at the top-right of your screen (near the clock and Control Center) for the hand icon labeled SlapMac. Click it to open the panel.")
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            Text("If you do not see it, your menu bar may be full — click the chevron to show hidden icons, or quit other menu bar apps.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                SettingsLink {
                    Text("Open Settings…")
                }
                .keyboardShortcut(",", modifiers: .command)

                Spacer()

                Button("OK") {
                    NSApp.keyWindow?.close()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 440)
        .onAppear {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
