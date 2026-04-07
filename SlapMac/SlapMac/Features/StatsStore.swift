import Foundation

@MainActor
final class StatsStore: ObservableObject {
    @Published private(set) var totalSlaps: Int = 0
    @Published private(set) var hardestPeak: Double = 0
    @Published private(set) var lastPeak: Double = 0

    private enum Keys {
        static let total = "slap.stats.total"
        static let hardest = "slap.stats.hardest"
    }

    init() {
        let d = UserDefaults.standard
        totalSlaps = d.integer(forKey: Keys.total)
        hardestPeak = d.double(forKey: Keys.hardest)
    }

    func recordSlap(peak: Double) {
        lastPeak = peak
        totalSlaps += 1
        if peak > hardestPeak {
            hardestPeak = peak
        }
        let d = UserDefaults.standard
        d.set(totalSlaps, forKey: Keys.total)
        d.set(hardestPeak, forKey: Keys.hardest)
    }

    func reset() {
        totalSlaps = 0
        hardestPeak = 0
        lastPeak = 0
        let d = UserDefaults.standard
        d.set(0, forKey: Keys.total)
        d.set(0.0, forKey: Keys.hardest)
    }
}
