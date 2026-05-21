import AppKit
import Combine
import SwiftUI

/// Owns the `NSStatusItem` in the top-right menu bar and its settings popover.
/// The icon adapts to the current aggregated status so the user can see it
/// even if the notch is occluded by a fullscreen app or an external monitor.
@MainActor
final class MenuBarController {
    private let statusItem: NSStatusItem
    private let popover: NSPopover

    private let settingsStore: SettingsStore
    private let sessionStore: SessionStore
    private let soundPlayer: SoundPlayer
    private let terminalFocuser: TerminalFocuser
    private let testSequenceRunner: TestSequenceRunner

    private var cancellables: Set<AnyCancellable> = []

    init(
        settingsStore: SettingsStore,
        sessionStore: SessionStore,
        soundPlayer: SoundPlayer,
        terminalFocuser: TerminalFocuser,
        testSequenceRunner: TestSequenceRunner
    ) {
        self.settingsStore = settingsStore
        self.sessionStore = sessionStore
        self.soundPlayer = soundPlayer
        self.terminalFocuser = terminalFocuser
        self.testSequenceRunner = testSequenceRunner

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        popover = NSPopover()
        popover.contentSize = NSSize(width: 360, height: 580)
        popover.behavior = .semitransient

        let settingsView = SettingsView(
            settingsStore: settingsStore,
            sessionStore: sessionStore,
            soundPlayer: soundPlayer,
            terminalFocuser: terminalFocuser,
            testSequenceRunner: testSequenceRunner
        )
        popover.contentViewController = NSHostingController(rootView: settingsView)

        configureButton()
        observeAggregated()
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePopover)
        applyIcon(for: sessionStore.aggregated)
    }

    private func observeAggregated() {
        sessionStore.$aggregated
            .receive(on: RunLoop.main)
            .sink { [weak self] aggregated in
                self?.applyIcon(for: aggregated)
            }
            .store(in: &cancellables)
    }

    private func applyIcon(for aggregated: AggregatedStatus) {
        guard let button = statusItem.button else { return }

        let tint: NSColor?
        switch aggregated.primary {
        case .needsAttention: tint = .systemOrange
        case .done:           tint = .systemGreen
        case .working:        tint = nil   // default menu-bar color
        case .idle:           tint = nil
        }

        if let img = NotchBuddyMascot.makeMenuBarImage(side: 18) {
            img.isTemplate = true
            button.image = img
            button.contentTintColor = tint
        }
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
