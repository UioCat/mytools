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
        for (name, symbol, metric) in [("CPU 使用率", "cpu", MenuBarMetrics.cpu), ("内存使用率", "memorychip", .memory)] {
            let entry = menu.addItem(withTitle: name, action: #selector(toggle(_:)), keyEquivalent: "")
            entry.target = self
            entry.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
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
        button?.cell?.usesSingleLineMode = !isStacked
        button?.cell?.wraps = isStacked
        publish(cpu: nil, memory: nil)
        button?.imagePosition = metrics.isEmpty ? .imageOnly : .imageLeading
        guard !metrics.isEmpty else {
            item.length = NSStatusItem.squareLength
            return
        }

        // 按最大读数一次预留宽度，数字变化不引起相邻菜单栏图标移位。
        let widest = readout(cpu: 100, memory: 100)
        item.length = ceil(widest.size().width) + 38
        guard !screenAsleep else { return }
        sampling = Task.detached(priority: .utility) { [weak self, sampler, metrics] in
            var previous: CPUTime?
            var lastCPU: Int?
            var lastMemory: Int?
            while !Task.isCancelled {
                let ticks = metrics.contains(.cpu) ? sampler.cpu() : nil
                let memory = metrics.contains(.memory) ? sampler.memory() : nil
                let cpu = ticks?.usage(since: previous)
                previous = ticks
                if cpu != lastCPU || memory != lastMemory {
                    await self?.publish(cpu: cpu, memory: memory)
                    lastCPU = cpu
                    lastMemory = memory
                }
                do {
                    try await Task.sleep(for: .seconds(3), tolerance: .milliseconds(500))
                } catch { return }
            }
        }
    }

    private var isStacked: Bool { metrics.contains([.cpu, .memory]) }

    private func readout(cpu: Int?, memory: Int?) -> NSAttributedString {
        let title = metrics.title(cpu: cpu, memory: memory, stacked: isStacked)
        guard isStacked else {
            return NSAttributedString(string: title, attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
            ])
        }

        // 第一列与图标留出间隔，第二列为三位百分比预留宽度。
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = 10.5
        style.maximumLineHeight = 10.5
        style.tabStops = [
            NSTextTab(textAlignment: .left, location: 3),
            NSTextTab(textAlignment: .right, location: 55)
        ]
        return NSAttributedString(string: title, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .regular),
            .paragraphStyle: style,
            .baselineOffset: -4
        ])
    }

    private func publish(cpu: Int?, memory: Int?) {
        guard !Task.isCancelled, let button = item.button else { return }
        button.attributedTitle = readout(cpu: cpu, memory: memory)
        let description = metrics.isEmpty ? "MacTools" : "MacTools  " + metrics.title(cpu: cpu, memory: memory)
        button.toolTip = description
        button.setAccessibilityLabel(description)
    }
}
