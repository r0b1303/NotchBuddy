import AppKit
import Combine
import SwiftUI

/// Slim glue between stores and the notch UI. Mirrors aggregated state for SwiftUI
/// observation, drives sound on transitions, and schedules the done-fade timer.
@MainActor
final class NotchController: ObservableObject {
    @Published private(set) var screenInfo: NotchScreenInfo = .detect()
    @Published private(set) var aggregated: AggregatedStatus = .idle
    @Published private(set) var notchEnabled: Bool = true

    let sessionStore: SessionStore
    let settingsStore: SettingsStore

    private let soundPlayer: SoundPlayer
    private let terminalFocuser: TerminalFocuser

    private var window: NotchWindow?
    private var cancellables: Set<AnyCancellable> = []
    private var doneTimer: Timer?
    private var lastPrimary: AggregatedStatus.Primary = .idle

    init(
        sessionStore: SessionStore,
        settingsStore: SettingsStore,
        soundPlayer: SoundPlayer,
        terminalFocuser: TerminalFocuser
    ) {
        self.sessionStore = sessionStore
        self.settingsStore = settingsStore
        self.soundPlayer = soundPlayer
        self.terminalFocuser = terminalFocuser
    }

    func start() {
        window = NotchWindow(controller: self)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        sessionStore.$aggregated
            .removeDuplicates()
            .assign(to: &$aggregated)

        settingsStore.$settings
            .map(\.notchEnabled)
            .removeDuplicates()
            .assign(to: &$notchEnabled)

        // Drive side-effects (sound, done timer, window animation) on any change.
        Publishers.CombineLatest($aggregated, $notchEnabled)
            .sink { [weak self] aggregated, enabled in
                self?.handleChange(aggregated: aggregated, notchEnabled: enabled)
            }
            .store(in: &cancellables)
    }

    func handleTap() {
        let active = sessionStore.sessions.filter { $0.status == .needsAttention || $0.status == .working }
        let mostRecent = active.max(by: { $0.lastEventAt < $1.lastEventAt })
            ?? sessionStore.sessions.max(by: { $0.lastEventAt < $1.lastEventAt })
        terminalFocuser.focus(mostRecent?.terminal)
    }

    func focus(session: Session) {
        terminalFocuser.focus(session.terminal)
    }

    private func handleChange(aggregated: AggregatedStatus, notchEnabled: Bool) {
        let primary: AggregatedStatus.Primary = notchEnabled ? aggregated.primary : .idle

        if primary == .needsAttention && lastPrimary != .needsAttention {
            soundPlayer.play(settingsStore.settings.attentionSound)
        }
        lastPrimary = primary

        doneTimer?.invalidate()
        if primary == .done {
            let duration = max(1.0, min(20.0, settingsStore.settings.doneFadeSeconds))
            doneTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
                Task { @MainActor in
                    self?.sessionStore.fadeOutDoneSessions()
                }
            }
        }

        window?.update(aggregated: aggregated, notchEnabled: notchEnabled)
    }

    @objc private func screensChanged() {
        Task { @MainActor in
            let updated = NotchScreenInfo.detect()
            if updated != screenInfo {
                screenInfo = updated
                window?.relocate()
            }
        }
    }
}
