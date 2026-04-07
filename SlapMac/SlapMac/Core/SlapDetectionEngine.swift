import Foundation

/// Robust slap / tap detector with high-pass gravity removal, smoothing, peak picking, and cooldown.
final class SlapDetectionEngine {
    struct Configuration: Sendable {
        /// High-pass coefficient (closer to 1 = stronger DC removal).
        var highPassAlpha: Double = 0.92
        /// Moving average window for magnitude (samples).
        var smoothWindow: Int = 3
        /// Baseline noise tracker time constant (0...1), higher = slower baseline.
        var baselineAlpha: Double = 0.995
        /// Minimum prominence over baseline (m/s²) after scaling.
        var minProminence: Double = 0.35
        /// Maximum pulse width for a valid impact (seconds). Typing often produces longer rattling.
        var maxPulseWidth: TimeInterval = 0.09
        /// Minimum pulse width to avoid electrical glitches.
        var minPulseWidth: TimeInterval = 0.004
        /// Cooldown between accepted events.
        var cooldown: TimeInterval = 0.45
        /// Sensitivity multiplier (user). Higher = triggers easier.
        var sensitivity: Double = 1.0
        /// Rage mode adds extra gain on top of sensitivity.
        var rageGain: Double = 1.0
        /// CUSUM enabled for abrupt change detection (adds robustness on noisy desks).
        var useCUSUM: Bool = true
        /// MAD-based spike threshold multiplier.
        var madK: Double = 8.0
    }

    private var config = Configuration()

    private var hpX: Double = 0
    private var hpY: Double = 0
    private var hpZ: Double = 0
    private var prevX: Double = 0
    private var prevY: Double = 0
    private var prevZ: Double = 0

    private var magHistory: [Double] = []
    private var baseline: Double = 0
    private var lastSampleTime: TimeInterval?

    private var peakActive = false
    private var peakStart: TimeInterval = 0
    private var peakMax: Double = 0
    private var peakMaxTime: TimeInterval = 0

    private var lastEmitTime: TimeInterval = -1000

    // CUSUM change detection on |a_hp|
    private var cusumPos: Double = 0
    private var cusumNeg: Double = 0
    private let cusumDrift: Double = 0.02
    private let cusumThreshold: Double = 2.5

    // Rolling buffer for MAD / kurtosis-lite
    private var residualRing: [Double] = []
    private let residualCapacity = 64

    private let lock = NSLock()

    /// Latest high-pass residual magnitude for UI metering / waveform.
    private var lastResidual: Double = 0

    func currentResidual() -> Double {
        lock.lock()
        defer { lock.unlock() }
        return lastResidual
    }

    func updateConfiguration(_ block: (inout Configuration) -> Void) {
        lock.lock()
        block(&config)
        lock.unlock()
    }

    func reset() {
        lock.lock()
        hpX = 0; hpY = 0; hpZ = 0
        prevX = 0; prevY = 0; prevZ = 0
        magHistory.removeAll()
        baseline = 0
        lastSampleTime = nil
        peakActive = false
        cusumPos = 0; cusumNeg = 0
        residualRing.removeAll()
        lock.unlock()
    }

    /// Feed one accelerometer sample. Returns an impact if a discrete event is accepted.
    func process(acceleration: AccelerationSample, timestamp: TimeInterval) -> ImpactEvent? {
        lock.lock()
        defer { lock.unlock() }

        let dt: TimeInterval
        if let last = lastSampleTime {
            dt = max(1e-4, timestamp - last)
        } else {
            dt = 1.0 / 120.0
        }
        lastSampleTime = timestamp

        let a = config.highPassAlpha
        // High-pass: y[n] = a*(y[n-1] + x[n] - x[n-1])
        let nx = acceleration.x
        let ny = acceleration.y
        let nz = acceleration.z
        hpX = a * (hpX + nx - prevX)
        hpY = a * (hpY + ny - prevY)
        hpZ = a * (hpZ + nz - prevZ)
        prevX = nx; prevY = ny; prevZ = nz

        let mag = sqrt(hpX * hpX + hpY * hpY + hpZ * hpZ)
        magHistory.append(mag)
        if magHistory.count > config.smoothWindow {
            magHistory.removeFirst()
        }
        let smoothMag = magHistory.isEmpty ? mag : magHistory.reduce(0, +) / Double(magHistory.count)

        // Baseline of smoothed magnitude (slowly tracks quiet periods)
        baseline = config.baselineAlpha * baseline + (1 - config.baselineAlpha) * smoothMag
        let residual = max(0, smoothMag - baseline)
        lastResidual = residual

        updateResidualMAD(residual)
        let mad = medianAbsoluteDeviation()
        let spikeThreshold = max(config.minProminence * 0.5, mad * config.madK)

        // CUSUM on residual
        var cusumFire = false
        if config.useCUSUM {
            let drift = cusumDrift
            cusumPos = max(0, cusumPos + (residual - drift))
            cusumNeg = max(0, cusumNeg + (-residual - drift))
            if cusumPos > cusumThreshold || cusumNeg > cusumThreshold {
                cusumFire = true
                cusumPos = 0
                cusumNeg = 0
            }
        }

        let effectiveSens = max(0.25, config.sensitivity * config.rageGain)
        let threshold = max(config.minProminence, spikeThreshold) / effectiveSens
        let over = residual > threshold || (cusumFire && residual > threshold * 0.65)

        if over {
            if !peakActive {
                peakActive = true
                peakStart = timestamp
                peakMax = residual
                peakMaxTime = timestamp
            } else {
                if residual > peakMax {
                    peakMax = residual
                    peakMaxTime = timestamp
                }
                // Cancel overly long peaks (e.g. carrying laptop, sustained vibration)
                if timestamp - peakStart > config.maxPulseWidth * 2.5 {
                    peakActive = false
                }
            }
        } else if peakActive {
            // Falling edge: close peak
            let width = timestamp - peakStart
            peakActive = false
            if width >= config.minPulseWidth && width <= config.maxPulseWidth {
                let sinceLast = timestamp - lastEmitTime
                if sinceLast >= config.cooldown {
                    lastEmitTime = timestamp
                    let event = buildEvent(peakResidual: peakMax, pulseWidth: width, timestamp: peakMaxTime)
                    return event
                }
            }
        }

        return nil
    }

    private func buildEvent(peakResidual: Double, pulseWidth: TimeInterval, timestamp: TimeInterval) -> ImpactEvent {
        // Map residual to 0...1 using soft saturation (device-dependent; tuned for laptop chassis)
        let raw = peakResidual * 4.0
        let normalized = 1.0 - exp(-raw)
        let curved = pow(normalized, 0.85)
        let level = IntensityLevel.from(normalized: curved)

        let kind: ImpactKind
        switch peakResidual * config.sensitivity {
        case ..<0.55: kind = .tap
        case ..<1.25: kind = .slap
        default: kind = .hardSlap
        }

        return ImpactEvent(
            timestamp: timestamp,
            kind: kind,
            intensity: level,
            peakMagnitude: peakResidual,
            pulseWidth: pulseWidth,
            triggersAutomation: true
        )
    }

    private func updateResidualMAD(_ r: Double) {
        residualRing.append(r)
        if residualRing.count > residualCapacity {
            residualRing.removeFirst()
        }
    }

    private func medianAbsoluteDeviation() -> Double {
        guard !residualRing.isEmpty else { return 0.02 }
        let sorted = residualRing.sorted()
        let med = sorted[sorted.count / 2]
        let devs = sorted.map { abs($0 - med) }.sorted()
        let mad = devs[devs.count / 2]
        return max(1e-4, mad)
    }
}
