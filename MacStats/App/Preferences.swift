import SwiftUI

enum DisplayStyle: String, Codable, CaseIterable, Identifiable {
    case number, ring, bar, graph
    var id: String { rawValue }
    var name: String {
        switch self {
        case .number: "Zahl"
        case .ring: "Ring"
        case .bar: "Balken"
        case .graph: "Verlauf"
        }
    }
}

enum Side: String, Codable { case left, right }

struct MetricOptions: Codable, Equatable {
    var icon: IconChoice
    var style: DisplayStyle = .number
    var gigabytes = false
}

struct Settings: Codable, Equatable {
    var left: [Metric] = [.cpu, .gpu]
    var right: [Metric] = [.ram, .pressure]
    var options: [String: MetricOptions] = [:]
    var showIcons = true
    var symmetric = true
    var warningColors = true
    var cornerRadius = 10.0
    var iconSize = 18.0
    var interval = 2.0
    var openOnHover = false
    var yieldToMenuBar = false
    var hideInFullScreen = false
    var powerMoments = true
    var alertMoments = true
    var showTopApps = true
}

// Einstellungen überleben jedes Update: Was fehlt oder unbekannt ist, bekommt den Standardwert, der Rest bleibt.
extension Settings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, into value: inout T) {
            if let stored = try? c.decode(T.self, forKey: key) { value = stored }
        }
        func metrics(_ key: CodingKeys, into value: inout [Metric]) {
            if let stored = try? c.decode([String].self, forKey: key) { value = stored.compactMap(Metric.init(rawValue:)) }
        }
        self.init()
        metrics(.left, into: &left)
        metrics(.right, into: &right)
        if let stored = try? c.decode([String: Lenient<MetricOptions>].self, forKey: .options) { options = stored.compactMapValues(\.value) }
        read(.showIcons, into: &showIcons)
        read(.symmetric, into: &symmetric)
        read(.warningColors, into: &warningColors)
        read(.cornerRadius, into: &cornerRadius)
        read(.iconSize, into: &iconSize)
        read(.interval, into: &interval)
        read(.openOnHover, into: &openOnHover)
        read(.yieldToMenuBar, into: &yieldToMenuBar)
        read(.hideInFullScreen, into: &hideInFullScreen)
        read(.powerMoments, into: &powerMoments)
        read(.alertMoments, into: &alertMoments)
        read(.showTopApps, into: &showTopApps)
    }
}

extension MetricOptions {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(icon: try c.decode(IconChoice.self, forKey: .icon))
        if let stored = try? c.decode(DisplayStyle.self, forKey: .style) { style = stored }
        if let stored = try? c.decode(Bool.self, forKey: .gigabytes) { gigabytes = stored }
    }
}

/// Ein Eintrag, der unlesbar sein darf, ohne die anderen mitzureißen.
private struct Lenient<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) throws { value = try? Value(from: decoder) }
}

@MainActor @Observable
final class Preferences {
    private static let key = "settings"
    @ObservationIgnored private let persist: Bool
    var settings: Settings { didSet { if settings != oldValue { save() } } }

    init(persist: Bool = true) {
        self.persist = persist
        if persist, let data = UserDefaults.standard.data(forKey: Self.key),
           let stored = try? JSONDecoder().decode(Settings.self, from: data) {
            settings = stored
        } else {
            settings = Settings()
        }
        if persist { adoptNewStandardIcons() }
    }

    /// Einmalig: Wer noch das alte Standard-Icon eines Werts hat, bekommt das neue. Eigene Auswahl bleibt.
    private func adoptNewStandardIcons() {
        guard !UserDefaults.standard.bool(forKey: "metricIcons") else { return }
        UserDefaults.standard.set(true, forKey: "metricIcons")
        let old: [Metric: Figure] = [.cpu: .chip, .gpu: .screen, .ram: .stick, .pressure: .squish, .temperature: .flame,
                                     .fan: .flower, .network: .planet, .disk: .drive]
        for (metric, figure) in old where settings.options[metric.rawValue]?.icon == .figure(figure) {
            settings.options[metric.rawValue]?.icon = .figure(.standard(for: metric))
        }
        save()
    }

    private func save() {
        guard persist, let data = try? JSONEncoder().encode(settings) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }

    var shown: [Metric] { settings.left + settings.right }

    func options(_ metric: Metric) -> MetricOptions {
        settings.options[metric.rawValue] ?? MetricOptions(icon: .figure(.standard(for: metric)))
    }

    func binding<T>(_ metric: Metric, _ path: WritableKeyPath<MetricOptions, T>) -> Binding<T> {
        Binding {
            self.options(metric)[keyPath: path]
        } set: { value in
            var o = self.options(metric)
            o[keyPath: path] = value
            self.settings.options[metric.rawValue] = o
        }
    }

    func side(of metric: Metric) -> Side? {
        settings.left.contains(metric) ? .left : settings.right.contains(metric) ? .right : nil
    }

    /// Verschiebt einen Wert auf eine Seite (nil blendet ihn aus), optional vor einen anderen.
    func move(_ metric: Metric, to side: Side?, before target: Metric? = nil) {
        guard metric != target else { return }
        var s = settings
        s.left.removeAll { $0 == metric }
        s.right.removeAll { $0 == metric }
        func insert(_ list: inout [Metric]) {
            let i = target.flatMap { list.firstIndex(of: $0) } ?? list.endIndex
            list.insert(metric, at: i)
        }
        switch side {
        case .left: insert(&s.left)
        case .right: insert(&s.right)
        case nil: break
        }
        settings = s
    }

    func shift(_ metric: Metric, by delta: Int) {
        func shifted(_ list: [Metric]) -> [Metric] {
            guard let i = list.firstIndex(of: metric), list.indices.contains(i + delta) else { return list }
            var l = list
            l.swapAt(i, i + delta)
            return l
        }
        settings.left = shifted(settings.left)
        settings.right = shifted(settings.right)
    }

    /// Setzt alle Werte mit diesem eigenen Bild auf ihr Standardsymbol zurück.
    func forgetImage(_ name: String) {
        for metric in Metric.allCases where options(metric).icon == .image(name) {
            settings.options[metric.rawValue]?.icon = .figure(.standard(for: metric))
        }
    }

    func applyIconSet(_ set: IconSet) {
        for metric in Metric.allCases {
            var o = options(metric)
            o.icon = set.icon(for: metric)
            settings.options[metric.rawValue] = o
        }
    }
}
