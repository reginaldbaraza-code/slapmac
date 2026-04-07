import Foundation

/// Escalates effective sensitivity when slaps arrive in quick succession.
final class RageModeController {
    private var hitTimes: [TimeInterval] = []
    private let window: TimeInterval = 6.0
    private let maxGain: Double = 1.55

    func registerHit(at time: TimeInterval = Date().timeIntervalSince1970) {
        hitTimes.append(time)
        hitTimes.removeAll { time - $0 > window }
    }

    func currentGain(isEnabled: Bool) -> Double {
        guard isEnabled else { return 1.0 }
        let n = hitTimes.count
        if n <= 2 { return 1.0 }
        let t = Double(n - 2) / 12.0
        return min(maxGain, 1.0 + t * (maxGain - 1.0))
    }

    func reset() {
        hitTimes.removeAll()
    }
}
