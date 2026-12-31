import SwiftUI

/// Die Form der Notch: oben nach außen auslaufend, unten weich gerundet.
struct NotchShape: Shape {
    var flare: CGFloat = 6
    var radius: CGFloat = 10

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(flare, radius) }
        set { flare = newValue.first; radius = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let t = min(flare, rect.width / 4)
        let left = rect.minX + t, right = rect.maxX - t
        // Etwas längerer Auslauf als ein Kreisbogen, wie bei Apples stetigen Ecken.
        let e = min(radius * 1.28, rect.height - t, (right - left) / 2)
        let k = e * 0.70
        let ft = t * 0.55
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addCurve(to: CGPoint(x: left, y: rect.minY + t), control1: CGPoint(x: rect.minX + ft, y: rect.minY),
                   control2: CGPoint(x: left, y: rect.minY + t - ft))
        p.addLine(to: CGPoint(x: left, y: rect.maxY - e))
        p.addCurve(to: CGPoint(x: left + e, y: rect.maxY), control1: CGPoint(x: left, y: rect.maxY - e + k),
                   control2: CGPoint(x: left + e - k, y: rect.maxY))
        p.addLine(to: CGPoint(x: right - e, y: rect.maxY))
        p.addCurve(to: CGPoint(x: right, y: rect.maxY - e), control1: CGPoint(x: right - e + k, y: rect.maxY),
                   control2: CGPoint(x: right, y: rect.maxY - e + k))
        p.addLine(to: CGPoint(x: right, y: rect.minY + t))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control1: CGPoint(x: right, y: rect.minY + t - ft),
                   control2: CGPoint(x: rect.maxX - ft, y: rect.minY))
        p.closeSubpath()
        return p
    }
}
