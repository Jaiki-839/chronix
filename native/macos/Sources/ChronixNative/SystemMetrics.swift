import Darwin
import Foundation
import IOKit.ps

public struct SystemMetricsSnapshot: Codable, Equatable {
    public let cpuPercent: Double
    public let cpuCores: Int
    public let ramUsedBytes: UInt64
    public let ramTotalBytes: UInt64
    public let ramPercent: Double
    public let storageFreeBytes: UInt64
    public let storageTotalBytes: UInt64
    public let storageUsedPercent: Double
    public let batteryPercent: Int?
    public let batteryCharging: Bool
    public let batteryPresent: Bool
    public let networkRxBytesPerSec: Double
    public let networkTxBytesPerSec: Double
    public let timestampEpoch: Double
}

/// Real macOS system telemetry backed strictly by Darwin Mach, BSD, Foundation,
/// and IOKit APIs. Never emits simulated or placeholder values.
public final class SystemMetricsCollector {
    public static let shared = SystemMetricsCollector()

    private var lastCpuTicks: (user: UInt64, sys: UInt64, idle: UInt64, nice: UInt64)?
    private var lastNetBytes: (rx: UInt64, tx: UInt64, time: TimeInterval)?
    private var cpuHistory: [Double] = []
    private let maxHistory = 24
    private let lock = NSLock()

    public init() {}

    public func sample() -> SystemMetricsSnapshot {
        lock.lock()
        defer { lock.unlock() }

        let cpu = sampleCPU()
        cpuHistory.append(cpu.percent)
        if cpuHistory.count > maxHistory {
            cpuHistory.removeFirst(cpuHistory.count - maxHistory)
        }
        let ram = sampleRAM()
        let storage = sampleStorage()
        let battery = sampleBattery()
        let net = sampleNetwork()

        return SystemMetricsSnapshot(
            cpuPercent: (cpu.percent * 10).rounded() / 10,
            cpuCores: cpu.cores,
            ramUsedBytes: ram.used,
            ramTotalBytes: ram.total,
            ramPercent: (ram.percent * 10).rounded() / 10,
            storageFreeBytes: storage.free,
            storageTotalBytes: storage.total,
            storageUsedPercent: (storage.usedPercent * 10).rounded() / 10,
            batteryPercent: battery.percent,
            batteryCharging: battery.charging,
            batteryPresent: battery.present,
            networkRxBytesPerSec: max(0, net.rxRate),
            networkTxBytesPerSec: max(0, net.txRate),
            timestampEpoch: Date().timeIntervalSince1970
        )
    }

    public func recentCPUHistory() -> [Double] {
        lock.lock()
        defer { lock.unlock() }
        return cpuHistory
    }

    // MARK: - CPU (Mach host_processor_info)

