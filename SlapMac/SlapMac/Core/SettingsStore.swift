import AppKit
import Foundation

enum SoundPackKind: String, CaseIterable, Identifiable, Codable {
    case meme
    case uiSounds
    case voice

    var id: String { rawValue }

    var title: String {
        switch self {
        case .meme: return "Meme pack"
        case .uiSounds: return "UI sounds"
        case .voice: return "Voice reactions"
        }
    }

    func soundNames(for personality: PersonalityPreset) -> [String] {
        switch self {
        case .meme:
            return personality.defaultMemeSoundNames
        case .uiSounds:
            return ["Tink", "Pop", "Submarine", "Purr", "Glass"]
        case .voice:
            // Placeholder system sounds; replace with bundled voice assets in a shipping build.
            return ["Frog", "Hero", "Blow", "Sosumi"]
        }
    }

    func secondaryNames(for personality: PersonalityPreset) -> [String] {
        switch self {
        case .meme: return personality.secondarySoundNames
        case .uiSounds: return ["Morse", "Ping"]
        case .voice: return ["Crystal", "Purr"]
        }
    }
}

@MainActor
final class SettingsStore: ObservableObject {
    @Published var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: Keys.enabled) }
    }

    @Published var sensitivity: Double {
        didSet { UserDefaults.standard.set(sensitivity, forKey: Keys.sensitivity) }
    }

    @Published var masterVolume: Double {
        didSet { UserDefaults.standard.set(masterVolume, forKey: Keys.volume) }
    }

    @Published var personality: PersonalityPreset {
        didSet { UserDefaults.standard.set(personality.rawValue, forKey: Keys.personality) }
    }

    @Published var soundPack: SoundPackKind {
        didSet { UserDefaults.standard.set(soundPack.rawValue, forKey: Keys.soundPack) }
    }

    @Published var cooldownMilliseconds: Double {
        didSet { UserDefaults.standard.set(cooldownMilliseconds, forKey: Keys.cooldown) }
    }

    @Published var screenShakeEnabled: Bool {
        didSet { UserDefaults.standard.set(screenShakeEnabled, forKey: Keys.shake) }
    }

    @Published var crackOverlayEnabled: Bool {
        didSet { UserDefaults.standard.set(crackOverlayEnabled, forKey: Keys.crack) }
    }

    @Published var randomizeLayers: Bool {
        didSet { UserDefaults.standard.set(randomizeLayers, forKey: Keys.randomize) }
    }

    @Published var rageModeEnabled: Bool {
        didSet { UserDefaults.standard.set(rageModeEnabled, forKey: Keys.rage) }
    }

    @Published var useCUSUM: Bool {
        didSet { UserDefaults.standard.set(useCUSUM, forKey: Keys.cusum) }
    }

    @Published var onboardingCompleted: Bool {
        didSet { UserDefaults.standard.set(onboardingCompleted, forKey: Keys.onboardingDone) }
    }

    @Published var shortcutName: String {
        didSet { UserDefaults.standard.set(shortcutName, forKey: Keys.shortcut) }
    }

    @Published var shellCommand: String {
        didSet { UserDefaults.standard.set(shellCommand, forKey: Keys.shell) }
    }

    @Published var toggleDarkModeOnImpact: Bool {
        didSet { UserDefaults.standard.set(toggleDarkModeOnImpact, forKey: Keys.darkToggle) }
    }

    @Published var skipMusicOnImpact: Bool {
        didSet { UserDefaults.standard.set(skipMusicOnImpact, forKey: Keys.skipMusic) }
    }

    @Published var lidReactEnabled: Bool {
        didSet { UserDefaults.standard.set(lidReactEnabled, forKey: Keys.lid) }
    }

    @Published var powerReactEnabled: Bool {
        didSet { UserDefaults.standard.set(powerReactEnabled, forKey: Keys.power) }
    }

    @Published var tiltReactEnabled: Bool {
        didSet { UserDefaults.standard.set(tiltReactEnabled, forKey: Keys.tilt) }
    }

    @Published var aiPackPrompt: String {
        didSet { UserDefaults.standard.set(aiPackPrompt, forKey: Keys.aiPrompt) }
    }

    /// Stored as bookmark strings for sandbox-friendly reopening (app is non-sandboxed but keeps pattern).
    @Published private(set) var customSoundURLs: [URL] = []

    private enum Keys {
        static let enabled = "slap.enabled"
        static let sensitivity = "slap.sensitivity"
        static let volume = "slap.volume"
        static let personality = "slap.personality"
        static let soundPack = "slap.soundPack"
        static let cooldown = "slap.cooldown"
        static let shake = "slap.shake"
        static let crack = "slap.crack"
        static let randomize = "slap.randomize"
        static let rage = "slap.rage"
        static let cusum = "slap.cusum"
        static let onboardingDone = "slap.onboarding"
        static let shortcut = "slap.shortcut"
        static let shell = "slap.shell"
        static let darkToggle = "slap.dark"
        static let skipMusic = "slap.skip"
        static let lid = "slap.lid"
        static let power = "slap.power"
        static let tilt = "slap.tilt"
        static let aiPrompt = "slap.aiPrompt"
        static let customSounds = "slap.customSounds"
    }

    init() {
        let d = UserDefaults.standard
        isEnabled = d.object(forKey: Keys.enabled) as? Bool ?? true
        sensitivity = d.object(forKey: Keys.sensitivity) as? Double ?? 0.85
        masterVolume = d.object(forKey: Keys.volume) as? Double ?? 0.9
        personality = PersonalityPreset(rawValue: d.string(forKey: Keys.personality) ?? "") ?? .funny
        soundPack = SoundPackKind(rawValue: d.string(forKey: Keys.soundPack) ?? "") ?? .meme
        cooldownMilliseconds = d.object(forKey: Keys.cooldown) as? Double ?? 520
        screenShakeEnabled = d.object(forKey: Keys.shake) as? Bool ?? true
        crackOverlayEnabled = d.object(forKey: Keys.crack) as? Bool ?? true
        randomizeLayers = d.object(forKey: Keys.randomize) as? Bool ?? true
        rageModeEnabled = d.object(forKey: Keys.rage) as? Bool ?? false
        useCUSUM = d.object(forKey: Keys.cusum) as? Bool ?? true
        onboardingCompleted = d.object(forKey: Keys.onboardingDone) as? Bool ?? false
        shortcutName = d.string(forKey: Keys.shortcut) ?? ""
        shellCommand = d.string(forKey: Keys.shell) ?? ""
        toggleDarkModeOnImpact = d.object(forKey: Keys.darkToggle) as? Bool ?? false
        skipMusicOnImpact = d.object(forKey: Keys.skipMusic) as? Bool ?? false
        lidReactEnabled = d.object(forKey: Keys.lid) as? Bool ?? false
        powerReactEnabled = d.object(forKey: Keys.power) as? Bool ?? false
        tiltReactEnabled = d.object(forKey: Keys.tilt) as? Bool ?? false
        aiPackPrompt = d.string(forKey: Keys.aiPrompt) ?? "funny office sounds"

        if let data = d.data(forKey: Keys.customSounds),
           let urls = try? JSONDecoder().decode([String].self, from: data) {
            customSoundURLs = urls.compactMap { URL(string: $0) }
        }
    }

    var customSoundsDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("SlapMac/Sounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func addCustomSounds(from urls: [URL]) {
        var next = customSoundURLs
        for url in urls {
            let ext = url.pathExtension.lowercased()
            guard ["mp3", "wav", "aiff", "aif", "m4a"].contains(ext) else { continue }
            let dest = customSoundsDirectory.appendingPathComponent(url.lastPathComponent)
            do {
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.copyItem(at: url, to: dest)
                next.append(dest)
            } catch {
                continue
            }
        }
        customSoundURLs = next
        persistCustomURLs()
    }

    func removeCustomSound(at url: URL) {
        customSoundURLs.removeAll { $0 == url }
        try? FileManager.default.removeItem(at: url)
        persistCustomURLs()
    }

    private func persistCustomURLs() {
        let strs = customSoundURLs.map(\.absoluteString)
        if let data = try? JSONEncoder().encode(strs) {
            UserDefaults.standard.set(data, forKey: Keys.customSounds)
        }
    }
}
