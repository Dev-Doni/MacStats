import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let preferences = Preferences()
    private let stats = StatsStore()
    private var notch: NotchController?
    private var window: NSWindow?
    private var power: PowerMonitor?
    private var rules = MomentRules()
    private var screenAsleep = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Zwei Versionen gleichzeitig würden zwei Notches übereinander zeichnen. Die neue löst die alte ab.
        for other in NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "") where other != .current {
            other.terminate()
        }
        NSApp.setActivationPolicy(.accessory)
        NSApp.mainMenu = makeMenu()
        let notch = NotchController(stats: stats, preferences: preferences) { [weak self] in self?.showSettings() }
        self.notch = notch
        stats.wanted = { [weak self] in
            guard let self else { return [] }
            // Im Einstellungsfenster sollen alle Figuren leben, sonst nur das Nötige messen.
            if window?.isVisible == true { return Set(Metric.allCases) }
            return Set(preferences.shown.isEmpty ? [.cpu, .gpu, .ram, .pressure] : preferences.shown)
        }
        stats.watched = { [weak self] in self?.preferences.settings.alertMoments == true ? [.pressure, .temperature, .disk] : [] }
        stats.wantsApps = { [weak self] in self?.notch?.model.expanded == true && self?.preferences.settings.showTopApps == true }
        stats.updated = { [weak self] in self?.lookForTrouble($0) }
        notch.visibilityChanged = { [weak self] in self?.updateSampling() }
        notch.attach()
        power = PowerMonitor { [weak self] in self?.powerChanged($0) }
        #if DEBUG
        if CommandLine.arguments.contains("--klicktest") { notch.clickTest() }
        #endif
        updateSampling()
        observeInterval()

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.screenAsleep = true; self?.updateSampling() }
        }
        workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.screenAsleep = false; self?.notch?.attach() }
        }
        NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateSampling() }
        }

        if !UserDefaults.standard.bool(forKey: "welcomed") || NotchController.notchScreen == nil {
            UserDefaults.standard.set(true, forKey: "welcomed")
            showSettings()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return true
    }

    // MARK: Messen, aber nur wenn es jemand sieht

    private var currentInterval = 0.0

    private func updateSampling() {
        let needed = window != nil || (!screenAsleep && notch?.isVisible == true)
        guard needed else {
            stats.stop()
            return
        }
        // Im Stromsparmodus genügt es seltener.
        let interval = max(preferences.settings.interval, ProcessInfo.processInfo.isLowPowerModeEnabled ? 5 : 0)
        guard !stats.running || interval != currentInterval else { return }
        currentInterval = interval
        stats.start(every: interval)
    }

    private func observeInterval() {
        withObservationTracking { _ = preferences.settings.interval } onChange: { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.updateSampling(); self?.observeInterval() } }
        }
    }

    // MARK: Notchi meldet sich

    private func powerChanged(_ state: PowerState) {
        guard let moment = rules.next(state) else { return }
        guard moment.isAlert ? preferences.settings.alertMoments : preferences.settings.powerMoments else { return }
        // Ob wirklich geladen wird, weiß macOS erst einen Augenblick nach dem Einstecken.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            MainActor.assumeIsolated { self?.notch?.present(.power(PowerState.current() ?? state, moment.kind)) }
        }
    }

    private func lookForTrouble(_ readings: [Metric: Reading]) {
        guard preferences.settings.alertMoments,
              let moment = rules.next(readings, now: ProcessInfo.processInfo.systemUptime) else { return }
        notch?.present(moment)
    }

    /// Zum Ausprobieren aus den Einstellungen: einmal Laden, dann eine Warnung.
    private func showExamples() {
        let share = PowerState.current()?.share ?? 0.8
        notch?.present(Moment(kind: .plugged, value: "\(SystemSampler.percent(share)) %", level: share, charging: true))
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.4) { [weak self] in
            MainActor.assumeIsolated { self?.notch?.present(Moment(kind: .heat, value: "97°", level: 0.9)) }
        }
    }

    @objc func showSettings() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 640),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "MacStats"
            w.isReleasedWhenClosed = false
            w.contentMinSize = NSSize(width: 720, height: 520)
            w.contentViewController = NSHostingController(rootView: SettingsView(
                preferences: preferences, stats: stats, showExamples: { [weak self] in self?.showExamples() }))
            w.setContentSize(NSSize(width: 760, height: 640))
            w.toolbarStyle = .unified
            w.delegate = self
            w.center()
            window = w
        }
        NSApp.setActivationPolicy(.regular)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate()
        updateSampling()
        stats.refresh()
    }

    func windowWillClose(_ notification: Notification) {
        // Ganz freigeben, damit die Vorschau im Hintergrund nicht weiterläuft.
        window?.contentViewController = nil
        window = nil
        NSApp.setActivationPolicy(.accessory)
        updateSampling()
    }

    private func makeMenu() -> NSMenu {
        let main = NSMenu()
        func add(_ title: String, _ items: [NSMenuItem]) {
            let menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        let settings = NSMenuItem(title: "Einstellungen …", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        add("MacStats", [
            NSMenuItem(title: "Über MacStats", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""),
            .separator(), settings, .separator(),
            NSMenuItem(title: "MacStats ausblenden", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"),
            NSMenuItem(title: "MacStats beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"),
        ])
        add("Bearbeiten", [
            NSMenuItem(title: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x"),
            NSMenuItem(title: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
            NSMenuItem(title: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v"),
        ])
        add("Fenster", [
            NSMenuItem(title: "Schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"),
            NSMenuItem(title: "Im Dock ablegen", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"),
        ])
        return main
    }
}
