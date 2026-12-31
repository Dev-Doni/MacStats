#if DEBUG
import AppKit

/// Prüft die Teile, die man nicht sieht: MacStats --selbsttest
@MainActor
enum SelfTest {
    private static var failures = 0

    private static func check(_ name: String, _ ok: Bool, _ note: @autoclosure () -> String = "") {
        if !ok { failures += 1 }
        print(ok ? "✓" : "✗", name, ok ? "" : note())
    }

    static func run() -> Int32 {
        settings()
        measuring()
        moments()
        apps()
        for good in ["🐶", "❤️", "1️⃣", "🇩🇪", "👨‍👩‍👧"] { check("Emoji \(good)", good.last!.isEmoji) }
        for bad in ["a", "1", "#", "ß"] { check("Kein Emoji: \(bad)", !bad.last!.isEmoji) }
        for symbol in IconSet.symbols + ["bolt.fill", "gearshape.fill", "terminal.fill"] {
            check("Symbol \(symbol)", NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil)
        }
        print(failures == 0 ? "Alles in Ordnung" : "\(failures) Fehler")
        return failures == 0 ? 0 : 1
    }

    private static func settings() {
        func read(_ json: String) -> Settings? { try? JSONDecoder().decode(Settings.self, from: Data(json.utf8)) }
        // So speichert Version 1.0.
        let old = #"{"left":["cpu","gpu","battery"],"right":["ram","pressure","temperature"],"options":{"cpu":{"icon":{"figure":{"_0":"brain"}},"style":"ring","gigabytes":false}},"showIcons":true,"symmetric":false,"warningColors":true,"cornerRadius":12.5,"iconSize":20,"interval":5,"openOnHover":true,"yieldToMenuBar":true}"#
        let s = read(old)
        check("Einstellungen aus 1.0 bleiben", s?.left == [.cpu, .gpu, .battery] && s?.right == [.ram, .pressure, .temperature] && s?.symmetric == false
              && s?.cornerRadius == 12.5 && s?.interval == 5 && s?.openOnHover == true && s?.yieldToMenuBar == true, "\(String(describing: s))")
        check("Symbol und Darstellung bleiben", s?.options["cpu"] == MetricOptions(icon: .figure(.brain), style: .ring))
        check("Neue Einstellungen haben ihren Standard", s?.powerMoments == true && s?.showTopApps == true && s?.hideInFullScreen == false)
        let odd = read(#"{"left":["cpu","quantencomputer"],"options":{"cpu":{"icon":{"figure":{"_0":"einhorn"}}},"gpu":{"icon":{"emoji":{"_0":"🐶"}},"style":"hologramm"}},"cornerRadius":"rund"}"#)
        check("Unbekanntes reißt nichts mit", odd?.left == [.cpu] && odd?.options["cpu"] == nil && odd?.options["gpu"] == MetricOptions(icon: .emoji("🐶"))
              && odd?.cornerRadius == 10 && odd?.right == Settings().right, "\(String(describing: odd))")
        var full = Settings(); full.hideInFullScreen = true; full.alertMoments = false; full.left = [.fan]
        let copy = try? JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(full))
        check("Speichern und Laden ergibt dasselbe", copy == full)
    }

    private static func measuring() {
        let sampler = SystemSampler()
        let all = Set(Metric.allCases)
        _ = sampler.sample(all)
        Thread.sleep(forTimeInterval: 0.6)
        let first = sampler.sample(all)
        let again = sampler.sample(all)
        check("CPU springt beim schnellen Nachmessen nicht", first[.cpu] == again[.cpu] && first[.cpu]?.text != "–", "\(first[.cpu]!) \(again[.cpu]!)")
        for metric in Metric.allCases { check("\(metric.name) hat einen Wert", first[metric]?.available == true && first[metric]?.text != "–", "\(first[metric]!)") }
        let start = Date()
        for _ in 0..<20 { _ = sampler.sample(all) }
        print("  Messung im Schnitt: \(String(format: "%.2f", Date().timeIntervalSince(start) * 50)) ms")
    }

