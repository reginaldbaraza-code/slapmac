import SwiftUI

struct OnboardingFlow: View {
    @ObservedObject var settings: SettingsStore
    @Binding var step: Int
    let onFinish: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Welcome to SlapMac")
                .font(.system(size: 24, weight: .bold, design: .rounded))

            Group {
                switch step {
                case 0: step1
                case 1: step2
                default: step3
                }
            }
            .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
            .animation(.spring(response: 0.45, dampingFraction: 0.82), value: step)

            HStack {
                if step > 0 {
                    Button("Back") { withAnimation(.spring()) { step -= 1 } }
                        .keyboardShortcut(.cancelAction)
                }
                Spacer()
                if step < 2 {
                    Button("Continue") { withAnimation(.spring()) { step += 1 } }
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("Start") {
                        settings.onboardingCompleted = true
                        onFinish()
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(28)
        .frame(width: 460)
    }

    private var step1: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Tap your Mac", systemImage: "hand.tap.fill")
                .font(.title3.weight(.semibold))
            Text("Give the palm-rest a confident tap. SlapMac learns your chassis using the accelerometer — no mic, no cloud.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var step2: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Tune sensitivity", systemImage: "slider.horizontal.3")
                .font(.title3.weight(.semibold))
            Text("If typing triggers reactions, lower sensitivity. If nothing happens, raise it.")
                .foregroundStyle(.secondary)
            Slider(value: $settings.sensitivity, in: 0.35...1.6)
            Text(String(format: "%.2f", settings.sensitivity))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var step3: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Pick a personality", systemImage: "theatermasks.fill")
                .font(.title3.weight(.semibold))
            Text("Personalities remap intensity curves and default sound layers.")
                .foregroundStyle(.secondary)
            Picker("Personality", selection: $settings.personality) {
                ForEach(PersonalityPreset.allCases) { p in
                    Text(p.displayName).tag(p)
                }
            }
            .pickerStyle(.segmented)
        }
    }
}
