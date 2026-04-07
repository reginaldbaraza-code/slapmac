import SwiftUI

struct ShareCardView: View {
    let totalSlaps: Int
    let hardest: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("SlapMac")
                .font(.system(size: 22, weight: .bold, design: .rounded))
            HStack(spacing: 24) {
                stat(title: "Total slaps", value: "\(totalSlaps)")
                stat(title: "Hardest peak", value: String(format: "%.2f", hardest))
            }
            Text("Made on a real MacBook. Obviously.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 420)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }

    private func stat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
        }
    }
}
