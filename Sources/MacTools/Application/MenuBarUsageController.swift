import AppKit
import MacToolsCore

/// 显示偏好只属于本机菜单栏，不随剪贴板配置同步。
@MainActor
final class MenuBarUsageController: NSObject {
    private static let preferenceKey = "menuBar.visibleMetrics"
    private let defaults: UserDefaults
    private let sampler: SystemUsageSampler
    private let item: NSStatusItem
    private var metrics: MenuBarMetrics
    private var screenAsleep = false
    private var sampling: Task<Void, Never>?
    var isSampling: Bool { sampling != nil }

    init(item: NSStatusItem, defaults: UserDefaults = .standard, sampler: SystemUsageSampler = .system) {
        self.item = item
        self.defaults = defaults
        self.sampler = sampler
        metrics = MenuBarMetrics(rawValue: defaults.integer(forKey: Self.preferenceKey))
        super.init()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(suspend), name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(resume), name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    deinit { sampling?.cancel() }

    func install(in menu: NSMenu) {
        for (name, metric) in [("显示 CPU 使用率", MenuBarMetrics.cpu), ("显示内存使用率", .memory)] {
            let entry = menu.addItem(withTitle: name, action: #selector(toggle(_:)), keyEquivalent: "")
            entry.target = self
            entry.tag = metric.rawValue
            entry.state = metrics.contains(metric) ? .on : .off
        }
        configure()
    }

    @objc private func toggle(_ sender: NSMenuItem) {
        let metric = MenuBarMetrics(rawValue: sender.tag)
        metrics.formSymmetricDifference(metric)
        defaults.set(metrics.rawValue, forKey: Self.preferenceKey)
        sender.state = metrics.contains(metric) ? .on : .off
        configure()
    }

    @objc func suspend() {
        screenAsleep = true
        sampling?.cancel()
        sampling = nil
    }

    @objc func resume() {
        guard screenAsleep else { return }
        screenAsleep = false
        configure()
    }

    private func configure() {
        sampling?.cancel()
        sampling = nil
        let button = item.button
        button?.imagePosition = metrics.isEmpty ? .imageOnly : .imageLeading
        button?.title = metrics.title(cpu: nil, memory: nil)
        guard !metrics.isEmpty else {
            item.length = NSStatusItem.squareLength
            return
        }

        // 按最大读数一次预留宽度，数字变化不引起相邻菜单栏图标移位。
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        button?.font = font
        let widest = metrics.title(cpu: 100, memory: 100) as NSString
        item.length = ceil(widest.size(withAttributes: [.font: font]).width) + 38
        guard !screenAsleep else { return }
        sampling = Task.detached(priority: .utility) { [weak self, sampler, metrics] in
            var previous: CPUTime?
            var lastTitle: String?
            while !Task.isCancelled {
                let ticks = metrics.contains(.cpu) ? sampler.cpu() : nil
                let memory = metrics.contains(.memory) ? sampler.memory() : nil
                let title = metrics.title(cpu: ticks?.usage(since: previous), memory: memory)
                previous = ticks
                if title != lastTitle {
                    await self?.publish(title)
                    lastTitle = title
                }
                do {
                    try await Task.sleep(for: .seconds(3), tolerance: .milliseconds(500))
                } catch { return }
            }
        }
    }

    private func publish(_ title: String) {
        guard !Task.isCancelled else { return }
        item.button?.title = title
    }
}
