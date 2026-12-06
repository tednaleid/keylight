// ABOUTME: Draws the menubar icon and menu from a menu model, and turns
// ABOUTME: clicks on menu items into commands for the rig.

import AppKit

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    /// Callbacks fired by menu items. Wired by the app delegate.
    struct Actions {
        var perform: (Command) -> Void = { _ in }
        var menuWillOpen: () -> Void = {}
        var openConfig: () -> Void = {}
        var toggleLaunchAtLogin: () -> Void = {}
        var launchesAtLogin: () -> Bool = { false }
        var quit: () -> Void = {}
    }

    private enum Tag: Int {
        case openConfig = 1
        case launchAtLogin
        case quit
    }

    private let statusItem: NSStatusItem
    private let actions: Actions
    private let menu = NSMenu()

    init(statusItem: NSStatusItem, actions: Actions) {
        self.statusItem = statusItem
        self.actions = actions
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        statusItem.button?.image = Self.image(for: .off)
    }

    func render(_ model: MenuModel) {
        statusItem.button?.image = Self.image(for: model.icon)
        show(Self.items(for: model, launchesAtLogin: actions.launchesAtLogin()))
    }

    func render(problem: String) {
        statusItem.button?.image = Self.image(for: .unreachable)
        show(Self.items(forProblem: problem, launchesAtLogin: actions.launchesAtLogin()))
    }

    func menuWillOpen(_ menu: NSMenu) {
        actions.menuWillOpen()
    }

    private func show(_ items: [NSMenuItem]) {
        for item in items where item.isEnabled {
            item.target = self
            item.action = #selector(clicked(_:))
        }
        menu.items = items
    }

    @objc private func clicked(_ item: NSMenuItem) {
        if let command = item.representedObject as? Command {
            actions.perform(command)
            return
        }
        switch Tag(rawValue: item.tag) {
        case .openConfig: actions.openConfig()
        case .launchAtLogin: actions.toggleLaunchAtLogin()
        case .quit: actions.quit()
        case nil: break
        }
    }

    // MARK: - Building the menu

    static func items(for model: MenuModel, launchesAtLogin: Bool) -> [NSMenuItem] {
        var items = [
            item("On", command: .on, checked: model.isOn),
            item("Off", command: .off, checked: !model.isOn),
            .separator()
        ]
        items += model.brightness.map { item($0.title, command: .brightness($0.value), checked: $0.isCurrent) }
        items.append(.separator())
        items += model.temperature.map { item($0.title, command: .temperature($0.value), checked: $0.isCurrent) }
        items += [.separator(), item("Reset to Default", command: .reset), .separator()]
        items += model.lights.map(line)
        if let problem = model.configError {
            items.append(line("Config problem: \(problem)"))
        }
        return items + [.separator()] + appItems(launchesAtLogin: launchesAtLogin)
    }

    static func items(forProblem problem: String, launchesAtLogin: Bool) -> [NSMenuItem] {
        [line("Config problem: \(problem)"), .separator()] + appItems(launchesAtLogin: launchesAtLogin)
    }

    static func image(for icon: MenuModel.Icon) -> NSImage? {
        let (symbol, description) = switch icon {
        case .on: ("lightbulb.fill", "Lights on")
        case .off: ("lightbulb", "Lights off")
        case .applying: ("arrow.triangle.2.circlepath", "Applying")
        case .unreachable: ("lightbulb.slash", "A light is unreachable")
        }
        return NSImage(systemSymbolName: symbol, accessibilityDescription: description)
    }

    private static func appItems(launchesAtLogin: Bool) -> [NSMenuItem] {
        let login = item("Launch at Login", tag: .launchAtLogin)
        login.state = launchesAtLogin ? .on : .off
        return [item("Open Config File", tag: .openConfig), login, item("Quit Keylight", tag: .quit)]
    }

    private static func item(_ title: String, command: Command, checked: Bool = false) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.representedObject = command
        item.state = checked ? .on : .off
        return item
    }

    private static func item(_ title: String, tag: Tag) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.tag = tag.rawValue
        return item
    }

    /// A line of text that cannot be clicked.
    private static func line(_ text: String) -> NSMenuItem {
        let item = NSMenuItem(title: text, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
