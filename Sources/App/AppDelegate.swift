// ABOUTME: Composition root for the menubar app. Creates the status item
// ABOUTME: and connects its menu to the monitor that drives the rig.

import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let paths = KeylightPaths()
    private var controller: StatusItemController?
    private var monitor: RigMonitor?
    private let shortcuts = GlobalShortcuts()

    func applicationDidFinishLaunching(_ notification: Notification) {
        weak var performer: RigMonitor?
        let monitor = RigMonitor(
            paths: paths,
            registerShortcuts: { [shortcuts] bindings in
                let refused = shortcuts.register(bindings) { performer?.perform($0) }
                guard !refused.isEmpty else { return nil }
                return "shortcut in use elsewhere: " + refused.map(\.description).joined(separator: ", ")
            },
            onChange: { [weak self] display in
                switch display {
                case let .menu(model): self?.controller?.render(model)
                case let .problem(problem): self?.controller?.render(problem: problem)
                }
            }
        )
        performer = monitor
        let actions = StatusItemController.Actions(
            perform: { monitor.perform($0) },
            menuWillOpen: { monitor.sync() },
            openConfig: { [paths] in NSWorkspace.shared.open(paths.config) },
            toggleLaunchAtLogin: { [weak self] in self?.toggleLaunchAtLogin() },
            launchesAtLogin: { SMAppService.mainApp.status == .enabled },
            quit: { NSApp.terminate(nil) }
        )
        controller = StatusItemController(
            statusItem: NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength),
            actions: actions
        )
        self.monitor = monitor
        monitor.start()
    }

    private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSLog("keylight: launch-at-login toggle failed: \(error)")
        }
    }
}
