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

    static let symbols = [
        "cpu", "memorychip", "display", "laptopcomputer", "gauge.with.dots.needle.50percent", "thermometer.medium",
        "fan", "network", "wifi", "internaldrive", "battery.75percent", "bolt.fill",
        "flame.fill", "snowflake", "leaf.fill", "drop.fill", "wind", "cloud.fill",
        "sparkles", "star.fill", "heart.fill", "moon.fill", "sun.max.fill", "pawprint.fill",
        "hare.fill", "tortoise.fill", "bird.fill", "fish.fill", "ladybug.fill", "gamecontroller.fill",
    ]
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

    static var all: [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".png") }.sorted()
    }
}

struct IconView: View {
    var choice: IconChoice
    var size: CGFloat
    var mood: Mood = .happy
    var level: Double = 0.6
    var blink = false
    var tint: Color = .white

    var body: some View {
        Group {
            switch choice {
            case .figure(let figure):
                FigureView(figure: figure, mood: mood, level: level, blink: blink)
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
