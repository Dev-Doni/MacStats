import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let preferences = Preferences()
    private let stats = StatsStore()
    private var notch: NotchController?
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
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
        notch.attach()
        #if DEBUG
        if CommandLine.arguments.contains("--klicktest") { notch.clickTest() }
        #endif
        stats.start(every: preferences.settings.interval)
        observeInterval()

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.stats.stop() }
        }
        workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.stats.start(every: self.preferences.settings.interval)
                self.notch?.attach()
            }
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

    private func observeInterval() {
        let current = withObservationTracking { preferences.settings.interval } onChange: { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.intervalMayHaveChanged() } }
        }
        lastInterval = current
    }
    private var lastInterval = 0.0
    private func intervalMayHaveChanged() {
        let old = lastInterval
        observeInterval()
        if old != lastInterval { stats.start(every: lastInterval) }
    }

    @objc func showSettings() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 640),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "MacStats"
            w.isReleasedWhenClosed = false
            w.contentMinSize = NSSize(width: 720, height: 520)
            w.contentViewController = NSHostingController(rootView: SettingsView(preferences: preferences, stats: stats))
            w.setContentSize(NSSize(width: 760, height: 640))
            w.toolbarStyle = .unified
            w.delegate = self
            w.center()
            window = w
        }
        NSApp.setActivationPolicy(.regular)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate()
        stats.refresh()
    }

    func windowWillClose(_ notification: Notification) {
        // Ganz freigeben, damit die Vorschau im Hintergrund nicht weiterläuft.
        window?.contentViewController = nil
        window = nil
        NSApp.setActivationPolicy(.accessory)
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
