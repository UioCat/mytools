/// 只记录用户选择的两项本机指标，未设置时为空。
public struct MenuBarMetrics: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue & 3 }
    public static let cpu = Self(rawValue: 1)
    public static let memory = Self(rawValue: 2)

    public func title(cpu: Int?, memory: Int?, stacked: Bool = false) -> String {
        func percent(_ value: Int?) -> String { value.map { "\($0)%" } ?? "–" }
        if stacked, contains([.cpu, .memory]) {
            return "\tCPU\t\(percent(cpu))\n\t内存\t\(percent(memory))"
        }
        var parts: [String] = []
        if contains(.cpu) { parts.append("CPU " + percent(cpu)) }
        if contains(.memory) { parts.append("内存 " + percent(memory)) }
        return parts.joined(separator: "  ")
    }
}

public struct CPUTime: Sendable {
    let user, system, idle, nice: UInt32

    public init(user: UInt32, system: UInt32, idle: UInt32, nice: UInt32) {
        self.user = user
        self.system = system
        self.idle = idle
        self.nice = nice
    }

    /// 使用整机两次快照的差值。每个计数器独立回绕，求和前先扩展位宽。
    public func usage(since previous: Self?) -> Int? {
        guard let previous else { return nil }
        let busy = UInt64(user &- previous.user) + UInt64(system &- previous.system) + UInt64(nice &- previous.nice)
        let total = busy + UInt64(idle &- previous.idle)
        guard total > 0 else { return nil }
        return Int((busy * 100 + total / 2) / total)
    }
}

public enum MemoryUsage {
    /// 估算 App、联动与实际压缩占用，扣除可清除页，不把文件缓存计为使用量。
    public static func percent(
        anonymous: UInt32, purgeable: UInt32, wired: UInt32, compressed: UInt32,
        pageSize: UInt64, physicalMemory: UInt64
    ) -> Int? {
        guard pageSize > 0, physicalMemory > 0 else { return nil }
        let app = UInt64(anonymous - min(anonymous, purgeable))
        let pages = app + UInt64(wired) + UInt64(compressed)
        let ratio = Double(pages) * Double(pageSize) / Double(physicalMemory)
        return Int((min(1, ratio) * 100).rounded())
    }
}
