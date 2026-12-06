// ABOUTME: Keeps the lights at the desired state while the app runs: applies
// ABOUTME: menu commands, polls the lights, corrects drift, and follows file changes.

import Foundation

@MainActor
final class RigMonitor {
    static let pollInterval: Duration = .seconds(30)

    /// What the menubar should show: a menu model, or the problem that prevents one.
    enum Display {
        case menu(MenuModel)
        case problem(String)
    }

    private let paths: KeylightPaths
    private let onChange: (Display) -> Void
    private let registerShortcuts: ([ShortcutBinding]) -> String?

    private var rig: Rig?
    private var configError: String?
    private var shortcutError: String?
    private var lastStatus: RigStatus?
    private var work: Task<Void, Never>?
    private var syncQueued = false
    private var watchers: [DirectoryWatcher] = []
    private var poll: Task<Void, Never>?

    /// `registerShortcuts` takes the configured shortcuts and answers with what went wrong, if anything.
    init(
        paths: KeylightPaths = KeylightPaths(),
        registerShortcuts: @escaping ([ShortcutBinding]) -> String?,
        onChange: @escaping (Display) -> Void
    ) {
        self.paths = paths
        self.registerShortcuts = registerShortcuts
        self.onChange = onChange
    }

    func start() {
        reloadConfig()
        watchers = [
            DirectoryWatcher(directory: paths.config.deletingLastPathComponent()) { [weak self] in
                self?.reloadConfig()
            },
            DirectoryWatcher(directory: paths.desiredState.deletingLastPathComponent()) { [weak self] in
                self?.sync()
            }
        ].compactMap { $0 }
        poll = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.pollInterval)
                self?.sync()
            }
        }
    }

    /// Reads the config file. A broken file keeps the last good configuration in use.
    func reloadConfig() {
        do {
            let rig = try LiveRig.load(paths: paths)
            self.rig = rig
            configError = nil
            shortcutError = registerShortcuts(rig.config.shortcuts)
        } catch {
            configError = "\(error)"
        }
        publish(applying: false)
        sync()
    }

    func perform(_ command: Command) {
        enqueue { [weak self] in
            guard let self, let rig else { return }
            publish(applying: true)
            _ = try? await rig.perform(command)
            lastStatus = try? await rig.status()
            publish(applying: false)
        }
    }

    /// Asks the lights what they store and corrects any that drifted from the desired state.
    func sync() {
        guard !syncQueued else { return }
        syncQueued = true
        enqueue { [weak self] in
            guard let self else { return }
            syncQueued = false
            guard let rig, var status = try? await rig.status() else { return }
            if status.hasDrift {
                lastStatus = status
                publish(applying: true)
                _ = try? await rig.correctDrift()
                status = (try? await rig.status()) ?? status
            }
            lastStatus = status
            publish(applying: false)
        }
    }

    /// Runs pieces of work one after another, so commands and polls never overlap.
    private func enqueue(_ body: @escaping @MainActor () async -> Void) {
        let previous = work
        work = Task {
            await previous?.value
            await body()
        }
    }

    private func publish(applying: Bool) {
        guard let rig else {
            onChange(.problem(configError ?? "no configuration"))
            return
        }
        let desired = lastStatus?.desired ?? (try? rig.store.load()) ?? .initial(rig.config)
        onChange(.menu(MenuModel(
            config: rig.config, desired: desired, lights: lastStatus?.lights ?? [],
            applying: applying, configError: configError ?? shortcutError
        )))
    }
}
