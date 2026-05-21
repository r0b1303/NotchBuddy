import Combine
import Foundation

/// Loads, saves, and publishes the user's `Settings`. Writes are atomic.
/// Watches the config directory so externally-edited config.json takes effect
/// without restarting the app. Self-writes are no-ops (deduplicated via
/// `Equatable` comparison in `load()`).
@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: Settings = .default

    private var fileWatcher: FileWatcher?

    init() {
        load()
        setupWatcher()
    }

    deinit {
        fileWatcher?.stop()
    }

    /// (Re)load from disk. Missing or invalid file falls back to defaults.
    /// Skips assignment when the loaded value is identical to the current one
    /// so SwiftUI / Combine downstream stay quiet for self-writes.
    func load() {
        let path = Settings.configPath
        guard FileManager.default.fileExists(atPath: path),
              let data = FileManager.default.contents(atPath: path)
        else {
            if settings != .default { settings = .default }
            return
        }
        do {
            let loaded = try JSONDecoder().decode(Settings.self, from: data)
            if loaded != settings {
                settings = loaded
                Logger.info("settings reloaded from disk")
            }
        } catch {
            Logger.warn("invalid config at \(path): \(error). Keeping current.")
        }
    }

    /// Persist to disk, atomically (write to .tmp then rename).
    func save() {
        let path = Settings.configPath
        let dir = (path as NSString).deletingLastPathComponent
        do {
            try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(settings)
            try data.write(to: URL(fileURLWithPath: path), options: .atomic)
        } catch {
            Logger.error("failed to save settings: \(error)")
        }
    }

    /// Convenience for SwiftUI bindings — updates a single field and persists.
    func update<T: Equatable>(_ keyPath: WritableKeyPath<Settings, T>, to value: T) {
        guard settings[keyPath: keyPath] != value else { return }
        settings[keyPath: keyPath] = value
        save()
    }

    private func setupWatcher() {
        let dir = (Settings.configPath as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        fileWatcher = FileWatcher(path: dir) { [weak self] in
            Task { @MainActor in
                self?.load()
            }
        }
        fileWatcher?.start()
    }
}
