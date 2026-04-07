import SwiftUI

struct IntensityMeterView: View {
    let level: Int
    let liveNormalized: Double

    private var clamped: Double {
        max(0, min(1, liveNormalized))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<6, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(fill(for: i))
                        .frame(height: 10)
                        .shadow(color: i <= level ? Color.accentColor.opacity(0.35) : .clear, radius: 4, y: 0)
                }
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: level)
            .animation(.easeOut(duration: 0.12), value: clamped)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.accentColor.opacity(0.35), .accentColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * clamped))
                }
            }
            .frame(height: 6)
        }
    }

    private func fill(for index: Int) -> Color {
        if index <= level {
            return Color.accentColor.opacity(0.15 + Double(index) * 0.14)
        }
        return Color.primary.opacity(0.08)
    }
}
