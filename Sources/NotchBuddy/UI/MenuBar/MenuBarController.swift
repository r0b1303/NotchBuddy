import AppKit
import SwiftUI

/// Owns the `NSStatusItem` in the top-right menu bar and its settings popover.
/// The icon stays neutral (default menu-bar tint — white in dark mode, black
/// in light mode) regardless of state. Status differentiation lives in the
/// notch pill; the menu-bar icon is just an always-available entry point to
/// the settings popover.
@MainActor
final class MenuBarController {
    private let statusItem: NSStatusItem
    private let popover: NSPopover

    private let settingsStore: SettingsStore
    private let sessionStore: SessionStore
    private let soundPlayer: SoundPlayer
    private let terminalFocuser: TerminalFocuser
    private let testSequenceRunner: TestSequenceRunner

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
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePopover)
        button.image = NotchBuddyMascot.makeMenuBarImage(side: 18)
        button.contentTintColor = nil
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
