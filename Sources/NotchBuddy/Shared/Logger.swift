import Foundation

/// Trivial timestamped stderr logger. Launchd captures stderr to
/// `~/Library/Logs/NotchBuddy/stderr.log`. Logging never blocks the caller.
enum Logger {
    static func info(_ message: String) { write(level: "info", message) }
    static func warn(_ message: String) { write(level: "warn", message) }
    static func error(_ message: String) { write(level: "error", message) }

    private static func write(level: String, _ message: String) {
        let line = "[\(timestamp)] [\(level)] \(message)\n"
        fputs(line, stderr)
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static var timestamp: String {
        isoFormatter.string(from: Date())
    }
}
