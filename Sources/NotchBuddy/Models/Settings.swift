import Foundation

/// User-tunable preferences, persisted as JSON at `~/.config/notchbuddy/config.json`.
///
/// Saving is atomic (temp file + rename). Loading falls back to defaults on any error.
struct Settings: Codable, Equatable {
    /// macOS system sound name played on the "needs attention" transition. "off" disables.
    /// Names match those in `/System/Library/Sounds/`.
    var attentionSound: String = "Pop"

    /// How long the "Fertig" state stays visible before fading the pill to idle.
    /// Clamped to 1…20 seconds when applied.
    var doneFadeSeconds: Double = 4.0

    /// Master switch — when false the notch pill never appears (menubar still works).
    var notchEnabled: Bool = true

    /// Per-state visibility toggles. Events for hidden states are still recorded
    /// per session (visible in the settings UI), but excluded from the aggregate.
    var showWorking: Bool = true
    var showNeedsAttention: Bool = true
    var showDone: Bool = true

    /// Minutes after entering `.done` before a session is forgotten by cleanup.
    var doneSessionTtlMinutes: Double = 5.0

    static let `default` = Settings()

    static var configPath: String {
        NSHomeDirectory() + "/.config/notchbuddy/config.json"
    }
}
