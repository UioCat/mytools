import AppKit
import MacToolsCore
import XCTest
@testable import MacTools

final class MenuBarUsageControllerTests: XCTestCase {
    @MainActor
    func testTogglesPersistLocallyAndOnlyRunRequestedSamplersWhileAwake() async throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        defer { NSStatusBar.system.removeStatusItem(item) }
        let menu = NSMenu()
        let sampler = SystemUsageSampler(cpu: {
            XCTFail("仅显示内存时不应采样 CPU")
            return nil
        }, memory: { 45 })
        let controller = MenuBarUsageController(item: item, defaults: defaults, sampler: sampler)
        controller.install(in: menu)
        XCTAssertFalse(controller.isSampling)
        XCTAssertEqual(menu.items.map(\.state), [.off, .off])
        XCTAssertEqual(item.button?.title, "")

        menu.performActionForItem(at: 1)
        XCTAssertTrue(controller.isSampling)
        for _ in 0..<1000 where item.button?.title != "内存 45%" { await Task.yield() }
        XCTAssertEqual(item.button?.title, "内存 45%")
        controller.suspend()
        XCTAssertFalse(controller.isSampling)
        controller.resume()
        XCTAssertTrue(controller.isSampling)
        controller.suspend()

        let second = MenuBarUsageController(item: item, defaults: defaults, sampler: sampler)
        let reopened = NSMenu()
        second.install(in: reopened)
        XCTAssertEqual(reopened.items.map(\.state), [.off, .on])
        reopened.performActionForItem(at: 1)
        XCTAssertFalse(second.isSampling)
        XCTAssertEqual(item.button?.title, "")
        XCTAssertEqual(item.length, NSStatusItem.squareLength)
    }

    @MainActor
    func testMenuGroupsToolsAndRoutesEachEntryOnce() async throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        defer { NSStatusBar.system.removeStatusItem(item) }
        var opened: [HotKeyTarget] = []
        let controller = MenuBarController(item: item, defaults: defaults) { opened.append($0) }
        controller.install()
        defer { withExtendedLifetime(controller) {} }

        let menu = try XCTUnwrap(item.menu)
        XCTAssertEqual(menu.items.map(\.title), [
            "剪贴板", "翻译", "截图与录屏", "", "在菜单栏显示", "CPU 使用率", "内存使用率", "", "设置…", "退出 MacTools"
        ])
        XCTAssertEqual(menu.items.filter(\.isSeparatorItem).count, 2)
        XCTAssertTrue(try XCTUnwrap(menu.item(withTitle: "在菜单栏显示")).isSectionHeader)
        XCTAssertTrue(menu.items.filter { !$0.isSectionHeader && !$0.isSeparatorItem }.allSatisfy { $0.image != nil })
        for title in ["剪贴板", "翻译", "截图与录屏", "设置…"] {
            let entry = try XCTUnwrap(menu.item(withTitle: title))
            menu.performActionForItem(at: menu.index(of: entry))
        }
        XCTAssertEqual(opened, [.clipboard, .translation, .screenCapture, .mainPanel])
        XCTAssertEqual(menu.item(withTitle: "设置…")?.keyEquivalent, ",")
        XCTAssertEqual(menu.item(withTitle: "退出 MacTools")?.action, #selector(NSApplication.terminate(_:)))
    }

    @MainActor
    func testTwoMetricsShareWidthAndSwitchBackToSingleLineAndIcon() async throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        defer { NSStatusBar.system.removeStatusItem(item) }
        let button = try XCTUnwrap(item.button)
        button.image = MenuBarLogoImage.make()
        let menu = NSMenu()
        let sampler = SystemUsageSampler(cpu: { nil }, memory: { 100 })
        let controller = MenuBarUsageController(item: item, defaults: defaults, sampler: sampler)
        controller.install(in: menu)
        menu.performActionForItem(at: 0)
        menu.performActionForItem(at: 1)
        let width = item.length
        XCTAssertLessThanOrEqual(width, 100)
        for _ in 0..<1000 where !button.title.contains("100%") { await Task.yield() }
        XCTAssertEqual(button.title, "\tCPU\t–\n\t内存\t100%")
        XCTAssertEqual(button.toolTip, "MacTools  CPU –  内存 100%")
        XCTAssertEqual(item.length, width)
        XCTAssertLessThanOrEqual(try XCTUnwrap(button.cell).cellSize.width, width)
        XCTAssertLessThanOrEqual(button.attributedTitle.size().height, NSStatusBar.system.thickness)
        // MENU-USAGE-001：为两行字形留白，三位百分比也要与左侧标签分开。
        let attributes = button.attributedTitle.attributes(at: 0, effectiveRange: nil)
        let font = try XCTUnwrap(attributes[.font] as? NSFont)
        let style = try XCTUnwrap(attributes[.paragraphStyle] as? NSParagraphStyle)
        XCTAssertGreaterThanOrEqual(style.minimumLineHeight - font.pointSize, 1.5)
        let label = try XCTUnwrap(style.tabStops.first)
        let value = try XCTUnwrap(style.tabStops.last)
        XCTAssertEqual(label.alignment, .left)
        XCTAssertGreaterThanOrEqual(label.location, 3)
        XCTAssertEqual(value.alignment, .right)
        let textWidth = ["内存", "CPU"].map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let numberWidth = ("100%" as NSString).size(withAttributes: [.font: font]).width
        XCTAssertGreaterThanOrEqual(value.location - label.location - textWidth - numberWidth, 6)

        menu.performActionForItem(at: 1)
        XCTAssertEqual(button.title, "CPU –")
        XCTAssertTrue(try XCTUnwrap(button.cell).usesSingleLineMode)
        menu.performActionForItem(at: 0)
        XCTAssertEqual(item.length, NSStatusItem.squareLength)
        XCTAssertEqual(button.imagePosition, .imageOnly)
        XCTAssertEqual(button.toolTip, "MacTools")
        XCTAssertFalse(controller.isSampling)
    }
}
