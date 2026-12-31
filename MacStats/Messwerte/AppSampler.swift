import Foundation

/// Was eine App samt ihrer Hilfsprozesse gerade braucht.
struct AppUsage: Identifiable, Equatable {
    /// Pfad der App, oder der Name bei einem Prozess ohne App.
    let id: String
    var value: Double
}

/// Findet die Apps mit dem größten Verbrauch. Nur auf einer Queue verwenden und nur, solange jemand hinschaut.
final class AppSampler: @unchecked Sendable {
    /// Steht für macOS samt allen Diensten, die zu keiner App gehören.
    static let system = "macOS"

    struct Result: Equatable {
        /// Anteil am ganzen Prozessor, 1 heißt: alle Kerne voll beschäftigt. Beim ersten Mal noch unbekannt.
        var cpu: [AppUsage]?
        /// Speicher in Byte, gezählt wie in der Aktivitätsanzeige.
        var memory: [AppUsage]
    }

    private struct Usage { var start: UInt64; var time: UInt64 }
    private var last: [pid_t: Usage] = [:]
    private var lastTicks: (busy: UInt64, total: UInt64, time: UInt64)?
    private var owners: [pid_t: (start: UInt64, name: String)] = [:]

    /// Ordnet Hilfsprozesse ihrer App zu, z. B. die Tabs von Safari. Nicht öffentlich, deshalb mit Rückfallweg.
    private let responsible: (@convention(c) (pid_t) -> pid_t)? = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid")
        .map { unsafeBitCast($0, to: (@convention(c) (pid_t) -> pid_t).self) }

    func reset() { last = [:]; lastTicks = nil; owners = [:] }

    func sample(top count: Int = 3) -> Result {
        var pids = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 64)
        let found = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.stride)))
        let ticks = Self.ticks()
        // Beides in derselben Zeiteinheit, deshalb ohne Umrechnung vergleichbar.
        let elapsed = lastTicks.map { Double(ticks.time - $0.time) * Double(ProcessInfo.processInfo.activeProcessorCount) } ?? 0

        var usage: [pid_t: Usage] = [:]
        var cpu: [String: Double] = [:], memory: [String: Double] = [:]
        for pid in pids.prefix(max(found, 0)) where pid > 0 {
            var info = rusage_info_v4()
            let ok = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
            }
            // Prozesse anderer Benutzer sind gesperrt. Ihre Rechenzeit steckt unten im Rest von macOS.
            guard ok == 0 else { continue }
            let now = Usage(start: info.ri_proc_start_abstime, time: info.ri_user_time + info.ri_system_time)
            usage[pid] = now
            let owner = owner(of: pid, start: now.start)
            memory[owner, default: 0] += Double(info.ri_phys_footprint)
            if elapsed > 0 {
                let before = last[pid].flatMap { $0.start == now.start ? $0.time : nil } ?? 0
                // Neue Prozesse zählen ab ihrem Start, alte ab der letzten Messung.
                let known = last[pid] != nil || now.start > (lastTicks?.time ?? 0)
                if known, now.time > before { cpu[owner, default: 0] += Double(now.time - before) / elapsed }
            }
        }
        defer { last = usage; lastTicks = ticks; owners = owners.filter { usage[$0.key] != nil } }

        memory[Self.system] = nil
        var busiest: [AppUsage]?
        if let old = lastTicks, elapsed > 0, ticks.total > old.total, ticks.busy >= old.busy {
            cpu[Self.system] = nil
            let everything = Double(ticks.busy - old.busy) / Double(ticks.total - old.total)
            cpu[Self.system] = max(everything - cpu.values.reduce(0, +), 0)
            busiest = Self.top(cpu.filter { $0.value >= 0.005 }, count)
        }
        return Result(cpu: busiest, memory: Self.top(memory, count))
    }

    private static func top(_ all: [String: Double], _ count: Int) -> [AppUsage] {
        all.map { AppUsage(id: $0.key, value: $0.value) }.sorted { ($0.value, $1.id) > ($1.value, $0.id) }.prefix(count).map { $0 }
    }

    private func owner(of pid: pid_t, start: UInt64) -> String {
        if let known = owners[pid], known.start == start { return known.name }
        let leader = responsible.map { $0(pid) } ?? pid
        let name = Self.owner(path: Self.path(leader > 0 ? leader : pid) ?? Self.path(pid) ?? "")
        owners[pid] = (start, name)
        return name
    }

    /// Macht aus einem Programmpfad die App, die man kennt.
    static func owner(path: String) -> String {
        // Die äußerste App zählt: Hilfsprogramme stecken als eigene App im Bündel.
        let app = path.range(of: ".app/").map { String(path[..<$0.lowerBound]) + ".app" }
        if let app, app.contains("/Applications/") || app.hasSuffix("/Finder.app") { return app }
        let own = ["/System/", "/usr/", "/bin/", "/sbin/", "/Library/Apple/"]
        if path.isEmpty || (own.contains(where: path.hasPrefix) && !path.hasPrefix("/usr/local/")) { return system }
        return app ?? (path as NSString).lastPathComponent
    }

    private static func path(_ pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        return proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 ? String(cString: buffer) : nil
    }

    private static func ticks() -> (busy: UInt64, total: UInt64, time: UInt64) {
        var info = host_cpu_load_info()
        var size = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / MemoryLayout<integer_t>.stride)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        _ = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &size) }
        }
        let t = info.cpu_ticks
        let busy = UInt64(t.0) + UInt64(t.1) + UInt64(t.3)
        return (busy, busy + UInt64(t.2), mach_absolute_time())
    }
}
