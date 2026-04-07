import AppKit
import QuartzCore

/// Full-screen transient overlay for shake and cumulative crack glass effect.
final class OverlayController {
    private var window: NSWindow?
    private let hostView = OverlayHostView(frame: .zero)
    private var crackAccum: CGFloat = 0

    func react(
        style: ReactionStyle,
        intensity: IntensityLevel,
        shakeEnabled: Bool,
        crackEnabled: Bool
    ) {
        DispatchQueue.main.async {
            self.ensureWindow()
            guard let window = self.window else { return }

            let amount = 4 + CGFloat(intensity.rawValue) * 3
            if shakeEnabled {
                self.hostView.applyShake(amount: amount, style: style)
            }
            if crackEnabled {
                let delta = 0.04 + CGFloat(intensity.rawValue) * 0.035
                self.crackAccum = min(0.92, self.crackAccum + delta)
                self.hostView.updateCrack(opacity: self.crackAccum)
            }
            window.orderFrontRegardless()
            window.isOpaque = false
            window.backgroundColor = .clear
            window.contentView?.isHidden = false
        }
    }

    func resetCracks() {
        DispatchQueue.main.async {
            self.crackAccum = 0
            self.hostView.clearCracks()
        }
    }

    private func ensureWindow() {
        if window != nil { return }
        guard let screen = NSScreen.main else { return }
        let frame = screen.frame
        let w = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        w.isReleasedWhenClosed = false
        w.level = .statusBar
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        w.backgroundColor = .clear
        w.isOpaque = false
        w.hasShadow = false
        w.ignoresMouseEvents = true
        hostView.frame = w.contentView?.bounds ?? frame
        hostView.autoresizingMask = [.width, .height]
        w.contentView = hostView
        self.window = w
    }
}

private final class OverlayHostView: NSView {
    private let crackLayer = CrackLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        crackLayer.frame = bounds
        crackLayer.zPosition = 500
        layer?.addSublayer(crackLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        crackLayer.frame = bounds
    }

    func applyShake(amount: CGFloat, style: ReactionStyle) {
        guard let layer else { return }
        let steps = style == .dramaticFlash ? 10 : 7
        var transforms: [CATransform3D] = [CATransform3DIdentity]
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps)
            let damping = 1.0 - t
            let dx = (CGFloat.random(in: -1...1)) * amount * damping
            let dy = (CGFloat.random(in: -1...1)) * amount * damping
            transforms.append(CATransform3DMakeTranslation(dx, dy, 0))
        }
        transforms.append(CATransform3DIdentity)
        let animation = CAKeyframeAnimation(keyPath: "transform")
        animation.values = transforms.map { NSValue(caTransform3D: $0) }
        animation.duration = style == .minimal ? 0.12 : 0.22
        animation.calculationMode = .cubic
        layer.add(animation, forKey: "shake")

        if style == .dramaticFlash {
            let flash = CABasicAnimation(keyPath: "backgroundColor")
            flash.fromValue = NSColor.white.withAlphaComponent(0.08).cgColor
            flash.toValue = NSColor.clear.cgColor
            flash.duration = 0.18
            layer.add(flash, forKey: "flash")
        }
    }

    func updateCrack(opacity: CGFloat) {
        crackLayer.addCrackSegment()
        crackLayer.opacity = Float(opacity)
        crackLayer.setNeedsDisplay()
    }

    func clearCracks() {
        crackLayer.reset()
    }
}

private final class CrackLayer: CALayer {
    private var segments: [CGPath] = []

    func addCrackSegment() {
        let w = bounds.width
        let h = bounds.height
        guard w > 4, h > 4 else { return }
        let path = CGMutablePath()
        let start = CGPoint(x: CGFloat.random(in: w * 0.2...w * 0.8), y: CGFloat.random(in: h * 0.2...h * 0.8))
        path.move(to: start)
        var p = start
        for _ in 0..<6 {
            p.x += CGFloat.random(in: -80...80)
            p.y += CGFloat.random(in: -80...80)
            p.x = max(0, min(w, p.x))
            p.y = max(0, min(h, p.y))
            path.addLine(to: p)
        }
        segments.append(path)
        setNeedsDisplay()
    }

    func reset() {
        segments.removeAll()
        opacity = 0
        setNeedsDisplay()
    }

    override func draw(in ctx: CGContext) {
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.55).cgColor)
        ctx.setLineWidth(1.2)
        for path in segments {
            ctx.addPath(path)
            ctx.strokePath()
        }
    }
}
