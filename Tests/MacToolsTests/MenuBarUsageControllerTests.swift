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
}
