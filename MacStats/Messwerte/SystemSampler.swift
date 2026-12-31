import Foundation
import IOKit
import IOKit.ps

/// Liest die Messwerte direkt aus dem System. Nur auf einer Queue verwenden.
final class SystemSampler: @unchecked Sendable {
    private var lastTicks: [(busy: UInt64, total: UInt64)] = []
    private var lastNetwork: (rx: UInt64, tx: UInt64, time: TimeInterval)?
    private var diskCache: (reading: Reading, time: TimeInterval)?
    private lazy var fanCount = Int(MSFanCount())
    private lazy var fanMax = (0..<fanCount).map { MSFanMaxSpeed(Int32($0)) }.max() ?? 0
    private let performanceCores = SystemSampler.sysctl("hw.perflevel0.logicalcpu", Int32.self).map(Int.init) ?? 0
    private let efficiencyCores = SystemSampler.sysctl("hw.perflevel1.logicalcpu", Int32.self).map(Int.init) ?? 0
    private let totalMemory = Double(ProcessInfo.processInfo.physicalMemory)

    func sample(_ metrics: Set<Metric>) -> [Metric: Reading] {
        var result: [Metric: Reading] = [:]
        for metric in metrics {
            result[metric] = switch metric {
            case .cpu: cpu()
            case .gpu: gpu()
            case .ram: ram()
            case .pressure: pressure()
            case .temperature: temperature()
            case .fan: fan()
            case .network: network()
            case .disk: disk()
            case .battery: battery()
            }
        }
        return result
    }

    // MARK: Einzelne Werte

