import AppKit
import Foundation

@MainActor
final class AppViewModel: ObservableObject {
    @Published var liveResidual: Double = 0
    @Published var waveformSamples: [Double] = Array(repeating: 0, count: 64)

    @Published var settings: SettingsStore
    let stats: StatsStore
    let reaction: ReactionEngine

    let motion = CoreMotionManager()
    private let detection = SlapDetectionEngine()
    private let audio = AudioEngine()
    private let rage = RageModeController()
    private let overlays = OverlayController()
    private let triggers = TriggerActions()
    private let systemTriggers = SystemTriggerMonitor()

    private var displayLinkTimer: Timer?
    private var tuningTimer: Timer?
    private var lastTiltFire: TimeInterval = 0

    init() {
        let settings = SettingsStore()
        self.settings = settings
        self.stats = StatsStore()
        self.reaction = ReactionEngine(
            settings: settings,
            audio: audio,
            stats: stats,
            rage: rage,
            overlays: overlays,
            triggers: triggers
        )
        reaction.warmUpSounds()
        systemTriggers.start()
        wireSystemTriggers()
        startMotion()
        startDisplayLink()
        startTuningLoop()
    }

    func applyDetectionConfig() {
        detection.updateConfiguration { cfg in
            cfg.sensitivity = self.settings.sensitivity
            cfg.cooldown = self.settings.cooldownMilliseconds / 1000.0
            cfg.useCUSUM = self.settings.useCUSUM
            cfg.rageGain = self.rage.currentGain(isEnabled: self.settings.rageModeEnabled)
        }
    }

    private func wireSystemTriggers() {
        systemTriggers.onSleep = { [weak self] in
            guard let self, self.settings.lidReactEnabled, self.settings.isEnabled else { return }
            self.fireAuxiliaryImpact(kind: .tap)
        }
        systemTriggers.onWake = { [weak self] in
            guard let self, self.settings.lidReactEnabled, self.settings.isEnabled else { return }
            self.fireAuxiliaryImpact(kind: .slap)
        }
        systemTriggers.onACChanged = { [weak self] ac in
            guard let self, self.settings.powerReactEnabled, self.settings.isEnabled else { return }
            self.fireAuxiliaryImpact(kind: ac ? .tap : .slap)
        }
    }

    private func fireAuxiliaryImpact(kind: ImpactKind) {
        let level: IntensityLevel = kind == .hardSlap ? .four : .two
        let event = ImpactEvent(
            timestamp: Date().timeIntervalSince1970,
            kind: kind,
            intensity: level,
            peakMagnitude: 0.6,
            pulseWidth: 0.02,
            triggersAutomation: false
        )
        reaction.handleImpact(event)
    }

    private func startMotion() {
        motion.start { [weak self] acceleration, timestamp in
            guard let self else { return }
            let event = self.detection.process(acceleration: acceleration, timestamp: timestamp)
            let residual = self.detection.currentResidual()
            Task { @MainActor in
                self.liveResidual = residual
                if self.settings.tiltReactEnabled {
                    self.evaluateTilt(acceleration: acceleration)
                }
                if let event {
                    self.reaction.handleImpact(event)
                }
                self.reaction.handleLiveMagnitude(residual)
            }
        }
    }

    private func evaluateTilt(acceleration: AccelerationSample) {
        let gx = acceleration.x
        let gy = acceleration.y
        let gz = acceleration.z
        let mag = sqrt(gx * gx + gy * gy + gz * gz)
        guard mag > 0.1 else { return }
        let zFrac = abs(gz) / mag
        let tiltMetric = 1.0 - zFrac
        let now = Date().timeIntervalSince1970
        if tiltMetric > 0.38, now - lastTiltFire > 2.5 {
            lastTiltFire = now
            fireAuxiliaryImpact(kind: .tap)
        }
    }

    private func startDisplayLink() {
        displayLinkTimer?.invalidate()
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            let r = self.detection.currentResidual()
            self.waveformSamples.removeFirst()
            self.waveformSamples.append(min(1.0, r * 3.0))
        }
        displayLinkTimer = t
        RunLoop.main.add(t, forMode: .common)
    }

    private func startTuningLoop() {
        tuningTimer?.invalidate()
        applyDetectionConfig()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.applyDetectionConfig()
        }
        tuningTimer = t
        RunLoop.main.add(t, forMode: .common)
    }

    func resetCracks() {
        overlays.resetCracks()
    }
}