    private static func moments() {
        var rules = MomentRules()
        func state(_ share: Double, plugged: Bool = false) -> PowerState { PowerState(share: share, plugged: plugged, charging: plugged) }
        check("Beim Start bleibt es still", rules.next(state(0.15)) == nil)
        check("Einstecken", rules.next(state(0.15, plugged: true))?.title == "Lädt")
        check("Weiterladen bleibt still", rules.next(state(0.5, plugged: true)) == nil)
        check("Ausstecken", rules.next(state(0.5))?.kind == .unplugged)
        check("21 % bleibt still", rules.next(state(0.21)) == nil)
        check("20 % meldet sich", rules.next(state(0.2))?.kind == .batteryLow)
        check("19 % nicht noch einmal", rules.next(state(0.19)) == nil)
        check("10 % meldet sich", rules.next(state(0.1))?.value == "10 %")

        func pressure(_ mood: Mood) -> [Metric: Reading] { [.pressure: Reading(fraction: 0.95, text: "95", unit: "%", mood: mood)] }
        check("Ein Ausreißer zählt nicht", rules.next(pressure(.stressed), now: 0) == nil)
        check("Hält es an, kommt die Meldung", rules.next(pressure(.stressed), now: 2)?.kind == .memory)
        check("Dann ist Ruhe", rules.next(pressure(.stressed), now: 4) == nil && rules.next(pressure(.stressed), now: 5000) == nil)
        _ = rules.next(pressure(.happy), now: 5002)
        _ = rules.next(pressure(.stressed), now: 5004)
        check("Später wieder", rules.next(pressure(.stressed), now: 5006)?.kind == .memory)
        _ = rules.next(pressure(.happy), now: 5008)
        _ = rules.next(pressure(.stressed), now: 5010)
        check("Bei Flattern bleibt es still", rules.next(pressure(.stressed), now: 5012) == nil)
        check("Bis die Pause um ist", rules.next(pressure(.stressed), now: 5906)?.kind == .memory)
        func heat(_ mood: Mood) -> [Metric: Reading] { [.temperature: Reading(fraction: 0.9, text: "97", unit: "°", mood: mood)] }
        check("Kurze Hitze ist normal", rules.next(heat(.stressed), now: 6000) == nil && rules.next(heat(.stressed), now: 6018) == nil)
        check("Lange Hitze meldet sich", rules.next(heat(.stressed), now: 6020)?.value == "97°")
        let full = Reading(fraction: 0.97, text: "97", unit: "%", detail: "12 GB frei", mood: .stressed)
        check("Volle Festplatte meldet sich sofort", rules.next([.disk: full], now: 6030)?.value == "12 GB frei")
        check("Fehlender Sensor meldet nichts", rules.next([.temperature: .missing], now: 7000) == nil)
    }

    private static func apps() {
        for (path, owner) in [
            ("/Applications/Google Chrome.app/Contents/Frameworks/X.framework/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper", "/Applications/Google Chrome.app"),
            ("/System/Cryptexes/App/System/Applications/Safari.app/Contents/MacOS/Safari", "/System/Cryptexes/App/System/Applications/Safari.app"),
            ("/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder", "/System/Library/CoreServices/Finder.app"),
            ("/System/Library/CoreServices/Dock.app/Contents/MacOS/Dock", "macOS"), ("/usr/libexec/rapportd", "macOS"), ("", "macOS"),
            ("/opt/homebrew/bin/node", "node"), ("/usr/local/bin/docker", "docker"),
        ] { check("Gehört zu \((owner as NSString).lastPathComponent)", AppSampler.owner(path: path) == owner, AppSampler.owner(path: path)) }

        // Ein Kern läuft absichtlich voll. Das muss als Anteil am ganzen Prozessor herauskommen.
        let sampler = AppSampler()
        let before = sampler.sample(top: 50)
        check("Erste Messung kennt nur Speicher", before.cpu == nil && !before.memory.isEmpty)
        let done = Date().addingTimeInterval(1.5)
        var x = 1.0
        while Date() < done { x = sin(x) + 1 }
        let start = Date()
        let after = sampler.sample(top: 50)
        let cost = Date().timeIntervalSince(start) * 1000
        let me = after.cpu?.first { $0.id == Bundle.main.bundlePath }?.value ?? 0
        let core = 1 / Double(ProcessInfo.processInfo.activeProcessorCount)
        // Gestartet aus einem Terminal zählt die Zeit dort mit, deshalb dürfen auch andere den Kern haben.
        let most = after.cpu?.filter { $0.id != AppSampler.system }.map(\.value).max() ?? 0
        check("Ein voller Kern wird erkannt", max(me, most) > core * 0.8 && max(me, most) < core * 1.6, "\(me) \(most) statt \(core)")
        let sum = after.cpu?.map(\.value).reduce(0, +) ?? 0
        check("Alle Anteile zusammen bleiben unter 100 %", sum > 0 && sum <= 1.05, "\(sum)")
        print("  Apps finden: \(String(format: "%.1f", cost)) ms,", (after.cpu ?? []).prefix(4).map { "\(AppFace.name($0.id)) \(SystemSampler.percent($0.value)) %" },
              after.memory.prefix(4).map { "\(AppFace.name($0.id)) \(SystemSampler.size($0.value))" })
    }
}
#endif
