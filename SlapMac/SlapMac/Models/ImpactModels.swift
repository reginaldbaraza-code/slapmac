import Foundation

/// Normalized device acceleration sample (SI-ish units; high-pass filter removes static gravity).
struct AccelerationSample: Sendable {
    let x: Double
    let y: Double
    let z: Double
}

enum ImpactKind: String, CaseIterable, Codable, Sendable {
    case tap
    case slap
    case hardSlap
}

/// Discrete intensity bucket 0...5 for UI and sound mapping.
enum IntensityLevel: Int, CaseIterable, Codable, Sendable {
    case zero = 0
    case one
    case two
    case three
    case four
    case five

    static func from(normalized: Double) -> IntensityLevel {
        let x = max(0, min(1, normalized))
        let idx = Int(round(x * 5))
        return IntensityLevel(rawValue: idx) ?? .five
    }
}

struct ImpactEvent: Sendable {
    let timestamp: TimeInterval
    let kind: ImpactKind
    let intensity: IntensityLevel
    /// Peak high-pass acceleration magnitude (m/s² scale, device-dependent).
    let peakMagnitude: Double
    /// Estimated impulse duration in seconds (helps reject sustained typing noise).
    let pulseWidth: TimeInterval
    /// When false, play reactions only (no Shortcuts / shell / appearance / music).
    let triggersAutomation: Bool
}
