import Foundation

/// Composition root. Owns every store and service; wires them together so the
/// rest of the app only ever depends on concrete types it receives by
/// constructor injection. No singletons, no globals.
@MainActor
final class AppEnvironment {
    let settingsStore: SettingsStore
    let sessionStore: SessionStore
    let soundPlayer: SoundPlayer
    let terminalFocuser: TerminalFocuser
    let testSequenceRunner: TestSequenceRunner
    let notchController: NotchController
    let menuBarController: MenuBarController

    private let httpServer: HTTPServer

    init() {
        let settingsStore = SettingsStore()
        let sessionStore = SessionStore(settingsStore: settingsStore)
        let soundPlayer = SoundPlayer()
        let terminalFocuser = TerminalFocuser()
        let testSequenceRunner = TestSequenceRunner(sessionStore: sessionStore)
        let notchController = NotchController(
            sessionStore: sessionStore,
            settingsStore: settingsStore,
            soundPlayer: soundPlayer,
            terminalFocuser: terminalFocuser
        )
        let menuBarController = MenuBarController(
            settingsStore: settingsStore,
            sessionStore: sessionStore,
            soundPlayer: soundPlayer,
            terminalFocuser: terminalFocuser,
            testSequenceRunner: testSequenceRunner
        )

        let httpServer = HTTPServer { [weak sessionStore] event in
            Task { @MainActor in
                sessionStore?.apply(event: event)
            }
        }

        self.settingsStore = settingsStore
        self.sessionStore = sessionStore
        self.soundPlayer = soundPlayer
        self.terminalFocuser = terminalFocuser
        self.testSequenceRunner = testSequenceRunner
        self.notchController = notchController
        self.menuBarController = menuBarController
        self.httpServer = httpServer
    }

    func start() {
        notchController.start()
        do {
            try httpServer.start(port: 7842)
            Logger.info("HTTP server listening on 127.0.0.1:7842")
        } catch {
            Logger.error("failed to start HTTP server: \(error)")
            exit(1)
        }
    }
}
