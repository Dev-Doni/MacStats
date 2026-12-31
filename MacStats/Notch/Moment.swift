import SwiftUI

/// Eine kurze Meldung, für die sich die Notch von selbst öffnet.
struct Moment: Equatable {
    enum Kind { case plugged, unplugged, batteryLow, memory, heat, disk }
    var kind: Kind
    /// Steht rechts neben der Kamera, z. B. „52 %“.
    var value: String
    var level: Double
    var charging = false

    var metric: Metric {
        switch kind {
        case .plugged, .unplugged, .batteryLow: .battery
        case .memory: .pressure
        case .heat: .temperature
        case .disk: .disk
        }
    }
    var title: String {
        switch kind {
        case .plugged: charging ? "Lädt" : level > 0.99 ? "Voll" : "Am Netzteil"
        case .unplugged: "Batterie"
        case .batteryLow: "Batterie schwach"
        case .memory: "Speicher knapp"
        case .heat: "Ganz schön heiß"
        case .disk: "Fast voll"
        }
    }
    var isAlert: Bool { kind != .plugged && kind != .unplugged }
    var mood: Mood { isAlert ? .stressed : .happy }
    var color: Color {
        if isAlert { return Mood.stressed.warning ?? .red }
        return kind == .plugged ? Color(red: 0.35, green: 0.9, blue: 0.45) : .white
    }
    /// Stärke des Schimmers um die Notch.
    var glow: Double { isAlert ? 0.75 : kind == .plugged ? 0.55 : 0.2 }
    var duration: Double { isAlert ? 4.5 : 2.8 }

    static func power(_ state: PowerState, _ kind: Kind) -> Moment {
        Moment(kind: kind, value: "\(SystemSampler.percent(state.share)) %", level: state.share, charging: state.charging)
    }
}

/// Entscheidet, wann sich Notchi meldet. Kennt weder Uhr noch Fenster und lässt sich deshalb gut testen.
struct MomentRules {
    private var power: PowerState?
    private var since: [Moment.Kind: TimeInterval] = [:]
    private var told: Set<Moment.Kind> = []
    private var quietUntil: [Moment.Kind: TimeInterval] = [:]

    /// Beim Umstecken und genau dann, wenn die Batterie unter 20 oder 10 Prozent fällt.
    mutating func next(_ new: PowerState) -> Moment? {
        defer { power = new }
        // Beim Start ist noch nichts passiert.
        guard let old = power else { return nil }
        if new.plugged != old.plugged { return .power(new, new.plugged ? .plugged : .unplugged) }
        guard !new.plugged else { return nil }
        let crossed = [0.1, 0.2].contains { old.share > $0 && new.share <= $0 }
        return crossed ? .power(new, .batteryLow) : nil
    }

    /// Meldet nur, was eine Weile anhält, jeden Zwischenfall nur einmal und danach erst wieder nach einer Pause.
    mutating func next(_ readings: [Metric: Reading], now: TimeInterval) -> Moment? {
        let rules: [(kind: Moment.Kind, metric: Metric, hold: TimeInterval, pause: TimeInterval)] = [
            (.memory, .pressure, 2, 900), (.heat, .temperature, 20, 900), (.disk, .disk, 0, 86_400),
        ]
        for (kind, metric, hold, pause) in rules {
            guard let reading = readings[metric], reading.available else { continue }
            guard reading.mood == .stressed else {
                since[kind] = nil
                told.remove(kind)
                continue
            }
            let start = since[kind] ?? now
            since[kind] = start
            guard now - start >= hold, !told.contains(kind), now >= quietUntil[kind] ?? 0 else { continue }
            told.insert(kind)
            quietUntil[kind] = now + pause
            return Moment(kind: kind, value: kind == .disk ? reading.detail : reading.text + (metric == .temperature ? "°" : " %"),
                          level: reading.fraction)
        }
        return nil
    }
}

/// Eine Hälfte der Meldung: links Figur und Titel, rechts der Wert.
struct MomentWing: View {
    let moment: Moment
    let side: Side
    let icon: IconChoice
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var level = 0.0
    @State private var wiggle = false

    var body: some View {
        HStack(spacing: 6) {
            if side == .left {
                IconView(choice: icon, size: 21, mood: moment.mood, level: level, tint: moment.color)
                    .keyframeAnimator(initialValue: 0.0, trigger: wiggle) { view, angle in
                        view.rotationEffect(.degrees(angle))
                    } keyframes: { _ in
                        for angle in [-13.0, 12, -9, 7, -3, 0] { CubicKeyframe(angle, duration: 0.09) }
                    }
                Text(moment.title).foregroundStyle(.white)
            } else {
                Text(moment.value).foregroundStyle(moment.color).monospacedDigit()
                if moment.charging { Image(systemName: "bolt.fill").font(.system(size: 10.5, weight: .bold)).foregroundStyle(moment.color) }
            }
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .lineLimit(1)
        .padding(.horizontal, 13)
        .onAppear {
            // Die Batterie füllt sich beim Erscheinen, eine Warnung wackelt.
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.9).delay(0.15)) { level = moment.level }
            if moment.isAlert, !reduceMotion { wiggle = true }
        }
    }
}
