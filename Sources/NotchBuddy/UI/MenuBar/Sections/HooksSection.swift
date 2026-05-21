import SwiftUI

struct HooksSection: View {
    @ObservedObject var settingsStore: SettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Welche States anzeigen", icon: "switch.2")

            Toggle("Arbeitet", isOn: Binding(
                get: { settingsStore.settings.showWorking },
                set: { settingsStore.update(\.showWorking, to: $0) }
            ))
            Toggle("Braucht dich", isOn: Binding(
                get: { settingsStore.settings.showNeedsAttention },
                set: { settingsStore.update(\.showNeedsAttention, to: $0) }
            ))
            Toggle("Fertig", isOn: Binding(
                get: { settingsStore.settings.showDone },
                set: { settingsStore.update(\.showDone, to: $0) }
            ))

            Text("Events werden weiterhin pro Session aufgezeichnet — nur die Pille blendet abgeschaltete States nicht ein.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        }
    }
}
