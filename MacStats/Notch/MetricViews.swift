import SwiftUI

/// Ein Wert, wie er direkt neben der Kamera steht.
struct MetricBadge: View {
    let metric: Metric
    let stats: StatsStore
    let preferences: Preferences

    var body: some View {
        let reading = stats[metric]
        let options = preferences.options(metric)
        let settings = preferences.settings
        let warning = settings.warningColors ? reading.mood.warning : nil
        HStack(spacing: 5) {
            if settings.showIcons {
                IconView(choice: options.icon, size: settings.iconSize, mood: reading.mood,
                         // Winzige Unterschiede sieht man in der Größe nicht, sie würden aber jedes Mal neu zeichnen.
                         level: (reading.fraction * 25).rounded() / 25,
                         blink: stats.blink, tint: warning ?? metric.tint)
            }
            if metric == .network {
                NetworkRates(down: reading.text, up: reading.second ?? "–")
            } else {
                switch options.style {
                case .number: number(reading, options, warning)
                case .ring: RingGauge(value: reading.fraction, color: warning ?? metric.tint)
                case .bar: BarGauge(value: reading.fraction, color: warning ?? metric.tint)
                case .graph:
                    Sparkline(values: stats.history[metric] ?? [], color: warning ?? metric.tint, lineWidth: 1.4)
                        .frame(width: 34, height: 15)
                }
            }
        }
        // Bewusst ohne Animation: Sie würde bei jeder Messung unnötig Strom kosten.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.name)
        .accessibilityValue("\(reading.text) \(reading.unit), \(reading.detail)")
    }

    private func number(_ reading: Reading, _ options: MetricOptions, _ warning: Color?) -> some View {
        let useGB = options.gigabytes && reading.gigabytes != nil
        let text = useGB ? reading.gigabytes! : reading.text
        return HStack(alignment: .firstTextBaseline, spacing: 1) {
            // Der unsichtbare Platzhalter verhindert, dass die Notch bei jeder Ziffer zuckt.
            Text(text.count < 2 ? "88" : text.map { $0.isNumber ? "8" : String($0) }.joined())
                .hidden()
                .overlay(alignment: .trailing) {
                    Text(text).fixedSize()
                }
                .foregroundStyle(warning ?? .white)
            Text(useGB ? "GB" : reading.unit)
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .fixedSize()
    }
}

struct NetworkRates: View {
    var down: String
    var up: String

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            row("arrow.up", up)
            row("arrow.down", down)
        }
        .frame(width: 50, alignment: .trailing)
    }

    private func row(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 2) {
            Text(text).font(.system(size: 9.5, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
            Image(systemName: symbol).font(.system(size: 6.5, weight: .heavy)).foregroundStyle(.white.opacity(0.55))
        }
        .lineLimit(1)
        .fixedSize()
    }
}

struct RingGauge: View {
    var value: Double
    var color: Color
    var size: CGFloat = 17
    var width: CGFloat = 3

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.25), lineWidth: width)
            Circle().trim(from: 0, to: max(value, 0.015))
                .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(width / 2)
        .frame(width: size, height: size)
    }
}

struct BarGauge: View {
    var value: Double
    var color: Color
    var width: CGFloat = 34
    var height: CGFloat = 6

    var body: some View {
        Capsule().fill(color.opacity(0.25))
            .overlay(alignment: .leading) {
                Capsule().fill(color).frame(width: max(width * value, height))
            }
            .frame(width: width, height: height)
    }
}

struct Sparkline: View {
    var values: [Double]
    var color: Color
    var lineWidth: CGFloat = 1.75

    var body: some View {
        Canvas { context, size in
            guard values.count > 1 else { return }
            let step = size.width / CGFloat(StatsStore.historyLength - 1)
            let h = size.height - lineWidth
            let points = values.enumerated().map { i, v in
                CGPoint(x: size.width - CGFloat(values.count - 1 - i) * step, y: lineWidth / 2 + h * (1 - min(max(v, 0), 1)))
            }
            var line = Path()
            line.move(to: points[0])
            for (a, b) in zip(points, points.dropFirst()) {
                let mid = (a.x + b.x) / 2
                line.addCurve(to: b, control1: CGPoint(x: mid, y: a.y), control2: CGPoint(x: mid, y: b.y))
            }
            var area = line
            area.addLine(to: CGPoint(x: size.width, y: size.height))
            area.addLine(to: CGPoint(x: points[0].x, y: size.height))
            area.closeSubpath()
            context.fill(area, with: .linearGradient(Gradient(colors: [color.opacity(0.35), color.opacity(0)]),
                                                     startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

/// Karte in der aufgeklappten Ansicht.
struct MetricCard: View {
    let metric: Metric
    let stats: StatsStore
    let preferences: Preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let reading = stats[metric]
        let color = (preferences.settings.warningColors ? reading.mood.warning : nil) ?? metric.tint
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                IconView(choice: preferences.options(metric).icon, size: 28, mood: reading.mood, level: reading.fraction,
                         blink: stats.blink, tint: color, spinning: metric == .fan && reading.fraction > 0 && !reduceMotion)
                Text(metric.name).font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.7))
                Spacer(minLength: 4)
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text(reading.text).font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Text(reading.unit).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white.opacity(0.55))
                }
                .monospacedDigit()
            }
            .lineLimit(1)
            Sparkline(values: stats.history[metric] ?? [], color: color).frame(height: 26)
            Text(reading.detail).font(.system(size: 10.5)).monospacedDigit().foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(12)
        .background(.white.opacity(0.09), in: .rect(cornerRadius: 16, style: .continuous))
        .animation(.smooth(duration: 0.5), value: reading)
        .accessibilityElement(children: .combine)
    }
}
