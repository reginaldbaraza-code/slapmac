import AppKit
import Foundation

/// Executes user-configurable side effects when an impact fires.
final class TriggerActions {
    func performAll(
        shortcutName: String,
        shellCommand: String,
        toggleDarkMode: Bool,
        skipMusic: Bool
    ) {
        if !shortcutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            runShortcut(named: shortcutName)
        }
        if !shellCommand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            runShell(shellCommand)
        }
        if toggleDarkMode {
            toggleAppearance()
        }
        if skipMusic {
            skipToNextTrack()
        }
    }

    private func runShortcut(named name: String) {
        let safe = name.replacingOccurrences(of: "\"", with: "\\\"")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        task.arguments = ["run", safe]
        task.standardOutput = Pipe()
        task.standardError = Pipe()
        try? task.run()
    }

    private func runShell(_ command: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/zsh")
        task.arguments = ["-lc", command]
        task.standardOutput = Pipe()
        task.standardError = Pipe()
        try? task.run()
    }

    private func toggleAppearance() {
        DispatchQueue.main.async {
            if #available(macOS 11.0, *) {
                let mode = NSApp.effectiveAppearance.name
                let next: NSAppearance.Name = mode == .darkAqua ? .aqua : .darkAqua
                NSApp.appearance = NSAppearance(named: next)
            }
        }
    }

    private func skipToNextTrack() {
        let script = """
        if application "Music" is running then
            tell application "Music" to next track
        else if application "Spotify" is running then
            tell application "Spotify" to next track
        end if
        """
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", script]
        task.standardOutput = Pipe()
        task.standardError = Pipe()
        try? task.run()
    }
}
