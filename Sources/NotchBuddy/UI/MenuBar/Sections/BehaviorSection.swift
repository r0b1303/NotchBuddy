import SwiftUI

struct BehaviorSection: View {
    @ObservedObject var settingsStore: SettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Verhalten", icon: "slider.horizontal.3")

            Toggle("Notch anzeigen", isOn: Binding(
                get: { settingsStore.settings.notchEnabled },
                set: { settingsStore.update(\.notchEnabled, to: $0) }
            ))
            .help("Master-Schalter. Wenn aus, bleibt nur die Menubar-App.")

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Fertig-Anzeige")
                    Spacer()
                    Text("\(Int(settingsStore.settings.doneFadeSeconds.rounded())) s")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(
                    value: Binding(
                        get: { settingsStore.settings.doneFadeSeconds },
                        set: { settingsStore.update(\.doneFadeSeconds, to: ($0 * 1).rounded()) }
                    ),
                    in: 1...20,
                    step: 1
                )
            }
        }
    }
}
