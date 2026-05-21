import SwiftUI

struct SoundSection: View {
    @ObservedObject var settingsStore: SettingsStore
    let soundPlayer: SoundPlayer

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Sound", icon: "speaker.wave.2")

            HStack(spacing: 6) {
                Picker("", selection: Binding(
                    get: { settingsStore.settings.attentionSound },
                    set: { settingsStore.update(\.attentionSound, to: $0) }
                )) {
                    Text("Aus").tag("off")
                    Divider()
                    ForEach(SoundPlayer.availableSounds, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)

                Button {
                    soundPlayer.play(settingsStore.settings.attentionSound)
                } label: {
                    Image(systemName: "play.fill")
                        .font(.system(size: 10))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(settingsStore.settings.attentionSound.lowercased() == "off")
                .help("Sound anhören")
            }

            Text("Spielt, wenn eine Session deine Aufmerksamkeit braucht.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
