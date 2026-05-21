import AppKit
import SwiftUI

struct AboutSection: View {
    @ObservedObject var testSequenceRunner: TestSequenceRunner

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Diagnose & Utilities", icon: "info.circle")

            testButton
            row("Logs öffnen", systemImage: "doc.text", action: openLogs)
            row("Config-Datei öffnen", systemImage: "doc.badge.gearshape", action: openConfig)

            HStack {
                Spacer()
                Button("NotchBuddy beenden") {
                    NSApp.terminate(nil)
                }
                .controlSize(.small)
            }
            .padding(.top, 6)
        }
    }

    private var testButton: some View {
        Button {
            if testSequenceRunner.isRunning {
                testSequenceRunner.stop()
            } else {
                testSequenceRunner.run()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: testSequenceRunner.isRunning ? "stop.circle.fill" : "play.circle.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(testSequenceRunner.isRunning ? .orange : .accentColor)
                    .frame(width: 14)
                Text(testSequenceRunner.isRunning ? "Test läuft — stoppen" : "Alle States durchspielen")
                    .font(.system(size: 11))
                Spacer()
                if !testSequenceRunner.isRunning {
                    Text("~12 s")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func row(_ label: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 14)
                Text(label)
                    .font(.system(size: 11))
                Spacer()
                Image(systemName: "arrow.up.forward.app")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func openLogs() {
        let path = NSHomeDirectory() + "/Library/Logs/NotchBuddy"
        try? FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    private func openConfig() {
        let path = Settings.configPath
        let dir = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: path) {
            let bootstrap = #"{ "attentionSound": "Pop" }"#
            try? bootstrap.write(toFile: path, atomically: true, encoding: .utf8)
        }
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }
}
