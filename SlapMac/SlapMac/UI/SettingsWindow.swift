import SwiftUI
import UniformTypeIdentifiers

struct SettingsWindow: View {
    @ObservedObject var model: AppViewModel
    @State private var showImporter = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                section("Personality") {
                    Picker("Preset", selection: $model.settings.personality) {
                        ForEach(PersonalityPreset.allCases) { p in
                            VStack(alignment: .leading) {
                                Text(p.displayName)
                                Text(p.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .tag(p)
                        }
                    }
                    Picker("Sound pack", selection: $model.settings.soundPack) {
                        ForEach(SoundPackKind.allCases) { p in
                            Text(p.title).tag(p)
                        }
                    }
                }

                section("Detection") {
                    LabeledContent("Cooldown") {
                        HStack {
                            Slider(value: $model.settings.cooldownMilliseconds, in: 300...1000, step: 10)
                            Text("\(Int(model.settings.cooldownMilliseconds)) ms")
                                .font(.caption.monospacedDigit())
                                .frame(width: 56, alignment: .trailing)
                        }
                    }
                    Toggle("CUSUM change detection", isOn: $model.settings.useCUSUM)
                    Toggle("Rage mode (escalates after rapid hits)", isOn: $model.settings.rageModeEnabled)
                    Toggle("Randomize layered sounds", isOn: $model.settings.randomizeLayers)
                }

                section("Sounds") {
                    Button("Import custom sounds…") { showImporter = true }
                    if !model.settings.customSoundURLs.isEmpty {
                        ForEach(model.settings.customSoundURLs, id: \.self) { url in
                            HStack {
                                Text(url.lastPathComponent)
                                    .lineLimit(1)
                                Spacer()
                                Button(role: .destructive) {
                                    model.settings.removeCustomSound(at: url)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                            .font(.caption)
                        }
                    } else {
                        Text("Add MP3, WAV, or AIFF. SlapMac layers up to four simultaneously.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                section("Slap → action") {
                    TextField("Shortcuts name (runs `shortcuts run`)", text: $model.settings.shortcutName)
                    TextField("Shell command", text: $model.settings.shellCommand)
                        .font(.body.monospaced())
                    Toggle("Toggle dark / light appearance", isOn: $model.settings.toggleDarkModeOnImpact)
                    Toggle("Skip to next track (Music / Spotify)", isOn: $model.settings.skipMusicOnImpact)
                }

                section("Other triggers") {
                    Toggle("Sleep / wake (lid proxy)", isOn: $model.settings.lidReactEnabled)
                    Toggle("AC vs battery changes", isOn: $model.settings.powerReactEnabled)
                    Toggle("Strong tilt reactions", isOn: $model.settings.tiltReactEnabled)
                }

                section("AI pack (placeholder)") {
                    TextField("Describe a pack", text: $model.settings.aiPackPrompt)
                    Text("Future: generate a reaction pack from a prompt. For now this stores your idea locally.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                section("Stats") {
                    ShareCardView(totalSlaps: model.stats.totalSlaps, hardest: model.stats.hardestPeak)
                    Button("Reset statistics") { model.stats.reset() }
                        .foregroundStyle(.red)
                }
            }
            .padding(28)
            .frame(maxWidth: 560, alignment: .leading)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.mp3, .wav, .aiff, .mpeg4Audio],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                model.settings.addCustomSounds(from: urls)
            case .failure:
                break
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
    }
}
