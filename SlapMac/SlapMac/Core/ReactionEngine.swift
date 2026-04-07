import Foundation
import SwiftUI

@MainActor
final class ReactionEngine: ObservableObject {
    @Published private(set) var lastLiveMagnitude: Double = 0
    @Published private(set) var lastEvent: ImpactEvent?

    private let settings: SettingsStore
    private let audio: AudioEngine
    private let stats: StatsStore
    private let rage: RageModeController
    private let overlays: OverlayController
    private let triggers: TriggerActions

    init(
        settings: SettingsStore,
        audio: AudioEngine,
        stats: StatsStore,
        rage: RageModeController,
        overlays: OverlayController,
        triggers: TriggerActions
    ) {
        self.settings = settings
        self.audio = audio
        self.stats = stats
        self.rage = rage
        self.overlays = overlays
        self.triggers = triggers
    }

    func warmUpSounds() {
        let p = settings.personality
        audio.preloadPersonalitySounds(p.defaultMemeSoundNames + p.secondarySoundNames)
        audio.preloadPersonalitySounds(settings.soundPack.soundNames(for: p))
    }

    func handleLiveMagnitude(_ value: Double) {
        lastLiveMagnitude = value
    }

    func handleImpact(_ event: ImpactEvent) {
        lastEvent = event
        guard settings.isEnabled else { return }

        if event.triggersAutomation {
            stats.recordSlap(peak: event.peakMagnitude)
            rage.registerHit()
        }

        let personality = settings.personality
        let pack = settings.soundPack

        if settings.customSoundURLs.isEmpty {
            audio.playImpact(
                primaryNames: pack.soundNames(for: personality),
                secondaryNames: pack.secondaryNames(for: personality),
                intensity: event.intensity,
                volume: Float(settings.masterVolume),
                randomize: settings.randomizeLayers
            )
        } else {
            audio.playCustomURLs(
                Array(settings.customSoundURLs.prefix(4)),
                intensity: event.intensity,
                volume: Float(settings.masterVolume)
            )
        }

        overlays.react(
            style: personality.reactionStyle,
            intensity: event.intensity,
            shakeEnabled: settings.screenShakeEnabled,
            crackEnabled: settings.crackOverlayEnabled
        )

        guard event.triggersAutomation else { return }

        triggers.performAll(
            shortcutName: settings.shortcutName,
            shellCommand: settings.shellCommand,
            toggleDarkMode: settings.toggleDarkModeOnImpact,
            skipMusic: settings.skipMusicOnImpact
        )
    }
}
