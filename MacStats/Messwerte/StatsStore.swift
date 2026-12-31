import SwiftUI

/// Hält die aktuellen Messwerte und ihren Verlauf für die Oberfläche bereit.
@MainActor @Observable
final class StatsStore {
    static let historyLength = 40
    private(set) var readings: [Metric: Reading] = [:]
    private(set) var history: [Metric: [Double]] = [:]
    /// Die größten Verbraucher. Wird nur gemessen, solange `wantsApps` das will.
    private(set) var apps: AppSampler.Result?
    /// Kurzes Blinzeln der Figuren.
    private(set) var blink = false

    @ObservationIgnored private let sampler = SystemSampler()
    @ObservationIgnored private let appSampler = AppSampler()
    @ObservationIgnored private let queue = DispatchQueue(label: "MacStats.sampler", qos: .utility)
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var ticks = 0
    @ObservationIgnored private var measuringApps = false
    /// Was gerade zu sehen ist.
    @ObservationIgnored var wanted: () -> Set<Metric> = { Set(Metric.allCases) }
    /// Was unsichtbar im Auge behalten wird, damit sich Notchi rechtzeitig melden kann.
    @ObservationIgnored var watched: () -> Set<Metric> = { [] }
    @ObservationIgnored var wantsApps: () -> Bool = { false }
    @ObservationIgnored var updated: ([Metric: Reading]) -> Void = { _ in }

    subscript(_ metric: Metric) -> Reading { readings[metric] ?? Reading() }
    var running: Bool { timer != nil }

    func start(every interval: Double) {
        timer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick(interval) }
        }
        timer.tolerance = interval * 0.15
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh()
        // Prozessor und Netzwerk brauchen zwei Messpunkte. So steht der erste Wert schon nach einer halben Sekunde da.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            MainActor.assumeIsolated { if self?.running == true { self?.refresh() } }
        }
    }

    func stop() { timer?.invalidate(); timer = nil }

    private func tick(_ interval: Double) {
        // Unsichtbare Werte reichen alle 30 Sekunden.
        refresh(also: ticks % max(Int(30 / interval), 1) == 0 ? watched() : [])
        ticks += 1
        if ticks % 4 == 0 {
            blink = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { MainActor.assumeIsolated { self.blink = false } }
        }
    }

    func refresh(also extra: Set<Metric> = []) {
        let visible = wanted()
        let withApps = wantsApps()
        if withApps != measuringApps {
            measuringApps = withApps
            if withApps {
                apps = nil
                queue.async { [appSampler] in appSampler.reset() }
                // Auch hier braucht es zwei Messpunkte. Darauf soll niemand eine ganze Runde warten.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { MainActor.assumeIsolated { if self.measuringApps { self.refresh() } } }
            }
        }
        queue.async { [sampler, appSampler] in
            let new = sampler.sample(visible.union(extra))
            let apps = withApps ? appSampler.sample() : nil
            DispatchQueue.main.async { MainActor.assumeIsolated { self.apply(new, apps, visible) } }
        }
    }

    private func apply(_ new: [Metric: Reading], _ newApps: AppSampler.Result?, _ visible: Set<Metric>) {
        for (metric, reading) in new {
            if readings[metric] != reading { readings[metric] = reading }
            guard visible.contains(metric), reading.available else { continue }
            var h = history[metric] ?? []
            h.append(reading.fraction)
            if h.count > Self.historyLength { h.removeFirst(h.count - Self.historyLength) }
            history[metric] = h
        }
        if let newApps, measuringApps, newApps != apps { apps = newApps }
        updated(new)
    }

    /// Feste Beispielwerte für Vorschaubilder.
    func loadDemo(_ demo: [Metric: Reading], apps: AppSampler.Result? = nil) {
        readings = demo
        self.apps = apps
        for (m, r) in demo {
            history[m] = (0..<Self.historyLength).map { i in
                min(max(r.fraction + 0.13 * sin(Double(i) * 0.45 + Double(m.rawValue.count)) + 0.06 * sin(Double(i) * 1.3), 0.02), 1)
            }
        }
    }
}
