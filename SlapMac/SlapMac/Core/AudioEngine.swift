import AVFoundation
import AppKit
import Foundation

/// Preloads and plays layered, overlapping reactions with near-instant latency.
final class AudioEngine: NSObject {
    private var players: [AVAudioPlayer] = []
    private var nssoundCache: [String: NSSound] = [:]

    private let queue = DispatchQueue(label: "com.slapmac.audio", qos: .userInteractive)

    override init() {
        super.init()
    }

    func preloadPersonalitySounds(_ names: [String]) {
        queue.async {
            for name in names {
                if self.nssoundCache[name] == nil {
                    self.nssoundCache[name] = NSSound(named: name)
                }
            }
        }
    }

    /// Plays one or more layers: primary + optional secondary sting; picks randomly when multiple names provided.
    func playImpact(
        primaryNames: [String],
        secondaryNames: [String],
        intensity: IntensityLevel,
        volume: Float,
        randomize: Bool
    ) {
        queue.async {
            let v = max(0, min(1, volume))
            let boost = 0.65 + Double(intensity.rawValue) / 5.0 * 0.45

            func pick(_ arr: [String]) -> String? {
                guard !arr.isEmpty else { return nil }
                if randomize {
                    return arr.randomElement()
                }
                return arr.first
            }

            if let p = pick(primaryNames) {
                self.playNSSound(named: p, volume: Float(boost) * v)
            }
            if let s = pick(secondaryNames) {
                // Slight delay for layering (still feels instant)
                DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + 0.012) {
                    self.playNSSound(named: s, volume: Float(boost * 0.85) * v)
                }
            }
        }
    }

    func playCustomURLs(_ urls: [URL], intensity: IntensityLevel, volume: Float) {
        queue.async {
            let v = max(0, min(1, volume))
            let boost = 0.55 + Double(intensity.rawValue) / 5.0 * 0.5
            for (i, url) in urls.enumerated() {
                let delay = 0.015 * Double(i)
                DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + delay) {
                    do {
                        let p = try AVAudioPlayer(contentsOf: url)
                        p.volume = Float(boost) * v
                        p.prepareToPlay()
                        p.play()
                        self.retainPlayer(p)
                    } catch {
                        // Ignore corrupt user files
                    }
                }
            }
        }
    }

    private func playNSSound(named: String, volume: Float) {
        let sound: NSSound
        if let cached = nssoundCache[named] {
            sound = cached
        } else if let s = NSSound(named: named) {
            nssoundCache[named] = s
            sound = s
        } else {
            return
        }
        sound.volume = volume
        if !sound.isPlaying {
            sound.play()
        } else {
            // New instance for overlap
            if let copy = sound.copy() as? NSSound {
                copy.volume = volume
                copy.play()
            }
        }
    }

    private func retainPlayer(_ p: AVAudioPlayer) {
        players.append(p)
        if players.count > 32 {
            players.removeFirst(players.count - 32)
        }
    }
}
