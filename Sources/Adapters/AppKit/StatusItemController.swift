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
        switch icon {
        case let .on(brightness, kelvin): litBulb(BulbTint(brightness: brightness, kelvin: kelvin))
        case .off: symbol("lightbulb", "Lights off")
        case .applying: symbol("arrow.triangle.2.circlepath", "Applying")
        case .unreachable: symbol("lightbulb.slash", "A light is unreachable")
        }
    }

    private static func symbol(_ name: String, _ description: String) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: description)
    }

    /// A bulb in the tint's color with rays as strong as the tint says. Stronger rays come
    /// from a heavier weight of the symbol, and faint ones from fading them. It is drawn
    /// into a plain image so the menubar shows its color instead of treating it as a template.
    private static func litBulb(_ tint: BulbTint) -> NSImage? {
        let color = NSColor(
            srgbRed: CGFloat(tint.red) / 255, green: CGFloat(tint.green) / 255, blue: CGFloat(tint.blue) / 255,
            alpha: 1
        )
        let (weight, rayOpacity): (NSFont.Weight, CGFloat) = switch tint.rays {
        case .faint: (.regular, 0.5)
        case .regular: (.regular, 1)
        case .bold: (.bold, 1)
        case .heavy: (.black, 1)
        }
        let palette = NSImage.SymbolConfiguration(pointSize: 15, weight: weight)
            .applying(.init(paletteColors: [color, color.withAlphaComponent(rayOpacity)]))
        guard let bulb = NSImage(systemSymbolName: "lightbulb.max.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(palette) else { return nil }
        let image = NSImage(size: bulb.size, flipped: false) { rect in
            bulb.draw(in: rect)
            return true
        }
        image.accessibilityDescription = "Lights on"
        return image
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
