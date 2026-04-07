import AppKit
import Foundation
import IOKit.hid

/// Streams accelerometer samples. On macOS, `CMMotionManager` is unavailable; Apple Silicon MacBooks
/// expose the MEMS IMU via HID (vendor usage page `0xFF00`, usage `3`) with ~22-byte input reports.
/// Falls back to a **demo** source (noise + hotkey) when no device is present.
final class CoreMotionManager: ObservableObject {
    @Published private(set) var isAccelerometerAvailable: Bool = false
    @Published private(set) var lastAcceleration: AccelerationSample = .init(x: 0, y: 0, z: 0)
    @Published private(set) var usesDemoSource: Bool = false
    @Published private(set) var lastError: String?

    private var hidManager: IOHIDManager?
    private var monitored: [(device: IOHIDDevice, buffer: UnsafeMutablePointer<UInt8>)] = []
    private var demoTimer: Timer?
    private var eventMonitor: Any?
    private var baseTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()

    private var sampleHandler: (@Sendable (AccelerationSample, TimeInterval) -> Void)?

    deinit {
        stop()
    }

    func start(accelerometerHandler: @escaping @Sendable (AccelerationSample, TimeInterval) -> Void) {
        stop()
        sampleHandler = accelerometerHandler
        baseTime = CFAbsoluteTimeGetCurrent()
        usesDemoSource = false
        lastError = nil

        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [
            kIOHIDDeviceUsagePageKey as String: 0xFF00,
            kIOHIDDeviceUsageKey as String: 3
        ]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        let matchCallback: IOHIDDeviceCallback = { context, _, _, device in
            guard let context else { return }
            let me = Unmanaged<CoreMotionManager>.fromOpaque(context).takeUnretainedValue()
            me.attachHIDDevice(device)
        }
        let removalCallback: IOHIDDeviceCallback = { context, _, _, device in
            guard let context else { return }
            let me = Unmanaged<CoreMotionManager>.fromOpaque(context).takeUnretainedValue()
            me.detachHIDDevice(device)
        }

        IOHIDManagerRegisterDeviceMatchingCallback(manager, matchCallback, selfPtr)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, removalCallback, selfPtr)

        guard let loop = CFRunLoopGetMain() else {
            lastError = "No main run loop"
            startDemoSource()
            return
        }
        IOHIDManagerScheduleWithRunLoop(manager, loop, CFRunLoopMode.commonModes.rawValue)

        let openStatus = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openStatus == kIOReturnSuccess else {
            lastError = "IOHIDManagerOpen failed (\(openStatus))"
            startDemoSource()
            return
        }

        hidManager = manager

        if let setRef = IOHIDManagerCopyDevices(manager) {
            for obj in (setRef as NSSet).allObjects {
                // IOHIDManagerCopyDevices returns IOHIDDeviceRef elements.
                attachHIDDevice(obj as! IOHIDDevice)
            }
        }

        if !monitored.isEmpty {
            isAccelerometerAvailable = true
        } else {
            lastError = "No HID accelerometer matched (not Apple Silicon laptop?)"
            startDemoSource()
        }

        installHotkeyMonitor()
    }

    func stop() {
        sampleHandler = nil
        demoTimer?.invalidate()
        demoTimer = nil
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        let mainLoop = CFRunLoopGetMain()
        for entry in monitored {
            if let loop = mainLoop {
                IOHIDDeviceUnscheduleFromRunLoop(entry.device, loop, CFRunLoopMode.commonModes.rawValue)
            }
            entry.buffer.deallocate()
        }
        monitored.removeAll()
        if let manager = hidManager, let loop = mainLoop {
            IOHIDManagerUnscheduleFromRunLoop(manager, loop, CFRunLoopMode.commonModes.rawValue)
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        hidManager = nil
        isAccelerometerAvailable = false
        usesDemoSource = false
    }

    private func attachHIDDevice(_ device: IOHIDDevice) {
        guard hidManager != nil else { return }
        if monitored.contains(where: { $0.device == device }) { return }
        let reportSize: CFIndex = 22
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: Int(reportSize))
        buffer.initialize(repeating: 0, count: Int(reportSize))

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        let reportCallback: IOHIDReportCallback = { context, _, _, _, _, report, reportLength in
            guard let context, reportLength >= 14 else { return }
            let me = Unmanaged<CoreMotionManager>.fromOpaque(context).takeUnretainedValue()
            me.parseReport(pointer: report, length: reportLength)
        }

        IOHIDDeviceRegisterInputReportCallback(device, buffer, reportSize, reportCallback, selfPtr)
        if let loop = CFRunLoopGetMain() {
            IOHIDDeviceScheduleWithRunLoop(device, loop, CFRunLoopMode.commonModes.rawValue)
        }
        monitored.append((device, buffer))
        DispatchQueue.main.async {
            self.isAccelerometerAvailable = true
            self.usesDemoSource = false
        }
    }

    private func detachHIDDevice(_ device: IOHIDDevice) {
        if let idx = monitored.firstIndex(where: { $0.device == device }) {
            let entry = monitored.remove(at: idx)
            if let loop = CFRunLoopGetMain() {
                IOHIDDeviceUnscheduleFromRunLoop(device, loop, CFRunLoopMode.commonModes.rawValue)
            }
            entry.buffer.deallocate()
        }
    }

    private func parseReport(pointer: UnsafeMutablePointer<UInt8>, length: CFIndex) {
        guard length >= 15 else { return }
        let data = Data(bytes: pointer, count: min(Int(length), 64))
        guard data.count >= 15 else { return }
        let x = readInt32LE(data, offset: 6)
        let y = readInt32LE(data, offset: 10)
        let z = readInt32LE(data, offset: 14)
        // Driver reports fixed-point g; scale to rough m/s² for the slap engine.
        let g: Double = 9.80665
        let sx = Double(x) / 65_536.0 * g
        let sy = Double(y) / 65_536.0 * g
        let sz = Double(z) / 65_536.0 * g
        let sample = AccelerationSample(x: sx, y: sy, z: sz)
        let t = CFAbsoluteTimeGetCurrent() - baseTime
        DispatchQueue.main.async {
            self.lastAcceleration = sample
        }
        sampleHandler?(sample, t)
    }

    private func readInt32LE(_ data: Data, offset: Int) -> Int32 {
        guard data.count >= offset + 4 else { return 0 }
        let sub = data.subdata(in: offset..<(offset + 4))
        return sub.withUnsafeBytes { raw in
            Int32(littleEndian: raw.load(as: Int32.self))
        }
    }

    private func startDemoSource() {
        usesDemoSource = true
        isAccelerometerAvailable = true
        let t = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            let n = 0.02 * sin(CFAbsoluteTimeGetCurrent() * 30)
            let sample = AccelerationSample(x: n, y: -n * 0.7, z: 9.80665 + n * 0.1)
            let ts = CFAbsoluteTimeGetCurrent() - self.baseTime
            DispatchQueue.main.async {
                self.lastAcceleration = sample
            }
            self.sampleHandler?(sample, ts)
        }
        demoTimer = t
        RunLoop.main.add(t, forMode: .common)
    }

    private func installHotkeyMonitor() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            // ⌥⌘S injects a synthetic impact-sized spike for demos / testing.
            if event.modifierFlags.contains([.option, .command]), event.charactersIgnoringModifiers?.lowercased() == "s" {
                let spike = AccelerationSample(x: 18, y: -12, z: 4)
                let ts = CFAbsoluteTimeGetCurrent() - self.baseTime
                self.sampleHandler?(spike, ts)
                return nil
            }
            return event
        }
    }
}
