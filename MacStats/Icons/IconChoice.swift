import SwiftUI
import AppKit

/// Welches Symbol ein Wert zeigt.
enum IconChoice: Codable, Hashable {
    case figure(Figure)
    case symbol(String)
    case emoji(String)
    case image(String)      // Dateiname im Symbolordner
}

enum IconSet: String, CaseIterable, Identifiable {
    case gadgets, animals, classic
    var id: String { rawValue }
    var name: String {
        switch self {
        case .gadgets: "Figürchen"
        case .animals: "Tierchen"
        case .classic: "Klassisch"
        }
    }

    func icon(for metric: Metric) -> IconChoice {
        switch self {
        case .gadgets: .figure(.standard(for: metric))
        case .animals: .figure(.animal(for: metric))
        case .classic: .symbol(Self.symbol(for: metric))
        }
    }

    static func symbol(for metric: Metric) -> String {
        switch metric {
        case .cpu: "cpu"
        case .gpu: "display"
        case .ram: "memorychip"
        case .pressure: "gauge.with.dots.needle.50percent"
        case .temperature: "thermometer.medium"
        case .fan: "fan"
        case .network: "network"
        case .disk: "internaldrive"
        case .battery: "battery.75percent"
        }
    }

    /// Alle wählbaren Apple-Symbole mit einem Namen, den man auch vorlesen kann.
    static let symbolNames: KeyValuePairs = [
        "cpu": "Prozessor", "memorychip": "Speicherchip", "display": "Bildschirm", "laptopcomputer": "MacBook",
        "gauge.with.dots.needle.50percent": "Anzeige", "thermometer.medium": "Thermometer",
        "fan": "Lüfter", "network": "Netzwerk", "wifi": "WLAN", "internaldrive": "Laufwerk", "battery.75percent": "Batterie", "bolt.fill": "Blitz",
        "flame.fill": "Flamme", "snowflake": "Schneeflocke", "leaf.fill": "Blatt", "drop.fill": "Tropfen", "wind": "Wind", "cloud.fill": "Wolke",
        "sparkles": "Funkeln", "star.fill": "Stern", "heart.fill": "Herz", "moon.fill": "Mond", "sun.max.fill": "Sonne", "pawprint.fill": "Pfote",
        "hare.fill": "Hase", "tortoise.fill": "Schildkröte", "bird.fill": "Vogel", "fish.fill": "Fisch", "ladybug.fill": "Marienkäfer", "gamecontroller.fill": "Controller",
    ]
    static let symbols = symbolNames.map(\.key)
}

/// Eigene Bilder, die in den Programmdaten abgelegt werden.
@MainActor
enum CustomIcons {
    private static var cache: [String: NSImage] = [:]

    static var folder: URL {
        URL.applicationSupportDirectory.appending(path: "MacStats/Symbole", directoryHint: .isDirectory)
    }

    static func image(_ name: String) -> NSImage? {
        if let hit = cache[name] { return hit }
        guard let image = NSImage(contentsOf: folder.appending(path: name)) else { return nil }
        cache[name] = image
        return image
    }

    /// Legt eine auf 256 Pixel verkleinerte Kopie an.
    static func add(from url: URL) throws -> String {
        guard let source = NSImage(contentsOf: url), source.size.width > 0, source.size.height > 0,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256, bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { throw CocoaError(.fileReadCorruptFile) }
        let scale = min(256 / source.size.width, 256 / source.size.height)
        let size = NSSize(width: source.size.width * scale, height: source.size.height * scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        source.draw(in: NSRect(x: (256 - size.width) / 2, y: (256 - size.height) / 2, width: size.width, height: size.height))
        NSGraphicsContext.restoreGraphicsState()
        guard let png = rep.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = UUID().uuidString + ".png"
        try png.write(to: folder.appending(path: name))
        return name
    }

    /// Legt das Bild in den Papierkorb, damit es sich zurückholen lässt.
    static func remove(_ name: String) {
        cache[name] = nil
        try? FileManager.default.trashItem(at: folder.appending(path: name), resultingItemURL: nil)
    }

    static var all: [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".png") }.sorted()
    }
}

extension EnvironmentValues {
    /// Wo der Mauszeiger gerade ist, damit die Figuren hinschauen können. Nil, wenn er woanders unterwegs ist.
    @Entry var gaze: CGPoint? = nil
}

/// Eine Figur, die dem Mauszeiger nachschaut.
private struct WatchingFigure: View {
    var figure: Figure
    var mood: Mood
    var level: Double
    var blink: Bool
    var spinning: Bool
    @Environment(\.gaze) private var gaze
    @State private var center = CGPoint.zero

    var body: some View {
        Group {
            if spinning {
                TimelineView(.animation(minimumInterval: 1 / 30)) { time in
                    let turns = time.date.timeIntervalSinceReferenceDate * (0.35 + level)
                    figure(turn: turns.truncatingRemainder(dividingBy: 1) * 360)
                }
            } else {
                figure(turn: 0)
            }
        }
        .animation(.smooth(duration: 0.2), value: look)
        .onGeometryChange(for: CGPoint.self) { proxy in
            let frame = proxy.frame(in: .global)
            return CGPoint(x: frame.midX.rounded(), y: frame.midY.rounded())
        } action: { center = $0 }
    }

    private func figure(turn: Double) -> FigureView {
        FigureView(figure: figure, mood: mood, level: level, blink: blink, look: look, turn: turn)
    }

    /// In groben Schritten, damit nicht jede kleine Mausbewegung alles neu zeichnet.
    private var look: CGVector {
        guard let gaze else { return .zero }
        let dx = gaze.x - center.x, dy = gaze.y - center.y
        let distance = max(hypot(dx, dy), 1), strength = min(distance / 40, 1)
        func step(_ v: CGFloat) -> CGFloat { (v / distance * strength * 4).rounded() / 4 }
        return CGVector(dx: step(dx), dy: step(dy))
    }
}

struct IconView: View {
    var choice: IconChoice
    var size: CGFloat
    var mood: Mood = .happy
    var level: Double = 0.6
    var blink = false
    var tint: Color = .white
    /// Dreht die Lüfterblätter. Nur dort benutzen, wo es kurz zu sehen ist.
    var spinning = false

    var body: some View {
        Group {
            switch choice {
            case .figure(let figure):
                WatchingFigure(figure: figure, mood: mood, level: figure.showsLevel ? level : 0, blink: blink,
                               spinning: spinning && figure.hasBlades)
            case .symbol(let name):
                Image(systemName: name)
                    .font(.system(size: size * 0.74, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(tint)
            case .emoji(let text):
                Text(text).font(.system(size: size * 0.82)).fixedSize()
            case .image(let name):
                if let image = CustomIcons.image(name) {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFit()
                } else {
                    Image(systemName: "questionmark").font(.system(size: size * 0.6, weight: .semibold)).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