    private func cpu() -> Reading {
        var count: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        guard host_processor_info(host, PROCESSOR_CPU_LOAD_INFO, &count, &info, &infoCount) == KERN_SUCCESS,
              let info else { return .missing }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: info)),
                          vm_size_t(Int(infoCount) * MemoryLayout<integer_t>.stride))
        }
        let ticks: [(busy: UInt64, total: UInt64)] = (0..<Int(count)).map { core in
            func tick(_ state: Int32) -> UInt64 {
                UInt64(UInt32(bitPattern: info[core * Int(CPU_STATE_MAX) + Int(state)]))
            }
            let busy = tick(CPU_STATE_USER) + tick(CPU_STATE_SYSTEM) + tick(CPU_STATE_NICE)
            return (busy, busy + tick(CPU_STATE_IDLE))
        }
        defer { lastTicks = ticks }
        guard lastTicks.count == ticks.count else { return Reading() }

        func load(_ range: Range<Int>) -> Double {
            var busy = 0.0, total = 0.0
            for i in range where ticks[i].total >= lastTicks[i].total && ticks[i].busy >= lastTicks[i].busy {
                busy += Double(ticks[i].busy - lastTicks[i].busy)
                total += Double(ticks[i].total - lastTicks[i].total)
            }
            return total > 0 ? busy / total : 0
        }
        let all = load(0..<ticks.count)
        var detail = "\(ticks.count) Kerne"
        // Auf Apple-Chips liegen die Effizienzkerne vorn.
        if efficiencyCores > 0, efficiencyCores + performanceCores == ticks.count {
            let e = load(0..<efficiencyCores), p = load(efficiencyCores..<ticks.count)
            detail = "Leistung \(Self.percent(p)) %  ·  Effizienz \(Self.percent(e)) %"
        }
        return .percentage(all, detail: detail, busy: 0.6, stressed: 0.85, asleep: 0.04)
    }

    private func gpu() -> Reading {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS
        else { return .missing }
        defer { IOObjectRelease(iterator) }
        var best: Double?
        var memory = 0.0
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard let stats = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, nil, 0)?
                .takeRetainedValue() as? [String: Any],
                let use = (stats["Device Utilization %"] as? NSNumber)?.doubleValue else { continue }
            best = max(best ?? 0, use / 100)
            memory += (stats["In use system memory"] as? NSNumber)?.doubleValue ?? 0
        }
        guard let best else { return .missing }
        return .percentage(best, detail: "\(Self.gigabytes(memory)) GB Grafikspeicher", busy: 0.6, stressed: 0.88, asleep: 0.02)
    }

    private func ram() -> Reading {
        var stats = vm_statistics64()
        var size = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let ok = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &size)
            }
        }
        guard ok == KERN_SUCCESS else { return .missing }
        // Gleiche Rechnung wie „Verwendeter Speicher“ in der Aktivitätsanzeige.
        let app = Double(stats.internal_page_count) - Double(stats.purgeable_count)
        let pages = max(app, 0) + Double(stats.wire_count) + Double(stats.compressor_page_count)
        let used = pages * Double(getpagesize())
        var reading = Reading.percentage(used / totalMemory,
                                         detail: "\(Self.gigabytes(used)) von \(Int(totalMemory / 1_073_741_824)) GB",
                                         busy: 0.8, stressed: 0.93, asleep: 0)
        reading.gigabytes = Self.gigabytes(used)
        return reading
    }

    private func pressure() -> Reading {
        guard let free = Self.sysctl("kern.memorystatus_level", Int32.self) else { return .missing }
        let level = Self.sysctl("kern.memorystatus_vm_pressure_level", Int32.self) ?? 1
        let swap = Self.sysctl("vm.swapusage", xsw_usage.self).map { Double($0.xsu_used) } ?? 0
        let state = level >= 4 ? "Kritisch" : level >= 2 ? "Erhöht" : "Normal"
        var reading = Reading.percentage(1 - Double(free) / 100, detail: "\(state)  ·  \(Self.gigabytes(swap)) GB Swap",
                                         busy: 2, stressed: 2, asleep: 0)
        // Hier entscheidet das System selbst, was kritisch ist.
        reading.mood = level >= 4 ? .stressed : level >= 2 ? .busy : .happy
        return reading
    }

    private func temperature() -> Reading {
        let t = MSReadChipTemperature()
        guard t > 0 else { return .missing }
        return Reading(fraction: min(max((t - 25) / 80, 0), 1), text: "\(Int(t.rounded()))", unit: "°",
                       detail: t < 60 ? "Schön kühl" : t < 80 ? "Gut warm" : t < 95 ? "Heiß" : "Sehr heiß",
                       mood: t < 80 ? .happy : t < 95 ? .busy : .stressed)
    }

    private func fan() -> Reading {
        guard fanCount > 0 else {
            var r = Reading.missing
            r.detail = "Dieser Mac hat keinen Lüfter"
            return r
        }
        let speed = max((0..<fanCount).map { MSFanSpeed(Int32($0)) }.max() ?? 0, 0)
        let share = fanMax > 0 ? min(speed / fanMax, 1) : 0
        return Reading(fraction: share, text: Int(speed).formatted(.number.locale(Self.german)), unit: "",
                       detail: speed < 1 ? "Steht still" : "U/min, \(Self.percent(share)) % vom Maximum",
                       mood: speed < 1 ? .asleep : share < 0.6 ? .happy : share < 0.85 ? .busy : .stressed)
    }

    private func network() -> Reading {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        guard Darwin.sysctl(&mib, 6, nil, &length, nil, 0) == 0 else { return .missing }
        var buffer = [UInt8](repeating: 0, count: length)
        guard Darwin.sysctl(&mib, 6, &buffer, &length, nil, 0) == 0 else { return .missing }
        var rx: UInt64 = 0, tx: UInt64 = 0
        buffer.withUnsafeBytes { raw in
            var offset = 0
            while offset + MemoryLayout<if_msghdr>.size <= length {
                let header = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr.self)
                guard header.ifm_msglen > 0 else { break }
                if Int32(header.ifm_type) == RTM_IFINFO2, offset + MemoryLayout<if_msghdr2>.size <= length {
                    let info = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
                    var name = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
                    // Nur echte Schnittstellen, sonst zählt ein VPN doppelt.
                    if if_indextoname(UInt32(info.ifm_index), &name) != nil, String(cString: name).hasPrefix("en") {
                        rx += info.ifm_data.ifi_ibytes
                        tx += info.ifm_data.ifi_obytes
                    }
                }
                offset += Int(header.ifm_msglen)
            }
        }
        let now = ProcessInfo.processInfo.systemUptime
        defer { lastNetwork = (rx, tx, now) }
        guard let last = lastNetwork, now > last.time else { return Reading(second: "–") }
        let down = rx >= last.rx ? Double(rx - last.rx) / (now - last.time) : 0
        let up = tx >= last.tx ? Double(tx - last.tx) / (now - last.time) : 0
        return Reading(fraction: min(log10(1 + (down + up) / 1000) / 5, 1), text: Self.rate(down), unit: "",
                       second: Self.rate(up), detail: "↓ \(Self.rate(down))/s  ·  ↑ \(Self.rate(up))/s",
                       mood: down + up < 2_000 ? .asleep : .happy)
    }

    private func disk() -> Reading {
        let now = ProcessInfo.processInfo.systemUptime
        if let diskCache, now - diskCache.time < 30 { return diskCache.reading }
        let url = URL(fileURLWithPath: "/System/Volumes/Data")
        guard let values = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
              let total = values.volumeTotalCapacity, total > 0,
              let free = values.volumeAvailableCapacityForImportantUsage else { return .missing }
        let used = Double(total) - Double(free)
        var reading = Reading.percentage(used / Double(total), detail: "\(Int(Double(free) / 1e9)) GB frei",
                                         busy: 0.88, stressed: 0.95, asleep: 0)
        reading.gigabytes = "\(Int(used / 1e9))"
        diskCache = (reading, now)
        return reading
    }

    private func battery() -> Reading {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else { return .missing }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = d[kIOPSCurrentCapacityKey] as? Int, let maximum = d[kIOPSMaxCapacityKey] as? Int, maximum > 0
            else { continue }
            let share = Double(current) / Double(maximum)
            let charging = d[kIOPSIsChargingKey] as? Bool ?? false
            let plugged = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            let minutes = d[charging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int ?? -1
            let time = minutes > 0 ? String(format: "%d:%02d Std.", minutes / 60, minutes % 60) : nil
            let detail = charging ? (time.map { "Voll in \($0)" } ?? "Lädt")
                : plugged ? "Am Netzteil" : (time.map { "Noch \($0)" } ?? "Batteriebetrieb")
            return Reading(fraction: share, text: "\(Self.percent(share))", unit: "%", detail: detail,
                           mood: plugged ? .happy : share < 0.1 ? .stressed : share < 0.2 ? .busy : .happy)
        }
        var r = Reading.missing
        r.detail = "Keine Batterie gefunden"
        return r
    }

    // MARK: Hilfen

    static let german = Locale(identifier: "de_DE")
    static func percent(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 100).rounded()) }
    static func gigabytes(_ bytes: Double) -> String {
        (bytes / 1_073_741_824).formatted(.number.precision(.fractionLength(1)).locale(german))
    }
    static func rate(_ bytes: Double) -> String {
        if bytes < 1_000_000 { return "\(Int(bytes / 1000)) KB" }
        return (bytes / 1_000_000).formatted(.number.precision(.fractionLength(bytes < 10_000_000 ? 1 : 0)).locale(german)) + " MB"
    }
    private static func sysctl<T>(_ name: String, _: T.Type) -> T? {
        var size = MemoryLayout<T>.size
        let p = UnsafeMutablePointer<T>.allocate(capacity: 1)
        defer { p.deallocate() }
        guard sysctlbyname(name, p, &size, nil, 0) == 0, size == MemoryLayout<T>.size else { return nil }
        return p.pointee
    }
}

extension Reading {
    static var missing: Reading { Reading(text: "–", detail: "Nicht verfügbar", mood: .asleep, available: false) }

    static func percentage(_ value: Double, detail: String, busy: Double, stressed: Double, asleep: Double) -> Reading {
        let v = min(max(value, 0), 1)
        return Reading(fraction: v, text: "\(SystemSampler.percent(v))", unit: "%", detail: detail,
                       mood: v >= stressed ? .stressed : v >= busy ? .busy : v < asleep ? .asleep : .happy)
    }
}
