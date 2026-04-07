import SwiftUI

struct WaveformPreview: View {
    let samples: [Double]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { path in
                guard samples.count > 1 else { return }
                let step = w / CGFloat(samples.count - 1)
                for (i, v) in samples.enumerated() {
                    let x = CGFloat(i) * step
                    let y = h * (1 - CGFloat(v))
                    if i == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(
                LinearGradient(
                    colors: [.accentColor.opacity(0.4), .accentColor],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
            )
            .animation(.easeOut(duration: 0.08), value: samples)
        }
    }
}
