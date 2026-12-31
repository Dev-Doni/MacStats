#if DEBUG
import SwiftUI

/// Titelbild für die Projektseite: Notchi, die Notch mit Gesicht, und seine Freunde.
private struct Banner: View {
    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.42, green: 0.62, blue: 1), Color(red: 0.62, green: 0.45, blue: 0.98), Color(red: 1, green: 0.58, blue: 0.72)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(.white.opacity(0.14)).frame(width: 620).offset(y: -90).blur(radius: 50)
            // Notchi
            ZStack {
                NotchShape(flare: 22, radius: 64).fill(Color(red: 0.03, green: 0.03, blue: 0.05)).frame(width: 780, height: 236)
                    .shadow(color: .black.opacity(0.35), radius: 24, y: 14)
                HStack(spacing: 92) { eye; eye }.offset(y: -14)
                HStack(spacing: 214) { cheek; cheek }.offset(y: 30)
                Path { p in
                    p.move(to: CGPoint(x: 0, y: 0)); p.addQuadCurve(to: CGPoint(x: 52, y: 0), control: CGPoint(x: 26, y: 36))
                }.stroke(.white, style: StrokeStyle(lineWidth: 9, lineCap: .round)).frame(width: 52, height: 20).offset(y: 38)
                HStack(spacing: 384) {
                    VStack(spacing: 14) { stat(.cpuLabel, "34"); stat(.gpuLabel, "71") }
                    VStack(spacing: 14) { stat(.ramLabel, "58"); stat(.gauge, "19") }
                }.offset(y: -4)
            }
            VStack(spacing: 6) {
                Text("MacStats").font(.system(size: 92, weight: .heavy, design: .rounded))
                Text("Deine Notch kann mehr.").font(.system(size: 30, weight: .semibold, design: .rounded)).opacity(0.9)
            }
            .foregroundStyle(.white).shadow(color: .black.opacity(0.18), radius: 10, y: 4).padding(.top, 268)
            HStack(alignment: .bottom, spacing: 24) {
                ForEach([Figure.brain, .graphicsCard, .ramStick, .boiler, .hotChip, .propeller, .globe, .ssdLabel, .batteryBolt], id: \.self) {
                    FigureView(figure: $0, level: 0.6).frame(width: 92, height: 92).shadow(color: .black.opacity(0.22), radius: 8, y: 6)
                }
            }
            .padding(.top, 484)
        }
        .frame(width: 1280, height: 620)
        .clipShape(.rect(cornerRadius: 40, style: .continuous))
    }
    private var eye: some View {
        Ellipse().fill(.white).frame(width: 50, height: 62).overlay(alignment: .topTrailing) {
            Circle().fill(Color(red: 0.62, green: 0.72, blue: 1)).frame(width: 14).padding(10)
        }
    }
    private var cheek: some View { Ellipse().fill(Color(red: 1, green: 0.56, blue: 0.66)).frame(width: 48, height: 30) }
    private func stat(_ figure: Figure, _ value: String) -> some View {
        HStack(spacing: 9) {
            FigureView(figure: figure, level: 0.2).frame(width: 46, height: 46)
            Text(value + " %").font(.system(size: 24, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
        }
    }
}

/// Zeichnet Vorschaubilder: MacStats --bilder <Ordner>
@MainActor
enum Snapshots {
    static func render(to folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let moods: [Mood] = [.asleep, .happy, .busy, .stressed]
        save(folder, "figuren", VStack(alignment: .leading, spacing: 10) {
            ForEach(moods, id: \.self) { mood in
                HStack(spacing: 10) {
                    ForEach(Figure.allCases) { FigureView(figure: $0, mood: mood, level: [0.1, 0.4, 0.7, 0.95][mood.rawValue]).frame(width: 72, height: 72) }
                }
            }
            HStack(spacing: 10) { ForEach(Figure.allCases) { FigureView(figure: $0).frame(width: 18, height: 18) } }
        }.padding(20).background(.black))

        save(folder, "banner", Banner())
        save(folder, "icons", VStack(alignment: .leading, spacing: 12) {
            ForEach(0..<3) { row in
                HStack(spacing: 12) {
                    ForEach(Metric.allCases) { m in
                        FigureView(figure: Figure.matching(m)[row], level: m == .battery ? 0.8 : 0.45).frame(width: 64, height: 64)
                    }
                }
            }
            HStack(spacing: 12) { ForEach(Figure.animals) { FigureView(figure: $0).frame(width: 64, height: 64) } }
        }.padding(28).background(.black, in: .rect(cornerRadius: 28, style: .continuous)))

        for symbol in IconSet.symbols + Metric.allCases.map(IconSet.symbol) where NSImage(systemSymbolName: symbol, accessibilityDescription: nil) == nil {
            print("Symbol fehlt: \(symbol)")
        }
        let stats = StatsStore()
        stats.loadDemo([
            .cpu: Reading(fraction: 0.34, text: "34", unit: "%", detail: "Leistung 41 %  ·  Effizienz 22 %"),
            .gpu: Reading(fraction: 0.71, text: "71", unit: "%", detail: "2,4 GB Grafikspeicher", mood: .busy),
            .ram: Reading(fraction: 0.58, text: "58", unit: "%", gigabytes: "18,5", detail: "18,5 von 32 GB"),
            .pressure: Reading(fraction: 0.19, text: "19", unit: "%", detail: "Normal  ·  0,0 GB Swap"),
            .temperature: Reading(fraction: 0.4, text: "52", unit: "°", detail: "Schön kühl"),
            .fan: Reading(fraction: 0.3, text: "2.317", detail: "U/min, 38 % vom Maximum"),
            .network: Reading(fraction: 0.5, text: "12 MB", second: "340 KB", detail: "↓ 12 MB/s  ·  ↑ 340 KB/s"),
            .disk: Reading(fraction: 0.76, text: "76", unit: "%", gigabytes: "752", detail: "241 GB frei"),
            .battery: Reading(fraction: 0.67, text: "67", unit: "%", detail: "Noch 6:20 Std."),
        ])
        let sky = LinearGradient(colors: [.blue, .purple, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        func notch(_ name: String, height: CGFloat, expanded: Bool = false, _ change: (inout Settings) -> Void = { _ in }) {
            let preferences = Preferences(persist: false)
            change(&preferences.settings)
            let model = NotchModel()
            model.expanded = expanded
            capture(folder, name, size: CGSize(width: 760, height: height),
                    NotchView(model: model, stats: stats, preferences: preferences).background(sky))
        }
        notch("notch-standard", height: 60)
        notch("notch-tierchen", height: 60) { s in
            for m in Metric.allCases { s.options[m.rawValue] = MetricOptions(icon: IconSet.animals.icon(for: m)) }
        }
        notch("notch-stile", height: 60) { s in
            s.left = [.cpu, .gpu, .network]; s.right = [.ram, .pressure, .battery, .temperature]; s.symmetric = false
            s.options["cpu"] = MetricOptions(icon: .symbol("cpu"), style: .graph)
            s.options["gpu"] = MetricOptions(icon: .figure(.fox), style: .ring)
            s.options["ram"] = MetricOptions(icon: .emoji("🐹"), gigabytes: true)
            s.options["pressure"] = MetricOptions(icon: .figure(.squish), style: .bar)
        }
        notch("notch-offen", height: 332, expanded: true)
        notch("notch-offen-6", height: 340, expanded: true) { $0.left.append(.network); $0.right.append(.battery) }
        for page in SettingsView.Page.allCases {
            capture(folder, "einstellungen-\(page.rawValue)", size: CGSize(width: 760, height: 780), titled: true,
                    SettingsView(preferences: Preferences(persist: false), stats: stats, page: page))
        }
        capture(folder, "symbolwahl", size: CGSize(width: 422, height: 440),
                IconPicker(selection: .constant(.figure(.cpuLabel)), metric: .cpu).background(.background))

        let sampler = SystemSampler()
        _ = sampler.sample(Set(Metric.allCases))
        Thread.sleep(forTimeInterval: 1)
        let start = Date()
        let live = sampler.sample(Set(Metric.allCases))
        print("Messung: \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        for m in Metric.allCases { if let r = live[m] { print(m.name, r.text + r.unit, r.gigabytes ?? "", r.second ?? "", "|", r.detail, "|", r.mood) } }
    }

    /// Rendert über ein echtes Fenster, damit auch AppKit-Bedienelemente stimmen.
    static func capture(_ folder: URL, _ name: String, size: CGSize, titled: Bool = false, _ view: some View) {
        let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -5000, y: -5000), size: size),
                              styleMask: titled ? [.titled, .fullSizeContentView] : .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: view)
        host.sizingOptions = []
        window.contentView = host
        window.setContentSize(size)
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
        let target: NSView = titled ? host.superview ?? host : host
        if let rep = target.bitmapImageRepForCachingDisplay(in: target.bounds) {
            target.cacheDisplay(in: target.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: folder.appending(path: name + ".png"))
        }
        window.orderOut(nil)
    }

    static func save(_ folder: URL, _ name: String, _ view: some View) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.cgImage,
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return }
        try? data.write(to: folder.appending(path: name + ".png"))
    }
}
#endif
