import SwiftUI

struct MenuBarRootView: View {
    @ObservedObject var model: AppViewModel
    @ObservedObject private var reaction: ReactionEngine
    @Environment(\.openWindow) private var openWindow
    @State private var onboardingStep = 0
    @State private var showOnboarding = false

    init(model: AppViewModel) {
        self.model = model
        _reaction = ObservedObject(wrappedValue: model.reaction)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            Divider().opacity(0.35)
            meter
            waveform
            stats
            toggles
            footer
        }
        .padding(16)
        .frame(width: 320)
        .onAppear {
            showOnboarding = !model.settings.onboardingCompleted
        }
        .onChange(of: model.settings.sensitivity) { _, _ in model.applyDetectionConfig() }
        .onChange(of: model.settings.cooldownMilliseconds) { _, _ in model.applyDetectionConfig() }
        .onChange(of: model.settings.useCUSUM) { _, _ in model.applyDetectionConfig() }
        .onChange(of: model.settings.rageModeEnabled) { _, _ in model.applyDetectionConfig() }
        .sheet(isPresented: $showOnboarding) {
            OnboardingFlow(settings: model.settings, step: $onboardingStep) {
                showOnboarding = false
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SlapMac")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                VStack(alignment: .leading, spacing: 1) {
                    Text(model.settings.personality.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if model.motion.usesDemoSource {
                        Text("Demo motion (no HID sensor)")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }
            Spacer()
            Toggle("", isOn: $model.settings.isEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    private var meter: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Intensity")
                    .font(.caption.weight(.semibold))
                Spacer()
                if let ev = reaction.lastEvent {
                    Text("\(ev.kind.rawValue.capitalized) · L\(ev.intensity.rawValue)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            IntensityMeterView(
                level: reaction.lastEvent?.intensity.rawValue ?? 0,
                liveNormalized: min(1, model.liveResidual * 2.8)
            )
        }
    }

    private var waveform: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Live motion")
                .font(.caption.weight(.semibold))
            WaveformPreview(samples: model.waveformSamples)
                .frame(height: 44)
                .padding(.horizontal, -2)
        }
    }

    private var stats: some View {
        HStack(spacing: 12) {
            statPill(title: "Slaps", value: "\(model.stats.totalSlaps)")
            statPill(title: "Hardest", value: String(format: "%.2f", model.stats.hardestPeak))
        }
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.05)))
    }

    private var toggles: some View {
        VStack(alignment: .leading, spacing: 10) {
            LabeledContent("Sensitivity") {
                Slider(value: $model.settings.sensitivity, in: 0.35...1.6)
                    .frame(width: 140)
            }
            LabeledContent("Volume") {
                Slider(value: $model.settings.masterVolume, in: 0...1)
                    .frame(width: 140)
            }
            Toggle("Rage mode", isOn: $model.settings.rageModeEnabled)
            Toggle("Screen shake", isOn: $model.settings.screenShakeEnabled)
            Toggle("Crack overlay", isOn: $model.settings.crackOverlayEnabled)
        }
        .font(.caption)
    }

    private var footer: some View {
        HStack {
            Button("Reset cracks") { model.resetCracks() }
                .buttonStyle(.borderless)
            Button("Welcome…") { openWindow(id: "launcher") }
                .buttonStyle(.borderless)
            Spacer()
            SettingsLink {
                Text("Settings…")
            }
            ShareLink(item: shareText) {
                Image(systemName: "square.and.arrow.up")
            }
        }
        .font(.caption)
    }

    private var shareText: String {
        "SlapMac · \(model.stats.totalSlaps) slaps · hardest \(String(format: "%.2f", model.stats.hardestPeak))"
    }
}
