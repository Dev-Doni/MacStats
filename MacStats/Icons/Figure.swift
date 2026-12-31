import SwiftUI

/// Die selbst gezeichneten Figuren. Alles entsteht als Vektor auf einem 24 × 24-Raster.
enum Figure: String, Codable, CaseIterable, Identifiable {
    case chip, screen, stick, squish, flame, flower, planet, drive, battery
    case cat, bunny, bear, panda, fox, frog, chick, penguin, ghost

    // Passend zum Messwert, siehe MetricFigures.swift
    case cpuChip, cpuLabel, brain, graphicsCard, gpuLabel, cube, ramStick
    case ramLabel, ramSlots, gauge, press, boiler, thermometer, hotChip
    case degreeFlame, caseFan, propeller, deskFan, wifi, globe, arrows
    case ssdLabel, hardDisk, stack, batteryBolt, batteryUpright

    var id: String { rawValue }

    /// Zeichnet sich je nach Messwert anders, z. B. mit Zeiger oder Füllstand.
    var showsLevel: Bool {
        switch self {
        case .squish, .flower, .battery, .ramSlots, .gauge, .thermometer, .hotChip, .caseFan, .propeller, .deskFan,
             .stack, .batteryUpright: true
        default: false
        }
    }

    var hasBlades: Bool { [.caseFan, .propeller, .deskFan, .flower].contains(self) }

    static let gadgets: [Figure] = [.chip, .screen, .stick, .squish, .flame, .flower, .planet, .drive]
    static let animals: [Figure] = [.cat, .fox, .bunny, .bear, .panda, .frog, .chick, .penguin, .ghost]

    /// Die drei Entwürfe, die zu einem Messwert gehören.
    static func matching(_ metric: Metric) -> [Figure] {
        switch metric {
        case .cpu: [.cpuChip, .cpuLabel, .brain]
        case .gpu: [.graphicsCard, .gpuLabel, .cube]
        case .ram: [.ramStick, .ramLabel, .ramSlots]
        case .pressure: [.gauge, .press, .boiler]
        case .temperature: [.thermometer, .hotChip, .degreeFlame]
        case .fan: [.caseFan, .propeller, .deskFan]
        case .network: [.wifi, .globe, .arrows]
        case .disk: [.ssdLabel, .hardDisk, .stack]
        case .battery: [.battery, .batteryBolt, .batteryUpright]
        }
    }

    static func standard(for metric: Metric) -> Figure {
        switch metric {
        case .cpu: .cpuLabel
        case .gpu: .gpuLabel
        case .ram: .ramLabel
        case .pressure: .gauge
        case .temperature: .thermometer
        case .fan: .propeller
        case .network: .wifi
        case .disk: .ssdLabel
        case .battery: .battery
        }
    }

    static func animal(for metric: Metric) -> Figure {
        switch metric {
        case .cpu: .cat
        case .gpu: .fox
        case .ram: .bunny
        case .pressure: .frog
        case .temperature: .chick
        case .fan: .penguin
        case .network: .ghost
        case .disk: .bear
        case .battery: .panda
        }
    }

    var name: String {
        switch self {
        case .chip: "Chip"
        case .screen: "Bildschirm"
        case .stick: "Speicherriegel"
        case .squish: "Knautschi"
        case .flame: "Flämmchen"
        case .flower: "Windblume"
        case .planet: "Planet"
        case .drive: "Laufwerk"
        case .battery: "Batterie mit Ladestand"
        case .cpuChip: "Prozessor"
        case .cpuLabel: "CPU-Schriftzug"
        case .brain: "Rechenhirn"
        case .graphicsCard: "Grafikkarte"
        case .gpuLabel: "GPU-Schriftzug"
        case .cube: "3D-Würfel"
        case .ramStick: "RAM-Riegel"
        case .ramLabel: "RAM-Schriftzug"
        case .ramSlots: "RAM, füllt sich mit"
        case .gauge: "Druckanzeige"
        case .press: "RAM-Presse"
        case .boiler: "Dampfkessel"
        case .thermometer: "Thermometer"
        case .hotChip: "Heißer Chip"
        case .degreeFlame: "Flamme mit °"
        case .caseFan: "Gehäuselüfter"
        case .propeller: "Propeller"
        case .deskFan: "Tischventilator"
        case .wifi: "WLAN"
        case .globe: "Weltkugel"
        case .arrows: "Down & Up"
        case .ssdLabel: "SSD-Schriftzug"
        case .hardDisk: "Klassische Festplatte"
        case .stack: "Speicherstapel"
        case .batteryBolt: "Batterie mit Blitz"
        case .batteryUpright: "Stehende Batterie"
        case .cat: "Katze"
        case .bunny: "Hase"
        case .bear: "Bär"
        case .panda: "Panda"
        case .fox: "Fuchs"
        case .frog: "Frosch"
        case .chick: "Küken"
        case .penguin: "Pinguin"
        case .ghost: "Geist"
        }
    }
}

