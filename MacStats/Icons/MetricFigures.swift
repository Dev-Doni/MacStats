import SwiftUI

/// Figuren, die auf einen Blick zu ihrem Messwert passen: drei je Wert.
extension FigurePainter {
    func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
    func shape(_ build: (inout Path) -> Void) -> Path { var p = Path(); build(&p); return p }
    /// Füllt und rundet die Ecken über eine Kontur in derselben Farbe.
    func soft(_ p: Path, _ a: UInt32, _ b: UInt32, _ w: Double) {
        let r = p.boundingRect.insetBy(dx: -w / 2, dy: -w / 2)
        let g = GraphicsContext.Shading.linearGradient(Gradient(colors: [rgb(a), rgb(b)]), startPoint: pt(r.midX, r.minY), endPoint: pt(r.midX, r.maxY))
        c.stroke(p, with: g, style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
        c.fill(p, with: g)
    }

    /// Gesicht in beliebiger Größe; `size` 1 entspricht den bisherigen Figuren.
    func mini(_ x: Double, _ y: Double, _ size: Double, spread: Double = 3.4, ink: Color = Self.ink, cheeks: UInt32? = 0xFF7F96, mouth: Bool = true) {
        var g = c
        g.translateBy(x: x, y: y); g.scaleBy(x: size, y: size)
        FigurePainter(c: g, mood: mood, level: level, blink: blink, look: look).face(0, 0, spread: spread, ink: ink, cheeks: cheeks, mouth: mouth)
    }
    func label(_ text: String, _ x: Double, _ y: Double, _ size: Double, _ color: UInt32 = 0xFFFFFF) {
        c.draw(Text(text).font(.system(size: size, weight: .black, design: .rounded)).foregroundStyle(rgb(color)), at: pt(x, y))
    }
    func drop(_ x: Double, _ y: Double) {
        guard mood == .stressed else { return }
        let d = shape { p in
            p.move(to: pt(x, y - 2.6)); p.addCurve(to: pt(x, y + 1.9), control1: pt(x + 1, y - 0.8), control2: pt(x + 2.6, y + 1.9))
            p.addCurve(to: pt(x, y - 2.6), control1: pt(x - 2.6, y + 1.9), control2: pt(x - 1, y - 0.8))
        }
        fill(d, 0xD8F3FF, 0x58BDF5)
    }
    func pins(_ a: UInt32, _ b: UInt32) {
        for i in 0..<4 {
            let p = 5.0 + Double(i) * 4.0
            fill(box(p, 0.6, 2, 22.8, 0.8), a, b); fill(box(0.6, p, 22.8, 2, 0.8), a, b)
        }
    }
    func bolt(_ x: Double, _ y: Double, _ s: Double) -> Path {
        shape { p in
            for (i, q) in [(0.6, -4.0), (-2.6, 0.7), (-0.3, 0.7), (-0.8, 4.0), (2.6, -0.9), (0.3, -0.9)].enumerated() {
                let v = pt(x + q.0 * s, y + q.1 * s); if i == 0 { p.move(to: v) } else { p.addLine(to: v) }
            }
            p.closeSubpath()
        }
    }
    func flame(_ x: Double, _ bottom: Double, _ s: Double) -> Path {
        shape { p in
            p.move(to: pt(12.6, 0.8)); p.addCurve(to: pt(20.6, 14.4), control1: pt(13.4, 5.2), control2: pt(20.6, 7.6))
            p.addCurve(to: pt(12, 23), control1: pt(20.6, 19.6), control2: pt(16.8, 23)); p.addCurve(to: pt(3.4, 14.4), control1: pt(7.2, 23), control2: pt(3.4, 19.6))
            p.addCurve(to: pt(6.6, 7.2), control1: pt(3.4, 11.2), control2: pt(5.2, 9.4)); p.addCurve(to: pt(9.2, 8.6), control1: pt(7, 8.8), control2: pt(8.2, 9.4))
            p.addCurve(to: pt(12.6, 0.8), control1: pt(11, 7), control2: pt(11.6, 4.4))
        }.applying(CGAffineTransform(translationX: x, y: bottom).scaledBy(x: s, y: s).translatedBy(x: -12, y: -23))
    }
    func blades(_ x: Double, _ y: Double, _ r: Double, _ n: Int, _ a: UInt32, _ b: UInt32, turn: Double = 0) {
        let blade = shape { p in
            p.move(to: pt(x, y)); p.addCurve(to: pt(x + r * 0.42, y - r * 0.9), control1: pt(x - r * 0.62, y - r * 0.4), control2: pt(x - r * 0.3, y - r * 1.12))
            p.addCurve(to: pt(x, y), control1: pt(x + r * 0.78, y - r * 0.72), control2: pt(x + r * 0.3, y - r * 0.3))
        }
        for i in 0..<n { fill(turned(blade, Double(i) * 360 / Double(n) + turn, around: pt(x, y)), a, b) }
    }
    func ramStick(_ y: Double, _ h: Double, _ a: UInt32 = 0x5FD693, _ b: UInt32 = 0x2FA468) {
        for i in 0..<8 where i != 3 { fill(box(1.9 + Double(i) * 2.6, y + h - 1.6, 1.8, 4, 0.5), 0xFFE08A, 0xF5B83D) }
        fill(box(0.4, y, 23.2, h, 1.8), a, b)
    }

    static let metricFigures: [Figure: (FigurePainter) -> Void] = [
        // CPU
        .cpuChip: { f in
            f.pins(0xFFE08A, 0xF0B03A)
            f.fill(f.box(2.8, 2.8, 18.4, 18.4, 3.4), 0x3FB99F, 0x1F8D78)
            f.fill(f.box(5.2, 5.2, 13.6, 13.6, 2.4), 0xEAF2F5, 0xBFCDD6)
            f.mini(12, 11.2, 0.92, spread: 3.1); f.drop(20.6, 4.6)
        },
        .cpuLabel: { f in
            f.pins(0xFFE08A, 0xF0B03A)
            f.fill(f.box(2.6, 2.6, 18.8, 18.8, 3.6), 0x5BE0C2, 0x24A68C)
            f.mini(12, 8, 0.86, spread: 3.8, mouth: false)
            f.label("CPU", 12, 15.6, 6.9, 0x0D4A3E); f.drop(20.6, 4.6)
        },
        .brain: { f in
            let half = f.shape { p in
                for (x, y, r) in [(8.6, 5.6, 4.2), (5, 9.6, 4), (4.8, 14.6, 3.9), (8.6, 17.6, 4.3)] as [(Double, Double, Double)] { p.addPath(f.oval(x, y, r, r)) }
                p.addPath(f.box(5, 5, 7.2, 14, 1))
            }
            f.fill(half, 0xFFBBD0, 0xFF86AC); f.fill(f.mirrored(half), 0xFFBBD0, 0xFF86AC)
            for s in [-1.0, 1] {
                f.line(rgb(0xE0608C), 1.1) { p in
                    p.move(to: f.pt(12 + s * 2, 4.4)); p.addQuadCurve(to: f.pt(12 + s * 5.6, 6.6), control: f.pt(12 + s * 3, 7.6))
                    p.move(to: f.pt(12 + s * 2.4, 19.4)); p.addQuadCurve(to: f.pt(12 + s * 6, 17.6), control: f.pt(12 + s * 3.4, 16.6))
                }
            }
            f.line(rgb(0xE0608C), 1.1) { p in p.move(to: f.pt(12, 2.4)); p.addLine(to: f.pt(12, 7.4)); p.move(to: f.pt(12, 17.6)); p.addLine(to: f.pt(12, 21)) }
            f.mini(12, 11.4, 0.95, spread: 3.9, cheeks: 0xF0407A); f.drop(21.4, 4)
        },
        // GPU
        .graphicsCard: { f in
            f.fill(f.box(4.6, 17, 11, 3.6, 0.6), 0xFFE08A, 0xF0B03A)
            f.fill(f.box(0.2, 2.6, 2.4, 19, 0.9), 0xDDE3EE, 0x9BA7BC)
            f.fill(f.box(1.8, 4.6, 22, 13.6, 2.8), 0xAE8BFF, 0x7350E0)
            for x in [7.8, 17.8] {
                f.fill(f.oval(x, 11.2, 4.7, 4.7), 0x2E2350)
                f.blades(x, 11.2, 4.2, 5, 0x8E78D8, 0x6A54BC)
                if f.mood == .asleep || f.mood == .stressed { f.fill(f.oval(x, 11.2, 2.7, 2.7), 0xFFFFFF) } else {
                    f.fill(f.oval(x, 11.2, 2.7, 2.7), 0xFFFFFF); f.c.fill(f.oval(x + f.look.dx * 0.9, 11.4 + f.look.dy * 0.8, 1.6, 1.7), with: .color(Self.ink)); f.fill(f.oval(x + 0.6 + f.look.dx * 0.9, 10.6 + f.look.dy * 0.8, 0.6, 0.6), 0xFFFFFF)
                }
            }
            if f.mood == .asleep || f.mood == .stressed { f.mini(12.8, 11.2, 1, spread: 5, cheeks: nil, mouth: false) }
            f.line(Self.ink, 1) { p in
                let up = f.mood == .stressed
                p.move(to: f.pt(11.7, up ? 15.6 : 14.8)); p.addQuadCurve(to: f.pt(13.9, up ? 15.6 : 14.8), control: f.pt(12.8, up ? 14 : 16.6))
            }
            f.drop(22, 4.4)
        },
        .gpuLabel: { f in
            f.pins(0xFFE08A, 0xF0B03A)
            f.fill(f.box(2.6, 2.6, 18.8, 18.8, 3.6), 0xC5A8FF, 0x8460EA)
            f.mini(12, 8, 0.86, spread: 3.8, mouth: false)
            f.label("GPU", 12, 15.6, 6.9, 0x2E1A66); f.drop(20.6, 4.6)
        },
        .cube: { f in
            func poly(_ q: [(Double, Double)]) -> Path { f.shape { p in for (i, v) in q.enumerated() { if i == 0 { p.move(to: f.pt(v.0, v.1)) } else { p.addLine(to: f.pt(v.0, v.1)) } }; p.closeSubpath() } }
            f.soft(poly([(12, 2.2), (20.8, 6.6), (12, 11), (3.2, 6.6)]), 0xFFC1E3, 0xFF8FCB, 1.6)
            f.soft(poly([(2.8, 7.8), (11.4, 12), (11.4, 21.8), (2.8, 17.4)]), 0xB99BFF, 0x8A63F0, 1.6)
            f.soft(poly([(21.2, 7.8), (12.6, 12), (12.6, 21.8), (21.2, 17.4)]), 0x7FC4FF, 0x4B8DF5, 1.6)
            f.mini(12, 13.8, 0.95, spread: 4.2); f.drop(21.6, 4)
        },
        // RAM
        .ramStick: { f in
            f.ramStick(4.4, 14)
            for x in [1.8, 18.2] { f.fill(f.box(x, 6.6, 4, 8.6, 0.9), 0x3A4152, 0x232938) }
            f.mini(12, 10, 0.95, spread: 3.1); f.drop(21.6, 4)
        },
        .ramLabel: { f in
            f.ramStick(2.6, 16.6, 0x8CCBFF, 0x3F8FEE)
            f.mini(12, 6.8, 0.8, spread: 4.4, mouth: false)
            f.label("RAM", 12, 13.8, 7.8, 0x0C3468); f.drop(21.6, 4)
        },
        .ramSlots: { f in
            f.ramStick(3, 15.6, 0x4A5570, 0x2F3850)
            let on: (UInt32, UInt32) = f.mood == .stressed ? (0xFF9C94, 0xFF5F57) : f.mood == .busy ? (0xFFD98A, 0xFFB52E) : (0x8FF5B8, 0x3FCF7F)
            for i in 0..<4 {
                let lit = f.level > Double(i) * 0.25
                f.fill(f.box(2.2 + Double(i) * 5.05, 4.8, 4.4, 4.4, 1), lit ? on.0 : 0x5F6B88, lit ? on.1 : 0x5F6B88)
            }
            f.mini(12, 12.6, 0.85, spread: 3.6, ink: .white); f.drop(21.8, 3.4)
        },
        // Speicherdruck
        .gauge: { f in
            f.fill(f.oval(12, 12, 11.4, 11.4), 0xFFFFFF, 0xCBD2E0)
            f.fill(f.oval(12, 12, 9.6, 9.6), 0x2D3448, 0x1C2131)
            for (from, to, col) in [(150.0, 246.0, 0x4FD98A), (254.0, 306.0, 0xFFC240), (314.0, 390.0, 0xFF5F57)] as [(Double, Double, UInt32)] {
                var p = Path(); p.addArc(center: f.pt(12, 12), radius: 7.6, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false)
                f.c.stroke(p, with: .color(rgb(col)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
            let a = (150 + 240 * f.level) * .pi / 180
            f.line(.white, 1.8) { p in p.move(to: f.pt(12, 12)); p.addLine(to: f.pt(12 + cos(a) * 6.6, 12 + sin(a) * 6.6)) }
            f.fill(f.oval(12, 12, 1.7, 1.7), 0xFFFFFF)
            f.mini(12, 16, 0.72, spread: 3.2, ink: .white, cheeks: 0xFF7F96); f.drop(21.4, 4)
        },
        .press: { f in
            let s = [0.0, 0, 1.3, 2.4][f.mood.rawValue]
            for (y, d) in [(0.4 + s, 1.0), (23.6 - s, -1.0)] {
                f.fill(f.box(10.2, d > 0 ? 0 : y - 3, 3.6, abs(d > 0 ? y + 3 : 24 - y + 3), 0.6), 0x8D98AE)
                f.fill(f.box(1.4, d > 0 ? y + 1.8 : y - 4.8, 21.2, 3, 1.1), 0xFFCB57, 0xF29A2E)
            }
            let top = 5.6 + s, h = 12.8 - 2 * s, w = 17 + s * 2.2
            f.fill(f.box(12 - w / 2, top, w, h, 2.4 + s * 0.6), 0x7BE6A8, 0x36B374)
            for x in [12 - w / 2 + 1, 12 + w / 2 - 3] { f.fill(f.box(x, top + 1.8, 2, h - 3.6, 0.6), 0x2A3344) }
            f.mini(12, 11.2, 0.84, spread: 3); f.drop(22.4, 8)
        },
        .boiler: { f in
            for (i, x) in [7.0, 12, 17].enumerated() where f.mood >= .busy || i == 1 {
                f.line(rgb(0xDDF1FF).opacity(0.9), 1.5) { p in p.move(to: f.pt(x, 4)); p.addCurve(to: f.pt(x, 0.8), control1: f.pt(x + 1.8, 3), control2: f.pt(x - 1.8, 1.8)) }
            }
            for x in [0.4, 19.6] { f.fill(f.box(x, 11.4, 4, 3.2, 1.4), 0x3A4152) }
            f.fill(f.box(2.4, 8.6, 19.2, 14.6, 4.6), 0xFFA4AE, 0xF0566C)
            f.fill(f.box(1.6, 7.4, 20.8, 3.2, 1.6), 0xF4F6FB, 0xBFC8D8); f.fill(f.box(10, 4.8, 4, 3.2, 1.1), 0x3A4152)
            f.mini(12, 14.8, 1, spread: 3.7, cheeks: 0xFFD0D6); f.drop(21.4, 5)
        },
        // Temperatur
        .thermometer: { f in
            f.fill(f.box(7.8, 0.4, 8.4, 17, 4.2), 0xFFFFFF, 0xDDE4EF); f.fill(f.oval(12, 16.4, 7.4, 7.2), 0xFFFFFF, 0xCFD8E6)
            let h = 2 + 9 * f.level
            f.fill(f.box(10.1, 12.4 - h, 3.8, h + 3, 1.9), 0xFF6B61); f.fill(f.oval(12, 16.4, 5.9, 5.7), 0xFF8F80, 0xF7483F)
            for y in [4.0, 6.8, 9.6] { f.line(rgb(0x9AA8BD), 0.9) { p in p.move(to: f.pt(17.6, y)); p.addLine(to: f.pt(20.2, y)) } }
            f.mini(12, 15.6, 0.82, spread: 3, cheeks: 0xFFC0B8); f.drop(20.6, 13)
        },
        .hotChip: { f in
            for (x, s) in [(6.4, 0.5), (17.6, 0.5), (12, 0.66)] { f.fill(f.flame(x, 13.5, s * (0.85 + 0.25 * f.level)), 0xFF6A3D, 0xFFB53D) }
            for i in 0..<3 { f.fill(f.box(1.4, 11.4 + Double(i) * 3.8, 21.2, 1.9, 0.8), 0xFFE08A, 0xF0B03A) }
            f.fill(f.box(3.6, 9.2, 16.8, 14.2, 3.2), 0xFF9A7A, 0xE8503F)
            f.mini(12, 15.2, 1, spread: 3.5, cheeks: 0xFFD2C4); f.drop(21.4, 7)
        },
        .degreeFlame: { f in
            f.fill(f.flame(10.4, 23.4, 1.02), 0xFF6A3D, 0xFFA63D); f.fill(f.oval(10, 17, 6.2, 5.4), 0xFFE696, 0xFFD05C)
            f.mini(10, 15.6, 0.95, spread: 3)
            f.c.stroke(f.oval(20, 4.4, 2.5, 2.5), with: .color(.white), lineWidth: 1.8)
        },
        // Lüfter
        .caseFan: { f in
            f.fill(f.box(0.8, 0.8, 22.4, 22.4, 4.6), 0x7ED4F7, 0x3B9AD6)
            f.fill(f.oval(12, 12, 10, 10), 0x173A5C)
            f.blades(12, 12, 9.6, 6, 0xE4F7FF, 0xA3DBF7, turn: 40 * f.level + f.turn)
            f.fill(f.oval(12, 12, 5.6, 5.6), 0xFFFFFF, 0xDCEBF6)
            for x in [3.0, 21] { for y in [3.0, 21] { f.fill(f.oval(x, y, 0.9, 0.9), 0x1F5F8E) } }
            f.mini(12, 11.4, 0.78, spread: 2.9); f.drop(21, 4)
        },
        .propeller: { f in
            f.blades(12, 12, 12.6, 4, 0xA5E8FF, 0x4DB4EE, turn: 40 * f.level + f.turn)
            f.fill(f.oval(12, 12, 6, 6), 0xFFFFFF, 0xD5E8F5); f.mini(12, 11.2, 0.85, spread: 2.9); f.drop(21, 4)
        },
        .deskFan: { f in
            f.fill(f.box(10.4, 17, 3.2, 5, 0.6), 0x8D98AE); f.fill(f.box(5.8, 21, 12.4, 2.8, 1.4), 0x6FC3F2, 0x3B9AD6)
            f.fill(f.oval(12, 9.6, 9.4, 9.4), 0x1E4467); f.blades(12, 9.6, 8.6, 5, 0xD6F2FF, 0x86CDF2, turn: 40 * f.level + f.turn)
            f.c.stroke(f.oval(12, 9.6, 9, 9), with: .color(rgb(0x7FD0F7)), lineWidth: 1.5)
            f.fill(f.oval(12, 9.6, 5, 5), 0xFFFFFF, 0xDCEBF6); f.mini(12, 9, 0.7, spread: 2.9); f.drop(21.4, 3.6)
        },
        // Netzwerk
        .wifi: { f in
            for (i, r) in [15.2, 10.8].enumerated() {
                let lit = f.mood != .asleep || i == 1
                var p = Path(); p.addArc(center: f.pt(12, 19.6), radius: r, startAngle: .degrees(-134), endAngle: .degrees(-46), clockwise: false)
                f.c.stroke(p, with: .color(rgb(i == 0 ? 0x5C8DFF : 0x86B0FF).opacity(lit ? 1 : 0.35)), style: StrokeStyle(lineWidth: 3.1, lineCap: .round))
            }
            f.fill(f.oval(12, 17.2, 6, 5.8), 0xC4DAFF, 0x7CA6FF); f.mini(12, 16.4, 0.85, spread: 2.9); f.drop(20.6, 14)
        },
        .globe: { f in
            f.fill(f.oval(12, 12, 11.2, 11.2), 0x9CC8FF, 0x4B7DF5)
            let grid = rgb(0xE8F1FF).opacity(0.75)
            f.c.stroke(f.oval(12, 12, 10.5, 10.5), with: .color(grid), lineWidth: 1.2); f.c.stroke(f.oval(12, 12, 5.6, 10.5), with: .color(grid), lineWidth: 1.1)
            f.line(grid, 1.1) { p in for y in [5.6, 18.4] { p.move(to: f.pt(4.4, y)); p.addLine(to: f.pt(19.6, y)) } }
            f.fill(f.box(3.6, 7.6, 16.8, 8.8, 4.4), 0x79A8FB); f.mini(12, 10.9, 0.98, spread: 3.8); f.drop(21.4, 4)
        },
        .arrows: { f in
            func arrow(_ x: Double) -> Path { f.shape { p in
                p.move(to: f.pt(x, 21.6)); p.addLine(to: f.pt(x - 4.2, 15.8)); p.addLine(to: f.pt(x - 2.3, 15.8)); p.addLine(to: f.pt(x - 2.3, 3)); p.addLine(to: f.pt(x + 2.3, 3)); p.addLine(to: f.pt(x + 2.3, 15.8)); p.addLine(to: f.pt(x + 4.2, 15.8)); p.closeSubpath() } }
            f.soft(arrow(6.2), 0x9CC8FF, 0x4B7DF5, 1.8)
            f.soft(f.turned(arrow(17.8), 180, around: f.pt(17.8, 12.2)), 0xA5F5C0, 0x3FCF7F, 1.8)
            f.mini(6.2, 8, 0.56, spread: 2.3, cheeks: nil); f.mini(17.8, 14, 0.56, spread: 2.3, cheeks: nil)
        },
        // Festplatte
        .ssdLabel: { f in
            f.fill(f.box(2.2, 0.8, 19.6, 22.4, 3.8), 0xF6F7FC, 0xB4BCD0)
            f.fill(f.box(2.2, 12.4, 19.6, 7.6, 0), 0x4D5B7C, 0x36415C)
            f.label("SSD", 12, 16.2, 7.4); f.mini(12, 6.2, 0.92, spread: 3.6); f.drop(20.8, 4)
        },
        .hardDisk: { f in
            f.fill(f.box(2, 0.6, 20, 22.8, 3.6), 0x8A96B2, 0x55617E)
            f.fill(f.oval(12, 9.8, 8.6, 8.6), 0xFFFFFF, 0xC5CEDF); f.c.stroke(f.oval(12, 9.8, 6.9, 6.9), with: .color(rgb(0xAEB9CE)), lineWidth: 0.7)
            f.line(rgb(0xFFC24B), 2) { p in p.move(to: f.pt(18.6, 20)); p.addLine(to: f.pt(14.8, 14.6)) }
            f.fill(f.oval(18.6, 20, 1.9, 1.9), 0xF2A02E); f.fill(f.oval(5.4, 20.2, 1.1, 1.1), f.mood == .stressed ? 0xFF5F57 : 0x4FE08A)
            f.mini(12, 8.4, 0.95, spread: 3.3); f.drop(21, 4)
        },
        .stack: { f in
            for i in (0..<3).reversed() {
                let y = 3.4 + Double(i) * 6.2, lit = f.level > [0.66, 0.33, 0.0][i]
                f.fill(f.box(2, y, 20, 7.6, 3), lit ? 0xBFA9FF : 0x59627C, lit ? 0x8365EE : 0x444C63)
                f.fill(f.oval(12, y + 0.8, 10, 2.6), lit ? 0xDCCFFF : 0x737D99)
            }
            f.mini(12, 12.8, 0.98, spread: 3.7, ink: f.level > 0.33 ? Self.ink : .white); f.drop(21.6, 3)
        },
        // Batterie
        .batteryBolt: { f in
            f.fill(f.box(20.6, 8.6, 3, 6.8, 1.4), 0x2F9E4C); f.fill(f.box(0.6, 3.8, 21, 16.4, 4.6), 0x8CF09C, 0x37BF58)
            f.soft(f.bolt(16.6, 12, 1.25), 0xFFF6B0, 0xFFD02E, 1); f.mini(7.8, 11.2, 0.9, spread: 2.9, cheeks: 0xFF8FA0); f.drop(20.8, 4)
        },
        .batteryUpright: { f in
            f.fill(f.box(8.8, 0.4, 6.4, 4, 1.4), 0xD5DCE8, 0xA6B1C4); f.fill(f.box(4.6, 2.8, 14.8, 20.8, 3.8), 0x5B6680, 0x38415A)
            var g = f.c; g.clip(to: f.box(4.6, 2.8, 14.8, 20.8, 3.8))
            let h = 20.8 * max(f.level, 0.12)
            let col: [UInt32] = f.mood == .stressed ? [0xFF9C94, 0xFF5F57] : f.mood == .busy ? [0xFFD98A, 0xFFB52E] : [0xA2F5AC, 0x45CC62]
            g.fill(Path(CGRect(x: 4, y: 23.6 - h, width: 16, height: h)), with: .linearGradient(Gradient(colors: col.map(rgb)), startPoint: f.pt(0, 23.6 - h), endPoint: f.pt(0, 23.6)))
            f.line(.white, 1.5) { p in p.move(to: f.pt(12, 4.8)); p.addLine(to: f.pt(12, 8.6)); p.move(to: f.pt(10.1, 6.7)); p.addLine(to: f.pt(13.9, 6.7)) }
            f.mini(12, 14.6, 1, spread: 3.3, ink: f.level > 0.45 ? Self.ink : .white); f.drop(20.6, 5)
        },
    ]
}
