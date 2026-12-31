import SwiftUI

/// Die größten Verbraucher: links beim Prozessor, rechts beim Speicher.
struct TopAppsView: View {
    let stats: StatsStore
    let preferences: Preferences
    private static let gap: CGFloat = 5

    var body: some View {
        HStack(spacing: 8) {
            card("Am fleißigsten", .cpu, stats.apps?.cpu) { "\(SystemSampler.percent($0)) %" }
            card("Am hungrigsten", .ram, stats.apps?.memory, SystemSampler.size)
        }
    }

    private func card(_ title: String, _ metric: Metric, _ apps: [AppUsage]?, _ format: @escaping (Double) -> String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                IconView(choice: preferences.options(metric).icon, size: 18, mood: apps?.isEmpty == true ? .asleep : .happy, tint: metric.tint)
                Text(title).font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.7))
            }
            VStack(spacing: Self.gap) {
                if let apps, !apps.isEmpty {
                    let most = apps.map(\.value).max() ?? 1
                    ForEach(apps) { AppRow(app: $0, text: format($0.value), share: $0.value / most, tint: metric.tint) }
                } else if apps == nil {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 6, style: .continuous).fill(.white.opacity(0.05)).frame(height: AppRow.height)
                    }
                } else {
                    Text("Alle machen Pause").font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.55)).frame(maxHeight: .infinity)
                }
            }
            // Immer Platz für drei Zeilen, damit die Ansicht nicht springt.
            .frame(maxWidth: .infinity)
            .frame(height: 3 * AppRow.height + 2 * Self.gap, alignment: .top)
        }
        .padding(12)
        .background(.white.opacity(0.09), in: .rect(cornerRadius: 16, style: .continuous))
        .animation(.smooth(duration: 0.4), value: apps)
    }
}

private struct AppRow: View {
    static let height: CGFloat = 24
    let app: AppUsage
    let text: String
    let share: Double
    let tint: Color

    var body: some View {
        HStack(spacing: 7) {
            AppFace.icon(app.id).resizable().interpolation(.high).frame(width: 20, height: 20)
            VStack(spacing: 3) {
                HStack(spacing: 6) {
                    Text(AppFace.name(app.id)).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.9)).truncationMode(.middle)
                    Spacer(minLength: 4)
                    Text(text).font(.system(size: 11, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white).layoutPriority(1)
                }
                .lineLimit(1)
                Capsule().fill(.white.opacity(0.1)).frame(height: 3).overlay(alignment: .leading) {
                    GeometryReader { box in Capsule().fill(tint).frame(width: max(box.size.width * share, 3)) }
                }
            }
        }
        .frame(height: Self.height)
        .accessibilityElement(children: .combine)
    }
}

/// Name und Symbol einer App zum Anzeigen.
@MainActor
enum AppFace {
    private static var icons: [String: Image] = [:]
    private static var names: [String: String] = [:]

    static func icon(_ id: String) -> Image {
        if let hit = icons[id] { return hit }
        let image = id.hasPrefix("/") ? Image(nsImage: NSWorkspace.shared.icon(forFile: id))
            : tile(id == AppSampler.system ? "gearshape.fill" : "terminal.fill")
        icons[id] = image
        return image
    }

    static func name(_ id: String) -> String {
        guard id.hasPrefix("/") else { return id }
        if let hit = names[id] { return hit }
        let shown = FileManager.default.displayName(atPath: id)
        let name = shown.hasSuffix(".app") ? String(shown.dropLast(4)) : shown
        names[id] = name
        return name
    }

    /// Graue Kachel wie in den Systemeinstellungen, für alles ohne eigenes App-Symbol.
    private static func tile(_ symbol: String) -> Image {
        let renderer = ImageRenderer(content: Image(systemName: symbol).font(.system(size: 34, weight: .medium)).foregroundStyle(.white)
            .frame(width: 56, height: 56).background(Color.gray.gradient, in: .rect(cornerRadius: 14, style: .continuous)).padding(4))
        return renderer.nsImage.map(Image.init(nsImage:)) ?? Image(systemName: symbol)
    }
}
