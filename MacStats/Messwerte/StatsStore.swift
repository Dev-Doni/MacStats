import SwiftUI

/// Hält die aktuellen Messwerte und ihren Verlauf für die Oberfläche bereit.
@MainActor @Observable
final class StatsStore {
    static let historyLength = 40
    private(set) var readings: [Metric: Reading] = [:]
    private(set) var history: [Metric: [Double]] = [:]
    /// Kurzes Blinzeln der Figuren.
    private(set) var blink = false

    @ObservationIgnored private let sampler = SystemSampler()
    @ObservationIgnored private let queue = DispatchQueue(label: "MacStats.sampler", qos: .utility)
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var ticks = 0
    @ObservationIgnored var wanted: () -> Set<Metric> = { Set(Metric.allCases) }

    subscript(_ metric: Metric) -> Reading { readings[metric] ?? Reading() }

    func start(every interval: Double) {
        timer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = interval * 0.15
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh()
    }

    func stop() { timer?.invalidate(); timer = nil }

    func refresh() {
        let metrics = wanted()
        queue.async { [sampler] in
            let new = sampler.sample(metrics)
            DispatchQueue.main.async { MainActor.assumeIsolated { self.apply(new) } }
        }
        ticks += 1
        if ticks % 4 == 0 {
            blink = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { MainActor.assumeIsolated { self.blink = false } }
        }
    }

    private func apply(_ new: [Metric: Reading]) {
        for (metric, reading) in new {
            if readings[metric] != reading { readings[metric] = reading }
            var h = history[metric] ?? []
            h.append(reading.fraction)
            if h.count > Self.historyLength { h.removeFirst(h.count - Self.historyLength) }
            history[metric] = h
        }
    }

    /// Feste Beispielwerte für Vorschaubilder.
    func loadDemo(_ demo: [Metric: Reading]) {
        readings = demo
        for (m, r) in demo {
            history[m] = (0..<Self.historyLength).map { i in
                min(max(r.fraction + 0.13 * sin(Double(i) * 0.45 + Double(m.rawValue.count)) + 0.06 * sin(Double(i) * 1.3), 0.02), 1)
            }
        }
    }
}