struct FigureView: View, Animatable {
    var figure: Figure
    var mood: Mood = .happy
    var level: Double = 0.6
    var blink = false
    /// Blickrichtung, je Achse von −1 bis 1.
    var look: CGVector = .zero
    /// Drehung der Lüfterblätter in Grad.
    var turn: Double = 0

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, Double> {
        get { .init(.init(look.dx, look.dy), level) }
        set { look = CGVector(dx: newValue.first.first, dy: newValue.first.second); level = newValue.second }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 24
            context.translateBy(x: (size.width - 24 * scale) / 2, y: (size.height - 24 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            FigurePainter(c: context, mood: mood, level: level, blink: blink, look: look, turn: turn).draw(figure)
        }
        .accessibilityLabel(figure.name)
    }
}

func rgb(_ hex: UInt32) -> Color {
    Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
}

struct FigurePainter {
    let c: GraphicsContext
    let mood: Mood
    let level: Double
    let blink: Bool
    var look: CGVector = .zero
    var turn: Double = 0

    static let ink = rgb(0x33232B)

    // MARK: Werkzeug

    func fill(_ path: Path, _ top: UInt32, _ bottom: UInt32) {
        let r = path.boundingRect
        c.fill(path, with: .linearGradient(Gradient(colors: [rgb(top), rgb(bottom)]),
                                           startPoint: CGPoint(x: r.midX, y: r.minY), endPoint: CGPoint(x: r.midX, y: r.maxY)))
    }
    func fill(_ path: Path, _ color: UInt32, opacity: Double = 1) {
        c.fill(path, with: .color(rgb(color).opacity(opacity)))
    }
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous)
    }
    func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }
    func turned(_ path: Path, _ degrees: Double, around p: CGPoint) -> Path {
        path.applying(CGAffineTransform(translationX: p.x, y: p.y).rotated(by: degrees * .pi / 180).translatedBy(x: -p.x, y: -p.y))
    }
    func mirrored(_ path: Path) -> Path {
        path.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 24, ty: 0))
    }
    func line(_ color: Color, _ width: Double, _ build: (inout Path) -> Void) {
        var p = Path()
        build(&p)
        c.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    /// Weiches Dreieck, z. B. für Ohren.
    func ear(_ a: CGPoint, _ tip: CGPoint, _ b: CGPoint, round: Double) -> Path {
        var p = Path()
        p.move(to: a)
        p.addArc(tangent1End: tip, tangent2End: b, radius: round)
        p.addLine(to: b)
        p.closeSubpath()
        return p
    }

    // MARK: Gesicht

    func face(_ x: Double, _ y: Double, spread: Double = 3.4, ink: Color = Self.ink, cheeks: UInt32? = 0xFF7F96,
              mouth: Bool = true, sweat: CGPoint? = nil) {
        let l = x - spread, r = x + spread
        if let cheeks {
            for side in [l - 1.5, r + 1.5] { fill(oval(side, y + 2.3, 1.35, 0.95), cheeks, opacity: 0.65) }
        }
        for (eye, dir) in [(l, 1.0), (r, -1.0)] {
            if mood == .stressed {
                line(ink, 1.15) {
                    $0.move(to: CGPoint(x: eye - 1.1 * dir, y: y - 1.2))
                    $0.addLine(to: CGPoint(x: eye + 1.0 * dir, y: y))
                    $0.addLine(to: CGPoint(x: eye - 1.1 * dir, y: y + 1.2))
                }
            } else if mood == .asleep || blink {
                line(ink, 1.15) {
                    $0.move(to: CGPoint(x: eye - 1.35, y: y - 0.1))
                    $0.addQuadCurve(to: CGPoint(x: eye + 1.35, y: y - 0.1), control: CGPoint(x: eye, y: y + 1.6))
                }
            } else {
                let ex = eye + look.dx * 1.1, ey = y + look.dy * 0.9
                c.fill(oval(ex, ey, 1.4, 1.6), with: .color(ink))
                fill(oval(ex + 0.45 + look.dx * 0.2, ey - 0.6 + look.dy * 0.3, 0.52, 0.52), 0xFFFFFF)
            }
        }
        if mouth {
            let m = y + 2.3
            switch mood {
            case .asleep:
                line(ink, 0.95) { $0.move(to: CGPoint(x: x - 0.6, y: m + 0.3)); $0.addLine(to: CGPoint(x: x + 0.6, y: m + 0.3)) }
            case .happy:
                line(ink, 1.05) {
                    $0.move(to: CGPoint(x: x - 1.35, y: m - 0.2))
                    $0.addQuadCurve(to: CGPoint(x: x + 1.35, y: m - 0.2), control: CGPoint(x: x, y: m + 1.9))
                }
            case .busy:
                c.fill(oval(x, m + 0.5, 0.95, 1.05), with: .color(ink))
            case .stressed:
                line(ink, 1.05) {
                    $0.move(to: CGPoint(x: x - 1.5, y: m + 0.9))
                    $0.addQuadCurve(to: CGPoint(x: x + 1.5, y: m + 0.9), control: CGPoint(x: x, y: m - 1.3))
                }
            }
        }
        if mood == .stressed, let s = sweat {
            var drop = Path()
            drop.move(to: CGPoint(x: s.x, y: s.y - 2.4))
            drop.addCurve(to: CGPoint(x: s.x, y: s.y + 1.7), control1: CGPoint(x: s.x + 1.0, y: s.y - 0.8), control2: CGPoint(x: s.x + 2.4, y: s.y + 1.7))
            drop.addCurve(to: CGPoint(x: s.x, y: s.y - 2.4), control1: CGPoint(x: s.x - 2.4, y: s.y + 1.7), control2: CGPoint(x: s.x - 1.0, y: s.y - 0.8))
            fill(drop, 0xD8F3FF, 0x58BDF5)
        }
    }

    // MARK: Figuren

    func draw(_ figure: Figure) {
        if let paint = Self.metricFigures[figure] { return paint(self) }
        switch figure {
        case .chip:
            for i in 0..<3 {
                let p = 6.6 + Double(i) * 4.5
                fill(box(p, 1.2, 1.8, 21.6, 0.9), 0x2E9C8B)
                fill(box(1.2, p, 21.6, 1.8, 0.9), 0x2E9C8B)
            }
            fill(box(3.3, 3.3, 17.4, 17.4, 5.2), 0x8FF5DC, 0x3CCBB0)
            face(12, 11.2, sweat: CGPoint(x: 19.6, y: 5.6))

        case .screen:
            fill(box(10, 17, 4, 4, 0.8), 0x7C63C9)
            fill(box(7, 20, 10, 2.2, 1.1), 0xA58CF0)
            fill(box(1.4, 2.6, 21.2, 16, 4.6), 0xD6C6FF, 0x9B7DF2)
            fill(box(3.2, 4.4, 17.6, 12.4, 3), 0xF1EBFF, 0xD9CCFF)
            face(12, 9.6, sweat: CGPoint(x: 20.4, y: 5.2))

        case .stick:
            for i in 0..<6 { fill(box(3.5 + Double(i) * 3.0, 16, 2, 5, 0.8), 0xFFD166) }
            fill(box(1.2, 4.6, 21.6, 14, 4), 0xA9DAFF, 0x57A8F7)
            fill(box(9.8, 4.6, 4.4, 1.5, 0.75), 0x2F78C8)
            face(12, 11, spread: 3.8, sweat: CGPoint(x: 20.6, y: 5.6))

        case .squish:
            // Wird mit steigendem Druck flacher und breiter.
            let squash = [0.0, 0.0, 1.8, 3.4][mood.rawValue] + min(level, 1) * 1.2
            let w = 17.0 + squash * 1.15, h = 17.0 - squash * 1.35
            var p = Path()
            let l = 12 - w / 2, r = 12 + w / 2, t = 21 - h, b = 21.0
            p.move(to: CGPoint(x: 12, y: t))
            p.addCurve(to: CGPoint(x: r, y: b - h * 0.32), control1: CGPoint(x: 12 + w * 0.34, y: t), control2: CGPoint(x: r, y: t + h * 0.26))
            p.addCurve(to: CGPoint(x: 12, y: b), control1: CGPoint(x: r, y: b), control2: CGPoint(x: 12 + w * 0.3, y: b))
            p.addCurve(to: CGPoint(x: l, y: b - h * 0.32), control1: CGPoint(x: 12 - w * 0.3, y: b), control2: CGPoint(x: l, y: b))
            p.addCurve(to: CGPoint(x: 12, y: t), control1: CGPoint(x: l, y: t + h * 0.26), control2: CGPoint(x: 12 - w * 0.34, y: t))
            fill(p, 0xFFC9D6, 0xFF8FA9)
            fill(turned(oval(12 - w * 0.24, t + h * 0.2, 2.0, 1.0), -28, around: CGPoint(x: 12 - w * 0.24, y: t + h * 0.2)), 0xFFFFFF, opacity: 0.7)
            face(12, b - h * 0.48, cheeks: 0xFF5C7F, sweat: CGPoint(x: 20.4, y: t + 0.8))

        case .flame:
            var p = Path()
            p.move(to: CGPoint(x: 12.6, y: 0.8))
            p.addCurve(to: CGPoint(x: 20.6, y: 14.4), control1: CGPoint(x: 13.4, y: 5.2), control2: CGPoint(x: 20.6, y: 7.6))
            p.addCurve(to: CGPoint(x: 12, y: 23), control1: CGPoint(x: 20.6, y: 19.6), control2: CGPoint(x: 16.8, y: 23))
            p.addCurve(to: CGPoint(x: 3.4, y: 14.4), control1: CGPoint(x: 7.2, y: 23), control2: CGPoint(x: 3.4, y: 19.6))
            p.addCurve(to: CGPoint(x: 6.6, y: 7.2), control1: CGPoint(x: 3.4, y: 11.2), control2: CGPoint(x: 5.2, y: 9.4))
            p.addCurve(to: CGPoint(x: 9.2, y: 8.6), control1: CGPoint(x: 7.0, y: 8.8), control2: CGPoint(x: 8.2, y: 9.4))
            p.addCurve(to: CGPoint(x: 12.6, y: 0.8), control1: CGPoint(x: 11.0, y: 7.0), control2: CGPoint(x: 11.6, y: 4.4))
            fill(p, 0xFF7A45, 0xFFA63D)
            fill(oval(12, 16.6, 6.4, 5.4), 0xFFE08A, 0xFFD05C)
            face(12, 15, spread: 3.1, sweat: CGPoint(x: 20.4, y: 7.6))

        case .flower:
            for i in 0..<6 {
                let petal = box(8.4, 0.8, 7.2, 11, 3.6)
                fill(turned(petal, Double(i) * 60 + 30 * min(level, 1) + turn, around: CGPoint(x: 12, y: 12)), i % 2 == 0 ? 0xA5E8FF : 0x7BD3FA)
            }
            fill(oval(12, 12, 7, 7), 0xFFF0A8, 0xFFD45E)
            face(12, 11.2, spread: 3, sweat: CGPoint(x: 19.8, y: 5.4))

        case .planet:
            let center = CGPoint(x: 12, y: 13.4)
            let ring = turned(oval(center.x, center.y, 11.2, 3.5), -16, around: center)
            let style = StrokeStyle(lineWidth: 1.9, lineCap: .round)
            c.stroke(ring, with: .color(rgb(0xFFC46B)), style: style)
            fill(oval(12, 11.6, 8.6, 8.6), 0x9CC2FF, 0x5B83F5)
            fill(oval(8.4, 5.9, 1.5, 0.95), 0xFFFFFF, opacity: 0.55)
            var front = c
            var half = Path()
            half.addRect(CGRect(x: -4, y: 0, width: 32, height: 16))
            front.clip(to: turned(half.applying(CGAffineTransform(translationX: 0, y: center.y)), -16, around: center))
            front.stroke(ring, with: .color(rgb(0xFFDB9A)), style: style)
            face(12, 9.8, spread: 3.2, sweat: CGPoint(x: 19.6, y: 4.6))

        case .drive:
            fill(box(3.2, 1.6, 17.6, 20.8, 4.8), 0xF4F5FB, 0xB9BFD3)
            fill(box(5.4, 17.4, 9, 1.7, 0.85), 0x8990A8)
            fill(oval(17.4, 18.2, 1.15, 1.15), mood == .stressed ? 0xFF5F57 : mood == .busy ? 0xFFBD2E : 0x33D17A)
            face(12, 9.4, sweat: CGPoint(x: 20, y: 5))

        case .battery:
            fill(box(20.4, 9, 3, 6, 1.4), 0x8FA79A)
            fill(box(0.8, 4.4, 20.8, 15.2, 5), 0xEFFBF1, 0xC9E6D0)
            let inner = box(2.5, 6.1, 17.4, 11.8, 3.5)
            var liquid = c
            liquid.clip(to: inner)
            let colors: [UInt32] = mood == .stressed ? [0xFF9C94, 0xFF5F57] : mood == .busy ? [0xFFD98A, 0xFFB52E] : [0x9BF0A2, 0x4FD063]
            liquid.fill(Path(CGRect(x: 2.5, y: 6, width: 17.4 * min(max(level, 0.08), 1), height: 12)),
                        with: .linearGradient(Gradient(colors: colors.map(rgb)), startPoint: CGPoint(x: 0, y: 6), endPoint: CGPoint(x: 0, y: 18)))
            face(11.2, 11, spread: 3.5, sweat: CGPoint(x: 19, y: 5))

        case .cat:
            let e = ear(CGPoint(x: 2.8, y: 12), CGPoint(x: 3.2, y: 0.2), CGPoint(x: 11.4, y: 6), round: 1.6)
            let i = ear(CGPoint(x: 4.6, y: 9), CGPoint(x: 4.6, y: 2.8), CGPoint(x: 8.8, y: 6), round: 0.9)
            for path in [e, mirrored(e)] { fill(path, 0xFFB868, 0xFFA64D) }
            for path in [i, mirrored(i)] { fill(path, 0xFF9FB0) }
            fill(oval(12, 13.4, 10.2, 8.9), 0xFFC581, 0xFF9E45)
            for x in [9.6, 12.0, 14.4] {
                line(rgb(0xE07F2B), 1.2) { $0.move(to: CGPoint(x: x, y: 5.9)); $0.addLine(to: CGPoint(x: x, y: x == 12 ? 8.6 : 7.8)) }
            }
            fill(oval(12, 16, 3.6, 2.7), 0xFFF1DE)
            face(12, 12.7, spread: 4.2, sweat: CGPoint(x: 21, y: 8.4))

        case .bunny:
            let e = turned(box(5.2, 0.2, 4.8, 12, 2.4), -8, around: CGPoint(x: 7.6, y: 12))
            let i = turned(box(6.5, 2, 2.2, 8, 1.1), -8, around: CGPoint(x: 7.6, y: 12))
            for path in [e, mirrored(e)] { fill(path, 0xFFFFFF, 0xE9E4F2) }
            for path in [i, mirrored(i)] { fill(path, 0xFFB3C4) }
            fill(oval(12, 15.6, 9.2, 7.6), 0xFFFFFF, 0xE6E0F0)
            face(12, 14.6, spread: 3.9, sweat: CGPoint(x: 20.8, y: 10))

        case .bear:
            for x in [4.8, 19.2] { fill(oval(x, 5.8, 3.7, 3.7), 0xB97B4E); fill(oval(x, 5.9, 1.9, 1.9), 0xF0C09A) }
            fill(oval(12, 13.2, 10, 9.1), 0xD39A6B, 0xB0713F)
            fill(oval(12, 16.2, 4.4, 3.5), 0xFBE3CC)
            face(12, 12.4, spread: 4.4, mouth: true, sweat: CGPoint(x: 20.8, y: 9))

        case .panda:
            for x in [4.6, 19.4] { fill(oval(x, 5.4, 3.7, 3.7), 0x5B5866) }
            fill(oval(12, 13.2, 10.2, 9.2), 0xFFFFFF, 0xE4E3EC)
            let patch = turned(oval(7.7, 12.8, 2.9, 3.4), 24, around: CGPoint(x: 7.7, y: 12.8))
            for path in [patch, mirrored(patch)] { fill(path, 0x4B4855) }
            // Helle Augen auf den dunklen Flecken, dunkler Mund auf Weiß.
            pandaFace()

        case .fox:
            let e = ear(CGPoint(x: 2.6, y: 12), CGPoint(x: 2.4, y: -0.6), CGPoint(x: 11.2, y: 6.4), round: 1.3)
            let i = ear(CGPoint(x: 4.4, y: 8.6), CGPoint(x: 4.0, y: 2.6), CGPoint(x: 8.4, y: 6), round: 0.8)
            for path in [e, mirrored(e)] { fill(path, 0xFF8552, 0xF46A35) }
            for path in [i, mirrored(i)] { fill(path, 0x5A3340) }
            var head = Path()
            head.move(to: CGPoint(x: 12, y: 4.6))
            head.addCurve(to: CGPoint(x: 22.2, y: 12.4), control1: CGPoint(x: 18, y: 4.6), control2: CGPoint(x: 22.2, y: 8))
            head.addCurve(to: CGPoint(x: 12, y: 22.4), control1: CGPoint(x: 22.2, y: 17.6), control2: CGPoint(x: 15.4, y: 22.4))
            head.addCurve(to: CGPoint(x: 1.8, y: 12.4), control1: CGPoint(x: 8.6, y: 22.4), control2: CGPoint(x: 1.8, y: 17.6))
            head.addCurve(to: CGPoint(x: 12, y: 4.6), control1: CGPoint(x: 1.8, y: 8), control2: CGPoint(x: 6, y: 4.6))
            fill(head, 0xFF9A62, 0xF56F38)
            var white = c
            white.clip(to: head)
            for x in [4.4, 19.6] { white.fill(oval(x, 18.6, 7, 5.6), with: .color(rgb(0xFFF4EA))) }
            white.fill(oval(12, 20.4, 4.4, 4), with: .color(rgb(0xFFF4EA)))
            face(12, 12.6, spread: 4.2, sweat: CGPoint(x: 21, y: 8))

        case .frog:
            for x in [6.6, 17.4] { fill(oval(x, 6.8, 4.4, 4.4), 0x8BE37B) }
            fill(oval(12, 14.4, 10.8, 7.9), 0x9DEB87, 0x57C25A)
            for x in [6.6, 17.4] { fill(oval(x, 6.8, 3.1, 3.1), 0xFFFFFF) }
            for x in [4.8, 19.2] { fill(oval(x, 14.6, 1.7, 1.15), 0xFF8FA3, opacity: 0.75) }
            face(12, 7, spread: 5.4, cheeks: nil, mouth: false, sweat: nil)
            frogMouth()

        case .chick:
            line(rgb(0xFFB52E), 1.6) {
                $0.move(to: CGPoint(x: 12, y: 4)); $0.addQuadCurve(to: CGPoint(x: 9.6, y: 1.2), control: CGPoint(x: 11.8, y: 1.6))
                $0.move(to: CGPoint(x: 12, y: 4)); $0.addQuadCurve(to: CGPoint(x: 14.8, y: 1.6), control: CGPoint(x: 12.6, y: 2))
            }
            for x in [2.6, 21.4] { fill(oval(x, 14.6, 1.9, 3.2), 0xFFC93C) }
            fill(oval(12, 13.2, 9.8, 9.6), 0xFFEE8F, 0xFFD040)
            face(12, 11.6, spread: 4.2, mouth: false, sweat: CGPoint(x: 20.6, y: 7.4))
            beak(CGPoint(x: 12, y: 14.4), 0xFF9838)

        case .penguin:
            fill(oval(12, 12.4, 10.2, 10.8), 0x6B87C9, 0x43599B)
            fill(oval(8.3, 11.6, 5, 5.4), 0xFFFFFF)
            fill(oval(15.7, 11.6, 5, 5.4), 0xFFFFFF)
            fill(oval(12, 16.2, 7.6, 6), 0xFFFFFF, 0xE9EEFA)
            face(12, 11.4, spread: 3.9, mouth: false, sweat: CGPoint(x: 20.8, y: 6.4))
            beak(CGPoint(x: 12, y: 14.2), 0xFFA53C)

        case .ghost:
            var p = Path()
            p.move(to: CGPoint(x: 3, y: 11))
            p.addCurve(to: CGPoint(x: 21, y: 11), control1: CGPoint(x: 3, y: -1.6), control2: CGPoint(x: 21, y: -1.6))
            p.addLine(to: CGPoint(x: 21, y: 20.4))
            for x in stride(from: 21.0, to: 3.1, by: -6.0) {
                p.addCurve(to: CGPoint(x: x - 3, y: 20.4), control1: CGPoint(x: x - 0.2, y: 23.2), control2: CGPoint(x: x - 2.4, y: 23.2))
                p.addCurve(to: CGPoint(x: x - 6, y: 20.4), control1: CGPoint(x: x - 3.6, y: 18.4), control2: CGPoint(x: x - 5.4, y: 18.4))
            }
            p.closeSubpath()
            fill(p, 0xFFFFFF, 0xD3CDF7)
            face(12, 10.6, sweat: CGPoint(x: 20.2, y: 5.4))

        default: break
        }
    }

    private func pandaFace() {
        for x in [8.1, 15.9] {
            if mood == .stressed || mood == .asleep || blink {
                line(.white, 1.1) {
                    $0.move(to: CGPoint(x: x - 1.2, y: 12.4))
                    $0.addQuadCurve(to: CGPoint(x: x + 1.2, y: 12.4), control: CGPoint(x: x, y: mood == .stressed ? 10.6 : 14))
                }
            } else {
                fill(oval(x, 12.4, 1.45, 1.6), 0xFFFFFF)
                c.fill(oval(x + 0.1 + look.dx * 0.5, 12.6 + look.dy * 0.5, 0.85, 1.0), with: .color(Self.ink))
            }
        }
        for x in [4.4, 19.6] { fill(oval(x, 16.6, 1.4, 1), 0xFF8FA3, opacity: 0.65) }
        c.fill(oval(12, 15.2, 1.15, 0.8), with: .color(Self.ink))
        line(Self.ink, 0.95) {
            $0.move(to: CGPoint(x: 10.5, y: 17))
            $0.addQuadCurve(to: CGPoint(x: 13.5, y: 17), control: CGPoint(x: 12, y: mood == .stressed ? 15.8 : 18.6))
        }
    }

    private func frogMouth() {
        line(Self.ink, 1.15) {
            $0.move(to: CGPoint(x: 8.2, y: mood == .stressed ? 17 : 14.6))
            $0.addQuadCurve(to: CGPoint(x: 15.8, y: mood == .stressed ? 17 : 14.6),
                            control: CGPoint(x: 12, y: mood == .stressed ? 13.2 : mood == .busy ? 15.4 : 18.6))
        }
    }

    private func beak(_ p: CGPoint, _ color: UInt32) {
        let open = mood >= .busy ? 0.7 : 0
        fill(oval(p.x, p.y + open, 2.1, 1.3 + open), color)
        line(Self.ink.opacity(0.55), 0.6) {
            $0.move(to: CGPoint(x: p.x - 1.4, y: p.y)); $0.addLine(to: CGPoint(x: p.x + 1.4, y: p.y))
        }
    }
}
