import Darwin
import Foundation
import MacToolsCore

/// 只读取整机计数器，不枚举进程或逐核分配缓冲区。
struct SystemUsageSampler: Sendable {
    let cpu: @Sendable () -> CPUTime?
    let memory: @Sendable () -> Int?

    static let system = Self(cpu: {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var data = host_cpu_load_info_data_t()
        let words = MemoryLayout.size(ofValue: data) / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(words)
        let result = withUnsafeMutablePointer(to: &data) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: words) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS, count == words else { return nil }
        let ticks = data.cpu_ticks
        return CPUTime(user: ticks.0, system: ticks.1, idle: ticks.2, nice: ticks.3)
    }, memory: {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var data = vm_statistics64_data_t()
        // 仅请求 HOST_VM_INFO64_REV1，避免较新 SDK 扩展结构体后向旧内核传入过大的计数。
        guard let bytes = MemoryLayout<vm_statistics64_data_t>.offset(of: \.swapped_count) else { return nil }
        let words = bytes / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(words)
        let result = withUnsafeMutablePointer(to: &data) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: words) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS, count == words else { return nil }
        return MemoryUsage.percent(
            anonymous: data.internal_page_count, purgeable: data.purgeable_count,
            wired: data.wire_count, compressed: data.compressor_page_count,
            pageSize: UInt64(getpagesize()), physicalMemory: ProcessInfo.processInfo.physicalMemory
        )
    })
}
