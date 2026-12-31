// Icon-Entwürfe (erste Runde), nicht Teil der App. Zeichnen mit palette.sh.
import AppKit
import SwiftUI

enum Draft: String, CaseIterable {
    case axolotl = "Axolotl", octopus = "Oktopus", koala = "Koala", pig = "Schweinchen", lion = "Löwe", bee = "Biene"
    case avocado = "Avocado", strawberry = "Erdbeere", boba = "Bubble Tea", toast = "Toast", onigiri = "Onigiri", donut = "Donut"
    case cloud = "Wolke", moon = "Mond", star = "Stern", sun = "Sonne", cactus = "Kaktus", mushroom = "Pilz"
    case robot = "Roboter", rocket = "Rakete", bulb = "Glühbirne", pad = "Gamepad", floppy = "Diskette", heart = "Herz"
}

extension FigurePainter {
    func both(_ p: Path, _ a: UInt32, _ b: UInt32) { fill(p, a, b); fill(mirrored(p), a, b) }
    func star(_ x: Double, _ y: Double, _ outer: Double, _ inner: Double, _ n: Int) -> Path {
        shape { p in
            for i in 0..<(n * 2) {
                let r = i % 2 == 0 ? outer : inner, a = Double(i) * .pi / Double(n) - .pi / 2
                let q = pt(x + cos(a) * r, y + sin(a) * r)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath()
        }
    }
    func draw(_ d: Draft) {
        switch d {
        case .axolotl:
            for (y, a) in [(8.6, 32.0), (12.6, 4.0), (16.6, -24.0)] {
                let gill = turned(box(-0.2, y - 1.4, 7, 2.8, 1.4), a, around: pt(5, y))
                both(gill, 0xFF7FA8, 0xF2558A)
            }
            fill(oval(12, 13, 8.8, 7.8), 0xFFD5E2, 0xFFA9C4)
            face(12, 12.4, spread: 4.4, cheeks: 0xFF6C97, sweat: pt(19.6, 6))
        case .octopus:
            for x in [4.6, 9.5, 14.5, 19.4] { fill(box(x - 2.3, 13, 4.6, 9.6, 2.3), 0xC084F5, 0x9B5DE5) }
            fill(oval(12, 10.6, 9.4, 9.2), 0xE0B5FF, 0xB071F2)
            fill(oval(7.6, 5, 1.7, 1), 0xFFFFFF, opacity: 0.55)
            face(12, 11, spread: 3.8, sweat: pt(20, 5))
        case .koala:
            for x in [4.0, 20.0] { fill(oval(x, 8.2, 4, 4.2), 0x9BA6B8); fill(oval(x, 8.6, 2.3, 2.5), 0xFFC9D6) }
            fill(oval(12, 13, 9.2, 8.8), 0xC9D2DF, 0x98A4B8)
            face(12, 11.8, spread: 4.6, mouth: false, sweat: pt(20, 5))
            fill(oval(12, 13.8, 1.9, 2.7), 0x4A4654, 0x2F2B38)
            line(Self.ink, 0.95) {
                $0.move(to: pt(10.6, 18)); $0.addQuadCurve(to: pt(13.4, 18), control: pt(12, mood == .stressed ? 16.8 : 19.4))
            }
        case .pig:
            both(ear(pt(3.4, 9.6), pt(3, 0.8), pt(10.6, 5.2), round: 1.8), 0xFF9DB5, 0xF77F9E)
            fill(oval(12, 13, 10, 9), 0xFFCAD8, 0xFF9FB8)
            face(12, 11.4, spread: 4.8, cheeks: 0xFF5C86, mouth: false, sweat: pt(20.8, 7))
            fill(oval(12, 15, 3.5, 2.5), 0xF9809F)
            for x in [10.8, 13.2] { fill(oval(x, 15, 0.6, 0.95), 0xA83E5E) }
            line(Self.ink, 0.95) {
                $0.move(to: pt(10.7, 19)); $0.addQuadCurve(to: pt(13.3, 19), control: pt(12, mood == .stressed ? 18 : 20.2))
            }
        case .lion:
            for i in 0..<12 {
                let a = Double(i) * .pi / 6
                fill(oval(12 + cos(a) * 8.6, 12.4 + sin(a) * 8.6, 2.9, 2.9), i % 2 == 0 ? 0xD9762B : 0xE88A38)
            }
            fill(oval(12, 12.6, 8, 7.8), 0xFFDD8C, 0xFFBE4D)
            fill(oval(12, 15.6, 3.2, 2.4), 0xFFF3D9)
            face(12, 12.2, spread: 3.7, sweat: pt(20, 5))
        case .bee:
            both(turned(oval(6.6, 5.6, 3, 4.6), -34, around: pt(6.6, 5.6)), 0xE4F6FF, 0xB5E2FA)
            let body = oval(12, 14, 10, 8)
            fill(body, 0xFFE27A, 0xFFC42E)
            var stripes = c
            stripes.clip(to: body)
            for x in [3.3, 18.4] { stripes.fill(box(x, 4, 2.3, 20, 0), with: .color(rgb(0x4A3428))) }
            for s in [-1.0, 1.0] {
                line(rgb(0x4A3428), 1) { $0.move(to: pt(12 + s * 1.6, 6.6)); $0.addQuadCurve(to: pt(12 + s * 4, 2.6), control: pt(12 + s * 1.8, 3.4)) }
                fill(oval(12 + s * 4, 2.5, 1, 1), 0x4A3428)
            }
            face(12, 13, spread: 3.4, sweat: pt(20.6, 6))
        case .avocado:
            let outer = shape { p in
                p.move(to: pt(12, 0.8))
                p.addCurve(to: pt(20.6, 15), control1: pt(16.8, 0.8), control2: pt(20.6, 9.6))
                p.addCurve(to: pt(12, 23.4), control1: pt(20.6, 20), control2: pt(16.8, 23.4))
                p.addCurve(to: pt(3.4, 15), control1: pt(7.2, 23.4), control2: pt(3.4, 20))
                p.addCurve(to: pt(12, 0.8), control1: pt(3.4, 9.6), control2: pt(7.2, 0.8))
            }
            fill(outer, 0x5DA048, 0x3D7A35)
            let inner = outer.applying(CGAffineTransform(translationX: 12, y: 12.4).scaledBy(x: 0.83, y: 0.86).translatedBy(x: -12, y: -12.2))
            fill(inner, 0xF3F9B8, 0xC9E77A)
            fill(oval(12, 17.6, 4.1, 4), 0xB9784A, 0x8E5230)
            fill(oval(10.6, 16, 1.1, 0.7), 0xFFFFFF, opacity: 0.45)
            face(12, 9.2, spread: 2.9, sweat: pt(19, 5))
        case .strawberry:
            let berry = shape { p in
                p.move(to: pt(12, 5))
                p.addCurve(to: pt(21.4, 10.4), control1: pt(17, 3.4), control2: pt(21.4, 5.6))
                p.addCurve(to: pt(12, 23.2), control1: pt(21.4, 16.4), control2: pt(15.6, 23.2))
                p.addCurve(to: pt(2.6, 10.4), control1: pt(8.4, 23.2), control2: pt(2.6, 16.4))
                p.addCurve(to: pt(12, 5), control1: pt(2.6, 5.6), control2: pt(7, 3.4))
            }
            fill(berry, 0xFF7A85, 0xF23D57)
            for a in [-64.0, -32, 0, 32, 64] { fill(turned(oval(12, 3.4, 1.7, 3.3), a, around: pt(12, 6)), 0x5FC46A) }
            for (x, y) in [(5.4, 9.6), (18.6, 9.6), (8.4, 18.4), (15.6, 18.4), (12, 20.6)] { fill(oval(x, y, 0.5, 0.8), 0xFFE08A) }
            face(12, 12.2, spread: 3.6, cheeks: 0xFFB0B8, sweat: pt(21, 5))
        case .boba:
            line(rgb(0xFF8FB1), 2) { $0.move(to: pt(13, 7)); $0.addLine(to: pt(15.4, 1)) }
            let cup = shape { p in
                p.move(to: pt(3.8, 7)); p.addLine(to: pt(20.2, 7)); p.addLine(to: pt(18.4, 20.4))
                p.addQuadCurve(to: pt(15.8, 22.8), control: pt(18, 22.8)); p.addLine(to: pt(8.2, 22.8))
                p.addQuadCurve(to: pt(5.6, 20.4), control: pt(6, 22.8)); p.closeSubpath()
            }
            fill(cup, 0xFBE6CF, 0xE0A877)
            for (x, y) in [(8.0, 20.7), (10.8, 21), (13.6, 20.9), (16.2, 20.5), (9.4, 18.6), (14.8, 18.6)] { fill(oval(x, y, 1.25, 1.25), 0x4A2F2A) }
            fill(box(2.6, 5, 18.8, 3.2, 1.6), 0xFFFFFF, 0xE8E3F0)
            face(12, 12.2, spread: 3.4, sweat: pt(20.4, 11))
        case .toast:
            let bread = shape { p in
                p.addPath(box(3.4, 6, 17.2, 16.6, 3.4)); p.addPath(oval(7, 7, 5, 4.8)); p.addPath(oval(17, 7, 5, 4.8)); p.addPath(box(6, 2.3, 12, 8, 1))
            }
            fill(bread, 0xD98E48, 0xB96E30)
            let crumb = bread.applying(CGAffineTransform(translationX: 12, y: 12.4).scaledBy(x: 0.84, y: 0.84).translatedBy(x: -12, y: -12.4))
            fill(crumb, 0xFFEFC9, 0xFFD995)
            let butter = turned(box(13.2, 4.6, 4.4, 3.4, 0.9), 14, around: pt(15.4, 6.3))
            fill(butter, 0xFFF08A, 0xFFD83D)
            face(12, 12.8, spread: 3.8, sweat: pt(20.8, 11))
        case .onigiri:
            let rice = shape { p in p.move(to: pt(12, 4.8)); p.addLine(to: pt(19, 18.2)); p.addLine(to: pt(5, 18.2)); p.closeSubpath() }
            soft(rice, 0xFFFFFF, 0xE6E6F0, 7.4)
            fill(box(7.6, 16.6, 8.8, 5.4, 1), 0x3C5A4A, 0x24392F)
            face(12, 11.4, spread: 3.4, sweat: pt(19.4, 5.4))
        case .donut:
            fill(oval(12, 12.6, 10.8, 10.4), 0xF0BE82, 0xD69450)
            fill(oval(12, 11.8, 9.9, 9.2), 0xFFB3D1, 0xFF86B6)
            for (x, y, a, col) in [(6.0, 6.8, 30.0, 0x8FE3FF), (11.0, 4.2, -20, 0xFFF08A), (16.8, 6, 50, 0xB6F2A0), (19.6, 11.2, 0, 0xFFF08A),
                                   (17.4, 17.4, -40, 0x8FE3FF), (6.4, 17.4, 40, 0xB6F2A0), (12, 19.4, 80, 0xFFFFFF)] as [(Double, Double, Double, UInt32)] {
                fill(turned(box(x - 1.1, y - 0.45, 2.2, 0.9, 0.45), a, around: pt(x, y)), col)
            }
            face(12, 11, spread: 3.9, cheeks: 0xFF5590, mouth: false, sweat: pt(20.6, 5))
            fill(oval(12, 14.2, 2.1, 1.9), 0x8E4A2E, 0x5E2E1E)
        case .cloud:
            let puff = shape { p in
                p.addPath(oval(7, 14.4, 6.2, 5.6)); p.addPath(oval(17.2, 14.6, 6, 5.4)); p.addPath(oval(10.4, 9.2, 5.6, 5.4)); p.addPath(oval(15.4, 10.4, 4.9, 4.7))
                p.addPath(box(6, 12, 12, 8, 3))
            }
            fill(puff, 0xFFFFFF, 0xBCDDFB)
            face(12, 13.2, spread: 3.7, sweat: pt(21, 7))
        case .moon:
            let full = oval(11.4, 12, 10.4, 10.4)
            let crescent = full.subtracting(oval(20, 7.2, 7.2, 7.2))
            fill(crescent, 0xFFF1AE, 0xFFC95C)
            fill(star(19, 6.4, 2.5, 1.1, 5), 0xFFFFFF)
            for (x, y, r) in [(6.0, 7.0, 1.1), (15.6, 19, 1.2)] { fill(oval(x, y, r, r), 0xF2B445, opacity: 0.6) }
            face(9.4, 12.8, spread: 3.1, sweat: pt(3.6, 5))
        case .star:
            soft(star(12, 13, 9, 5.6, 5), 0xFFEE8A, 0xFFBE2E, 4)
            face(12, 12.6, spread: 3.2, sweat: pt(20.6, 5.4))
        case .sun:
            for i in 0..<8 { fill(turned(box(10.5, 0.2, 3, 7, 1.5), Double(i) * 45, around: pt(12, 12)), 0xFFB23E) }
            fill(oval(12, 12, 7.8, 7.8), 0xFFEB85, 0xFFC93C)
            face(12, 11.4, spread: 3.3, sweat: pt(20.4, 4.6))
        case .cactus:
            fill(box(1.6, 7.4, 3.6, 7.6, 1.8), 0x6FD08A, 0x45AE68); fill(box(1.6, 11.4, 7, 3.6, 1.8), 0x45AE68)
            fill(box(18.8, 5.4, 3.6, 7.6, 1.8), 0x6FD08A, 0x45AE68); fill(box(15.4, 9.4, 7, 3.6, 1.8), 0x45AE68)
            fill(box(5.4, 2, 13.2, 18, 6.6), 0x92E8A6, 0x4FBF75)
            for a in [0.0, 72, 144, 216, 288] { fill(turned(oval(12, 0.9, 1, 1.3), a, around: pt(12, 2.4)), 0xFF8FB8) }
            fill(oval(12, 2.4, 0.9, 0.9), 0xFFE27A)
            fill(box(5, 18, 14, 5.4, 1.8), 0xE8925E, 0xC96F3E)
            face(12, 9.8, spread: 3.1, sweat: pt(18.6, 3.6))
        case .mushroom:
            fill(box(6.2, 9, 11.6, 14, 5), 0xFFF6E8, 0xF0DCC2)
            let cap = shape { p in
                p.move(to: pt(1.2, 11.2))
                p.addCurve(to: pt(22.8, 11.2), control1: pt(1.2, -2.8), control2: pt(22.8, -2.8))
                p.addQuadCurve(to: pt(20.6, 13.2), control: pt(22.8, 13.2)); p.addLine(to: pt(3.4, 13.2)); p.addQuadCurve(to: pt(1.2, 11.2), control: pt(1.2, 13.2))
            }
            fill(cap, 0xFF7C74, 0xE8443F)
            for (x, y, r) in [(6.0, 8.4, 1.9), (12.4, 4.8, 2.2), (18.4, 9, 1.7)] { fill(oval(x, y, r, r * 0.9), 0xFFFFFF) }
            face(12, 16.2, spread: 2.9, sweat: pt(20.4, 17))
        case .robot:
            line(rgb(0x8A97AD), 1.3) { $0.move(to: pt(12, 5)); $0.addLine(to: pt(12, 2.4)) }
            fill(oval(12, 2, 1.6, 1.6), mood == .stressed ? 0xFF5F57 : 0xFFC24B)
            for x in [0.6, 20.4] { fill(box(x, 10, 3, 6, 1.4), 0x7F8CA5) }
            fill(box(2.4, 4.6, 19.2, 16.8, 5), 0xE3EAF5, 0xA9B7CE)
            fill(box(4.6, 7, 14.8, 11.4, 3.6), 0x2B3550, 0x1B2338)
            face(12, 11.6, spread: 3.4, ink: rgb(0x7FF0E0), cheeks: 0xFF7F96, sweat: pt(20.6, 4.4))
        case .rocket:
            let fin = shape { p in p.move(to: pt(6.6, 12)); p.addQuadCurve(to: pt(2.2, 20), control: pt(2, 14.6)); p.addLine(to: pt(7.4, 18.6)); p.closeSubpath() }
            both(fin, 0xFF7C74, 0xE8443F)
            fill(oval(12, 20.4, 2.9, 3.4), 0xFFC24B); fill(oval(12, 19.8, 1.5, 2.3), 0xFFF3B0)
            let hull = shape { p in
                p.move(to: pt(12, 0.4))
                p.addCurve(to: pt(17.6, 19), control1: pt(19.4, 5), control2: pt(20, 13)); p.addLine(to: pt(6.4, 19))
                p.addCurve(to: pt(12, 0.4), control1: pt(4, 13), control2: pt(4.6, 5))
            }
            fill(hull, 0xFFFFFF, 0xCFD6E8)
            var tip = c
            tip.clip(to: hull)
            tip.fill(Path(CGRect(x: 0, y: 0, width: 24, height: 5.4)), with: .color(rgb(0xF25A54)))
            face(12, 11, spread: 3, sweat: pt(20.4, 5.4))
        case .bulb:
            fill(box(8.2, 17, 7.6, 5.8, 2), 0xB4BCCB, 0x7F8A9E)
            for y in [18.9, 20.8] { line(rgb(0x5F697C), 0.7) { $0.move(to: pt(8.6, y)); $0.addLine(to: pt(15.4, y)) } }
            let glass = shape { p in
                p.move(to: pt(12, 0.8))
                p.addCurve(to: pt(21, 9.4), control1: pt(17.2, 0.8), control2: pt(21, 4.6))
                p.addCurve(to: pt(16, 18), control1: pt(21, 13.4), control2: pt(17, 14.6)); p.addLine(to: pt(8, 18))
                p.addCurve(to: pt(3, 9.4), control1: pt(7, 14.6), control2: pt(3, 13.4))
                p.addCurve(to: pt(12, 0.8), control1: pt(3, 4.6), control2: pt(6.8, 0.8))
            }
            fill(glass, 0xFFF6B8, 0xFFD34D)
            fill(turned(oval(7.2, 5, 1.8, 1), -40, around: pt(7.2, 5)), 0xFFFFFF, opacity: 0.8)
            face(12, 9.8, spread: 3.5, sweat: pt(20.8, 3.8))
        case .pad:
            let body = shape { p in
                p.move(to: pt(7, 5)); p.addLine(to: pt(17, 5))
                p.addCurve(to: pt(23, 17), control1: pt(21.4, 5), control2: pt(22.6, 11))
                p.addCurve(to: pt(17, 18), control1: pt(23.2, 21.4), control2: pt(19.4, 21.6))
                p.addQuadCurve(to: pt(7, 18), control: pt(12, 15.6))
                p.addCurve(to: pt(1, 17), control1: pt(4.6, 21.6), control2: pt(0.8, 21.4))
                p.addCurve(to: pt(7, 5), control1: pt(1.4, 11), control2: pt(2.6, 5))
            }
            fill(body, 0xA7B4FF, 0x6B78F0)
            fill(box(2.9, 13.6, 3.8, 1.3, 0.5), 0xFFFFFF); fill(box(4.15, 12.35, 1.3, 3.8, 0.5), 0xFFFFFF)
            for (x, y, col) in [(19.2, 12.6, 0xFF8FB1), (17.6, 14.6, 0x8FF5DC), (20.6, 15, 0xFFE27A)] as [(Double, Double, UInt32)] { fill(oval(x, y, 0.95, 0.95), col) }
            face(12, 9.6, spread: 3, sweat: pt(21.4, 4.6))
        case .floppy:
            let disk = shape { p in
                p.move(to: pt(5, 1.8)); p.addLine(to: pt(17.4, 1.8)); p.addLine(to: pt(22.2, 6.6)); p.addLine(to: pt(22.2, 19)); p.addQuadCurve(to: pt(19, 22.2), control: pt(22.2, 22.2))
                p.addLine(to: pt(5, 22.2)); p.addQuadCurve(to: pt(1.8, 19), control: pt(1.8, 22.2)); p.addLine(to: pt(1.8, 5)); p.addQuadCurve(to: pt(5, 1.8), control: pt(1.8, 1.8))
            }
            fill(disk, 0x6FB6FF, 0x3F7FE8)
            fill(box(6.6, 1.8, 9.6, 5.6, 1), 0xE6EDF8, 0xBECBE0); fill(box(12.4, 2.8, 2.2, 3.6, 0.6), 0x3F6FC4)
            fill(box(4.4, 9.4, 15.2, 12.8, 2), 0xFFFFFF, 0xECEFF8)
            face(12, 14, spread: 3.6, sweat: pt(20.6, 9))
        case .heart:
            let h = shape { p in
                p.move(to: pt(12, 21))
                p.addCurve(to: pt(2.6, 9.2), control1: pt(6.4, 17), control2: pt(2.6, 13.4)); p.addCurve(to: pt(12, 6.4), control1: pt(2.6, 3), control2: pt(9.6, 1.8))
                p.addCurve(to: pt(21.4, 9.2), control1: pt(14.4, 1.8), control2: pt(21.4, 3)); p.addCurve(to: pt(12, 21), control1: pt(21.4, 13.4), control2: pt(17.6, 17))
            }
            soft(h, 0xFF92AE, 0xFF4F78, 2)
            fill(turned(oval(6.4, 6.6, 1.8, 1), -36, around: pt(6.4, 6.6)), 0xFFFFFF, opacity: 0.6)
            face(12, 11.2, spread: 3.7, cheeks: 0xFFC2CF, sweat: pt(21.4, 4.4))
        }
    }
}

struct DraftView: View {
    let draft: Draft
    var mood: Mood = .happy
    let size: CGFloat
    var body: some View {
        Canvas { c, s in
            var c = c
            c.scaleBy(x: s.width / 24, y: s.height / 24)
            FigurePainter(c: c, mood: mood, level: 0.5, blink: false).draw(draft)
        }.frame(width: size, height: size)
    }
}

struct Sheet: View {
    let groups = ["Tierchen", "Leckereien", "Himmel & Garten", "Technik & Co."]
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Neue Icons für MacStats").font(.system(size: 28, weight: .bold))
                Text("Groß: normal. Darunter: schläft, beschäftigt, gestresst und rechts die echte Größe in der Notch.").font(.system(size: 14)).foregroundStyle(.white.opacity(0.6))
            }
            ForEach(0..<4) { g in
                VStack(alignment: .leading, spacing: 10) {
                    Text(groups[g]).font(.system(size: 16, weight: .semibold)).foregroundStyle(.white.opacity(0.75))
                    HStack(spacing: 12) { ForEach(0..<6) { i in card(g * 6 + i) } }
                }
            }
        }
        .foregroundStyle(.white).padding(32).background(.black)
    }
    func card(_ n: Int) -> some View {
        let d = Draft.allCases[n]
        return VStack(spacing: 10) {
            HStack {
                Text("\(n + 1)").font(.system(size: 15, weight: .bold, design: .rounded)).frame(width: 28, height: 28).background(.white.opacity(0.16), in: .circle)
                Text(d.rawValue).font(.system(size: 14, weight: .medium))
                Spacer(minLength: 0)
            }
            DraftView(draft: d, size: 88)
            HStack(spacing: 7) {
                ForEach([Mood.asleep, .busy, .stressed], id: \.self) { DraftView(draft: d, mood: $0, size: 30) }
                Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 22)
                DraftView(draft: d, size: 18)
            }
        }
        .padding(12).frame(width: 166).background(.white.opacity(0.08), in: .rect(cornerRadius: 20, style: .continuous))
    }
}

@main struct Palette {
    @MainActor static func main() {
        let r = ImageRenderer(content: Sheet())
        r.scale = 2
        let data = NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!
        try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    }
}
