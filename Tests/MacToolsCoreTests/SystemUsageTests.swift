import XCTest
@testable import MacToolsCore

final class SystemUsageTests: XCTestCase {
    func testCPUNeedsTwoSamplesAndIncludesNiceTimeAcrossCounterWrap() {
        let start = CPUTime(user: UInt32.max - 1, system: 4, idle: 20, nice: 7)
        XCTAssertNil(start.usage(since: nil))
        XCTAssertNil(start.usage(since: start))
        XCTAssertEqual(CPUTime(user: 1, system: 5, idle: 35, nice: 8).usage(since: start), 25)
        XCTAssertEqual(CPUTime(user: 0, system: 4, idle: 20, nice: 7).usage(since: start), 100)
        XCTAssertEqual(CPUTime(user: UInt32.max - 1, system: 4, idle: 21, nice: 7).usage(since: start), 0)
    }

    func testMemoryExcludesPurgeablePagesAndBoundsUnexpectedStatistics() {
        func percent(_ purgeable: UInt32, _ pages: UInt64) -> Int? {
            MemoryUsage.percent(anonymous: 52, purgeable: purgeable, wired: 10, compressed: 5,
                                pageSize: 16384, physicalMemory: pages * 16384)
        }
        XCTAssertEqual(percent(7, 100), 60)
        XCTAssertEqual(percent(60, 100), 15)
        XCTAssertEqual(percent(0, 50), 100)
        XCTAssertNil(percent(0, 0))
    }

    func testHiddenOrUnavailableMetricsNeverClaimZeroUsage() {
        XCTAssertEqual(MenuBarMetrics().title(cpu: 10, memory: 90), "")
        XCTAssertEqual(MenuBarMetrics.cpu.title(cpu: nil, memory: 90), "CPU –")
        XCTAssertEqual(MenuBarMetrics.memory.title(cpu: 10, memory: 0), "内存 0%")
        let both: MenuBarMetrics = [.cpu, .memory]
        XCTAssertEqual(both.title(cpu: 10, memory: 90), "CPU 10%  内存 90%")
        XCTAssertEqual(both.title(cpu: 100, memory: 100, stacked: true), "\tCPU\t100%\n\t内存\t100%")
        XCTAssertEqual(MenuBarMetrics.cpu.title(cpu: 0, memory: 99, stacked: true), "CPU 0%")
    }
}
