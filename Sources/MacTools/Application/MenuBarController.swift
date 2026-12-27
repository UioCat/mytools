import AppKit
import MacToolsCore

/// 状态菜单与全局快捷键共用工具入口，显示偏好由用量控制器管理。
@MainActor
final class MenuBarController: NSObject {
    private let item: NSStatusItem
    private let usage: MenuBarUsageController
    private let open: (HotKeyTarget) -> Void

    init(item: NSStatusItem, defaults: UserDefaults = .standard, open: @escaping (HotKeyTarget) -> Void) {
        self.item = item
        self.usage = MenuBarUsageController(item: item, defaults: defaults)
        self.open = open
    }

    func install() {
        item.button?.image = MenuBarLogoImage.make()
        let menu = NSMenu()

        func addTool(_ title: String, _ symbol: String, _ target: HotKeyTarget, key: String = "") {
            let entry = menu.addItem(withTitle: title, action: #selector(openTool(_:)), keyEquivalent: key)
            entry.target = self
            entry.representedObject = target
            entry.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        }

        addTool("剪贴板", "list.clipboard", .clipboard)
        addTool("翻译", "translate", .translation)
        addTool("截图与录屏", "camera.viewfinder", .screenCapture)
        menu.addItem(.separator())
        menu.addItem(.sectionHeader(title: "在菜单栏显示"))
        usage.install(in: menu)
        menu.addItem(.separator())
        addTool("设置…", "gearshape", .mainPanel, key: ",")
        let quit = menu.addItem(withTitle: "退出 MacTools", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApplication.shared
        quit.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        item.menu = menu
    }

    @objc private func openTool(_ sender: NSMenuItem) {
        guard let target = sender.representedObject as? HotKeyTarget else { return }
        open(target)
    }
}
