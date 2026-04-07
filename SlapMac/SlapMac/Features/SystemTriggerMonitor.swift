import AppKit
import Foundation
import IOKit.ps

/// Observes sleep/wake and AC vs battery for optional reactions.
final class SystemTriggerMonitor {
    var onSleep: (() -> Void)?
    var onWake: (() -> Void)?
    var onACChanged: ((Bool) -> Void)?

    private var wasAC = false
    private var timer: Timer?

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.onSleep?()
        }
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.onWake?()
        }

        wasAC = isOnACPower()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            guard let self else { return }
            let ac = self.isOnACPower()
            if ac != self.wasAC {
                self.wasAC = ac
                self.onACChanged?(ac)
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func isOnACPower() -> Bool {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return false }
        guard let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else { return false }
        for src in list {
            guard let desc = IOPSGetPowerSourceDescription(blob, src)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            if let state = desc[kIOPSPowerSourceStateKey as String] as? String {
                return state == (kIOPSACPowerValue as String)
            }
        }
        return false
    }
}
