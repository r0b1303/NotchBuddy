import AppKit
import Foundation

/// Plays macOS system sounds by name. `"off"` (or empty / unknown name) is a no-op.
@MainActor
final class SoundPlayer {
    func play(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.lowercased() != "off" else { return }
        NSSound(named: NSSound.Name(trimmed))?.play()
    }

    /// Sounds bundled with macOS in `/System/Library/Sounds/`. Used by the settings UI.
    static let availableSounds: [String] = [
        "Basso", "Blow", "Bottle", "Frog", "Funk", "Glass", "Hero",
        "Morse", "Ping", "Pop", "Purr", "Sosumi", "Submarine", "Tink"
    ]
}
