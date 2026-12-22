import Foundation
import UIKit

/// Uma leitura do aparelho. O que o iOS não informar fica `nil` e aparece como "—".
struct SystemStats {
    var date: Date
    var cpu: Double?
    var memoryUsed: UInt64?
    var memoryTotal: UInt64
    var storageUsed: Int64?
    var storageTotal: Int64?
    var battery: Double?
    var isCharging: Bool
    var thermal: ProcessInfo.ThermalState

    /// Só para o esqueleto que o iOS mostra enquanto o widget carrega.
    static let placeholder = SystemStats(
        date: .now,
        cpu: 0.25,
        memoryUsed: 5_000_000_000,
        memoryTotal: 8_000_000_000,
        storageUsed: 90_000_000_000,
        storageTotal: 128_000_000_000,
        battery: 0.8,
        isCharging: false,
        thermal: .nominal
    )
}

/// Contadores acumulados da CPU desde que o aparelho ligou.
/// O uso é sempre a diferença entre duas leituras.
struct CPUTicks {
    var user: UInt32
    var system: UInt32
    var idle: UInt32
    var nice: UInt32

    func load(since earlier: CPUTicks) -> Double? {
        // Os contadores têm 32 bits e dão a volta: `&-` mantém a diferença correta.
        let idleDelta = UInt64(idle &- earlier.idle)
        let busyDelta = UInt64(user &- earlier.user)
            + UInt64(system &- earlier.system)
            + UInt64(nice &- earlier.nice)
        let total = idleDelta + busyDelta
        guard total > 0 else { return nil }
        return Double(busyDelta) / Double(total)
    }
}

enum SystemReader {
    private static let host = mach_host_self()

    @MainActor
    static func read(cpu: Double?) -> SystemStats {
        let disk = storage()
        let power = battery()
        return SystemStats(
            date: .now,
            cpu: cpu,
            memoryUsed: memoryUsed(),
            memoryTotal: ProcessInfo.processInfo.physicalMemory,
            storageUsed: disk?.used,
            storageTotal: disk?.total,
            battery: power.level,
            isCharging: power.isCharging,
            thermal: ProcessInfo.processInfo.thermalState
        )
    }

    /// Mede a CPU durante um intervalo. O iOS limita leituras repetidas em menos de 1 s.
    static func sampleCPU(seconds: Double) async -> Double? {
        guard let first = cpuTicks() else { return nil }
        try? await Task.sleep(for: .seconds(seconds))
        guard let second = cpuTicks() else { return nil }
        return second.load(since: first)
    }

    static func cpuTicks() -> CPUTicks? {
        var info = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size
        )
        let capacity = Int(count)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) { rebound in
                host_statistics(host, HOST_CPU_LOAD_INFO, rebound, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        // Ordem definida em <mach/machine.h>: user, system, idle, nice.
        return CPUTicks(
            user: info.cpu_ticks.0,
            system: info.cpu_ticks.1,
            idle: info.cpu_ticks.2,
            nice: info.cpu_ticks.3
        )
    }

    /// Memória dos apps + memória fixa do sistema + memória comprimida.
    /// O cache de arquivos fica de fora, porque o iOS o libera quando precisa.
    static func memoryUsed() -> UInt64? {
        var info = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size
        )
        let capacity = Int(count)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) { rebound in
                host_statistics64(host, HOST_VM_INFO64, rebound, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }

        var pageSize: vm_size_t = 0
        guard host_page_size(host, &pageSize) == KERN_SUCCESS else { return nil }

        let appPages = Int64(info.internal_page_count) - Int64(info.purgeable_count)
        let pages = UInt64(max(appPages, 0))
            + UInt64(info.wire_count)
            + UInt64(info.compressor_page_count)
        return min(pages * UInt64(pageSize), ProcessInfo.processInfo.physicalMemory)
    }

    static func storage() -> (used: Int64, total: Int64)? {
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
        ]
        let home = URL(fileURLWithPath: NSHomeDirectory())
        guard let values = try? home.resourceValues(forKeys: keys),
              let capacity = values.volumeTotalCapacity, capacity > 0
        else { return nil }

        // "ImportantUsage" conta o que o iOS pode liberar, mas às vezes volta 0.
        let important = values.volumeAvailableCapacityForImportantUsage ?? 0
        let available = important > 0 ? important : Int64(values.volumeAvailableCapacity ?? 0)
        guard available > 0 else { return nil }

        let total = Int64(capacity)
        return (max(total - available, 0), total)
    }

    @MainActor
    static func battery() -> (level: Double?, isCharging: Bool) {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        // -1 quando o iOS não sabe o nível (no simulador, por exemplo).
        let level = device.batteryLevel
        let isCharging = device.batteryState == .charging || device.batteryState == .full
        return (level >= 0 ? Double(level) : nil, isCharging)
    }
}