    private func sampleCPU() -> (percent: Double, cores: Int) {
        let cores = ProcessInfo.processInfo.activeProcessorCount
        var numCPUs: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var numCpuInfo: mach_msg_type_number_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCpuInfo
        )
        guard result == KERN_SUCCESS, let info = cpuInfo else {
            return (0, cores)
        }
        defer {
            let size = vm_size_t(numCpuInfo) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), size)
        }

        var user: UInt64 = 0
        var sys: UInt64 = 0
        var idle: UInt64 = 0
        var nice: UInt64 = 0
        for i in 0..<Int(numCPUs) {
            let base = Int(CPU_STATE_MAX) * i
            user += UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_USER)]))
            sys += UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)]))
            idle += UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)]))
            nice += UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)]))
        }

        defer { lastCpuTicks = (user, sys, idle, nice) }
        guard let prev = lastCpuTicks else {
            let total = Double(user + sys + idle + nice)
            let pct = total > 0 ? (Double(user + sys + nice) / total) * 100.0 : 0
            return (min(100, max(0, pct)), Int(numCPUs))
        }

        let du = Double(user &- prev.user)
        let ds = Double(sys &- prev.sys)
        let di = Double(idle &- prev.idle)
        let dn = Double(nice &- prev.nice)
        let dt = du + ds + di + dn
        let pct = dt > 0 ? ((du + ds + dn) / dt) * 100.0 : 0
        return (min(100, max(0, pct)), Int(numCPUs))
    }

    // MARK: - RAM (Mach host_statistics64)

    private func sampleRAM() -> (used: UInt64, total: UInt64, percent: Double) {
        let total = ProcessInfo.processInfo.physicalMemory
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else {
            return (0, total, 0)
        }
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let p = UInt64(pageSize)
        let active = UInt64(stats.active_count) * p
        let wired = UInt64(stats.wire_count) * p
        let compressed = UInt64(stats.compressor_page_count) * p
        let used = min(total, active + wired + compressed)
        let pct = total > 0 ? (Double(used) / Double(total)) * 100.0 : 0
        return (used, total, min(100, max(0, pct)))
    }

    // MARK: - Storage (APFS URLResourceValues)

    private func sampleStorage() -> (free: UInt64, total: UInt64, usedPercent: Double) {
        let root = URL(fileURLWithPath: "/")
        guard let values = try? root.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]) else {
            return (0, 0, 0)
        }
        let total = UInt64(max(0, values.volumeTotalCapacity ?? 0))
        let freeImportant = values.volumeAvailableCapacityForImportantUsage.map { UInt64(max(0, $0)) }
        let freeBasic = values.volumeAvailableCapacity.map { UInt64(max(0, $0)) }
        let free = freeImportant ?? freeBasic ?? 0
        let used = total > free ? (total - free) : 0
        let pct = total > 0 ? (Double(used) / Double(total)) * 100.0 : 0
        return (free, total, min(100, max(0, pct)))
    }

    // MARK: - Battery (IOKit Power Sources)

    private func sampleBattery() -> (percent: Int?, charging: Bool, present: Bool) {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return (nil, false, false)
        }
        for ps in list {
            guard let desc = IOPSGetPowerSourceDescription(blob, ps)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            if let current = desc[kIOPSCurrentCapacityKey as String] as? Int,
               let maxCap = desc[kIOPSMaxCapacityKey as String] as? Int,
               maxCap > 0 {
                let pct = min(100, max(0, Int((Double(current) / Double(maxCap) * 100.0).rounded())))
                let isCharging = (desc[kIOPSIsChargingKey as String] as? Bool) ?? false
                return (pct, isCharging, true)
            }
        }
        return (nil, false, false)
    }

    // MARK: - Network (sysctl NET_RT_IFLIST2 64-bit counters)

    private func sampleNetwork() -> (rxRate: Double, txRate: Double) {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var len: size_t = 0
        guard sysctl(&mib, UInt32(mib.count), nil, &len, nil, 0) == 0, len > 0 else {
            return (0, 0)
        }
        var buffer = [UInt8](repeating: 0, count: len)
        guard sysctl(&mib, UInt32(mib.count), &buffer, &len, nil, 0) == 0 else {
            return (0, 0)
        }

        var totalRx: UInt64 = 0
        var totalTx: UInt64 = 0
        var offset = 0
        buffer.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            while offset + MemoryLayout<if_msghdr>.size <= len {
                let msg = base.advanced(by: offset).assumingMemoryBound(to: if_msghdr.self).pointee
                let msgLen = Int(msg.ifm_msglen)
                if msgLen <= 0 { break }
                if Int32(msg.ifm_type) == RTM_IFINFO2, offset + MemoryLayout<if_msghdr2>.size <= len {
                    let msg2 = base.advanced(by: offset).assumingMemoryBound(to: if_msghdr2.self).pointee
                    // Exclude loopback interfaces (IFF_LOOPBACK)
                    if (msg2.ifm_flags & IFF_LOOPBACK) == 0 {
                        totalRx &+= msg2.ifm_data.ifi_ibytes
                        totalTx &+= msg2.ifm_data.ifi_obytes
                    }
                }
                offset += msgLen
            }
        }

        let now = Date().timeIntervalSince1970
        defer { lastNetBytes = (totalRx, totalTx, now) }
        guard let prev = lastNetBytes else { return (0, 0) }
        let dt = now - prev.time
        guard dt > 0.05 else { return (0, 0) }
        let rxDiff = totalRx >= prev.rx ? Double(totalRx - prev.rx) : 0
        let txDiff = totalTx >= prev.tx ? Double(totalTx - prev.tx) : 0
        return (rxDiff / dt, txDiff / dt)
    }

    public static func formatBytes(_ bytes: UInt64) -> String {
        let gb = Double(bytes) / 1_073_741_824.0
        if gb >= 1.0 { return String(format: "%.1f GB", gb) }
        let mb = Double(bytes) / 1_048_576.0
        return String(format: "%.0f MB", mb)
    }

    public static func formatRate(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576.0 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576.0)
        }
        if bytesPerSec >= 1024.0 {
            return String(format: "%.0f KB/s", bytesPerSec / 1024.0)
        }
        return String(format: "%.0f B/s", max(0, bytesPerSec))
    }
}

/// Measures Chronix's own real CPU% and physical memory footprint using Mach
/// `task_vm_info` (matching Activity Monitor) and `getrusage(RUSAGE_SELF)`.
public final class SelfProcessMonitor {
    public static let shared = SelfProcessMonitor()

    private var lastCpuSec: Double?
    private var lastWallSec: Double?
    private let lock = NSLock()

    public init() {}

    public func sample() -> (cpuPercent: Double, memoryMB: Double) {
        lock.lock()
        defer { lock.unlock() }

        let memBytes = currentMemoryFootprintBytes()
        let memMB = Double(memBytes) / 1_048_576.0

        var ru = rusage()
        getrusage(RUSAGE_SELF, &ru)
        let userSec = Double(ru.ru_utime.tv_sec) + Double(ru.ru_utime.tv_usec) / 1_000_000.0
        let sysSec = Double(ru.ru_stime.tv_sec) + Double(ru.ru_stime.tv_usec) / 1_000_000.0
        let cpuSec = userSec + sysSec
        let now = ProcessInfo.processInfo.systemUptime

        var cpuPct = 0.0
        if let prevCpu = lastCpuSec, let prevWall = lastWallSec {
            let dt = now - prevWall
            if dt > 0.05 {
                cpuPct = max(0.0, ((cpuSec - prevCpu) / dt) * 100.0)
            }
        }
        lastCpuSec = cpuSec
        lastWallSec = now
        return ((cpuPct * 10).rounded() / 10, (memMB * 10).rounded() / 10)
    }

    private func currentMemoryFootprintBytes() -> UInt64 {
        var vmInfo = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &vmInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        if kr == KERN_SUCCESS {
            return vmInfo.phys_footprint
        }
        return 0
    }
}
