import AppKit
import SwiftUI

private final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    // Sonst schiebt AppKit das Fenster unter die Menüleiste.
    override func constrainFrameRect(_ rect: NSRect, to screen: NSScreen?) -> NSRect { rect }
}

private final class NotchHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Legt das Fenster genau über die Kamera und steuert Auf- und Zuklappen.
@MainActor
final class NotchController {
    let model = NotchModel()
    private let stats: StatsStore
    private let preferences: Preferences
    private let openSettings: () -> Void
    private var panel: NotchPanel?
    private var monitors: [Any] = []
    private var shrink: DispatchWorkItem?
    private var closing: DispatchWorkItem?
    private var opening: DispatchWorkItem?
    private var fading: DispatchWorkItem?
    /// Meldet, ob man die Notch gerade sehen kann. Falls nicht, muss auch niemand messen.
    var visibilityChanged: () -> Void = {}

    init(stats: StatsStore, preferences: Preferences, openSettings: @escaping () -> Void) {
        self.stats = stats
        self.preferences = preferences
        self.openSettings = openSettings
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.attach() }
        }
    }

    /// Falsch bei zugeklapptem Mac, gesperrtem oder schlafendem Bildschirm und wenn etwas die Notch ganz verdeckt.
    var isVisible: Bool { panel?.isVisible == true && panel?.occlusionState.contains(.visible) == true }

    static var notchScreen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 && $0.auxiliaryTopLeftArea != nil }
    }

    /// Setzt das Fenster auf den Bildschirm mit Notch, falls einer aktiv ist.
    func attach() {
        guard let screen = Self.notchScreen, let l = screen.auxiliaryTopLeftArea, let r = screen.auxiliaryTopRightArea else {
            panel?.orderOut(nil)
            visibilityChanged()
            return
        }
        model.notch = CGSize(width: r.minX - l.maxX, height: screen.safeAreaInsets.top)
        let panel = panel ?? makePanel()
        self.panel = panel
        layout()
        applyFullScreenRule()
        panel.orderFrontRegardless()
        installMonitors()
        visibilityChanged()
    }

    /// Ohne „fullScreenAuxiliary“ lässt macOS das Fenster bei Vollbild-Apps von selbst weg.
    private func applyFullScreenRule() {
        let behavior: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle,
                                                     preferences.settings.hideInFullScreen ? .fullScreenNone : .fullScreenAuxiliary]
        if panel?.collectionBehavior != behavior { panel?.collectionBehavior = behavior }
    }

    private func makePanel() -> NotchPanel {
        let panel = NotchPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.isMovable = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        let view = NotchHostingView(rootView: NotchView(
            model: model, stats: stats, preferences: preferences,
            openSettings: { [weak self] in self?.setExpanded(false); self?.openSettings() },
            toggle: { [weak self] in guard let self else { return }; setExpanded(!model.expanded) },
            hover: { [weak self] in self?.hoverChanged($0) }))
        view.sizingOptions = []
        panel.contentView = view
        NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.visibilityChanged() }
        }
        observe()
        return panel
    }

    /// Passt das Fenster an, sobald sich Inhalt oder Zustand ändern.
    private func observe() {
        withObservationTracking {
            _ = (model.leftContent, model.rightContent, model.momentLeft, model.momentRight, model.moment, model.panelHeight, model.expanded, preferences.settings)
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.layout()
                    self.installMonitors()
                    self.applyFullScreenRule()
                    self.observe()
                }
            }
        }
    }

    private func layout() {
        guard let panel, let screen = Self.notchScreen, let l = screen.auxiliaryTopLeftArea else { return }
        let widest = max(model.leftContent, model.rightContent)
        var size = CGSize(width: model.notch.width + 2 * (widest + NotchModel.flare) + 8, height: model.notch.height + 2)
        if model.expanded {
            // Platz für den Schatten mitnehmen.
            size.width = max(size.width + 80, NotchModel.expandedWidth) + 100
            size.height = model.notch.height + max(model.panelHeight, 420) + 50
        } else if model.moment != nil {
            // Platz für den Schwung der Bewegung und den Schimmer.
            size.width = model.notch.width + 2 * max(widest, model.momentLeft, model.momentRight, 170) + 60
            size.height += NotchModel.momentDrop + 24
        }
        let center = l.maxX + model.notch.width / 2
        let frame = NSRect(x: center - size.width / 2, y: screen.frame.maxY - size.height, width: size.width, height: size.height)
        shrink?.cancel()
        guard frame != panel.frame else { return }
        if frame.width >= panel.frame.width, frame.height >= panel.frame.height {
            panel.setFrame(frame, display: true)
        } else {
            // Erst nach der Animation verkleinern, sonst wird sie abgeschnitten.
            let work = DispatchWorkItem { [weak panel] in panel?.setFrame(frame, display: true) }
            shrink = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
        }
    }

    /// Zeigt eine kurze Meldung, wenn gerade nichts anderes los ist.
    func present(_ moment: Moment) {
        guard isVisible, !model.expanded, !model.retracted else { return }
        fading?.cancel()
        model.moment = moment
        layout()
        let work = DispatchWorkItem { [weak self] in self?.model.moment = nil }
        fading = work
        DispatchQueue.main.asyncAfter(deadline: .now() + moment.duration, execute: work)
        AccessibilityNotification.Announcement("\(moment.title), \(moment.value)").post()
    }

    func setExpanded(_ on: Bool) {
        closing?.cancel()
        opening?.cancel()
        guard on != model.expanded else { return }
        if on { fading?.cancel(); model.moment = nil }
        if on { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
        model.expanded = on
        if on { layout(); stats.refresh() }
    }

    private func hoverChanged(_ inside: Bool) {
        closing?.cancel()
        opening?.cancel()
        if inside, preferences.settings.openOnHover, !model.expanded {
            let work = DispatchWorkItem { [weak self] in self?.setExpanded(true) }
            opening = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
        } else if !inside, model.expanded {
            let work = DispatchWorkItem { [weak self] in self?.setExpanded(false) }
            closing = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
        }
    }

    #if DEBUG
    /// Klickt auf die Notch und meldet, was passiert: MacStats --klicktest
    func clickTest() {
        func report(_ step: String) { print(step, "offen:", model.expanded, "Fenster:", panel?.frame ?? .zero, "Flügel:", model.leftContent, model.rightContent); fflush(stdout) }
        func click(_ fromTop: CGFloat) {
            guard let panel else { return }
            let p = NSPoint(x: panel.frame.width / 2 - 130, y: panel.frame.height - fromTop)
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                if let e = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                              windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) { panel.sendEvent(e) }
            }
        }
        func after(_ t: Double, _ f: @escaping @MainActor () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + t) { MainActor.assumeIsolated(f) } }
        var closed = NSRect.zero, failures = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failures += 1 }; print(ok ? "✓" : "✗", name) }
        after(1.5) { report("Start"); closed = self.panel?.frame ?? .zero; check("Notch ist sichtbar", self.isVisible)
            self.present(Moment(kind: .plugged, value: "67 %", level: 0.67, charging: true)) }
        after(2.3) { report("Meldung"); check("Meldung vergrößert das Fenster", (self.panel?.frame.width ?? 0) > closed.width && self.model.momentLeft > 40) ; click(16) }
        after(3.6) { report("Nach Klick"); check("Klick klappt auf und beendet die Meldung", self.model.expanded && self.model.moment == nil)
            self.present(Moment(kind: .heat, value: "97°", level: 0.9)); check("Aufgeklappt stört keine Meldung", self.model.moment == nil)
            check("Verbraucher sind da", self.stats.apps?.memory.isEmpty == false && self.stats.apps?.cpu != nil); click(16) }
        after(5) { report("Nach zweitem Klick"); check("Klick klappt wieder zu", !self.model.expanded && self.panel?.frame == closed)
            self.model.retracted = true }
        after(5.6) { report("Eingezogen"); self.model.retracted = false; self.panel?.orderOut(nil) }
        after(6.2) { check("Unsichtbar wird nicht gemessen", !self.isVisible && !self.stats.running); self.attach() }
        after(6.8) { check("Danach geht es weiter", self.isVisible && self.stats.running)
            print(failures == 0 ? "Alles in Ordnung" : "\(failures) Fehler"); exit(failures == 0 ? 0 : 1) }
    }
    #endif

    // MARK: Maus außerhalb des Fensters

    private var monitorsMouseMoves = false

    private func installMonitors() {
        let wantsMoves = preferences.settings.yieldToMenuBar
        guard monitors.isEmpty || wantsMoves != monitorsMouseMoves else { return }
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        monitorsMouseMoves = wantsMoves
        if !wantsMoves { model.retracted = false }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.setExpanded(false) }
        }) { monitors.append(m) }
        guard wantsMoves else { return }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }) { monitors.append(m) }
        if let m = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.pointerMoved() }
            return event
        }) { monitors.append(m) }
    }

    /// Macht die Menüleiste frei, solange der Zeiger darin unterwegs ist.
    private func pointerMoved() {
        guard let screen = Self.notchScreen, let l = screen.auxiliaryTopLeftArea else { return }
        let p = NSEvent.mouseLocation
        let inBar = screen.frame.contains(NSPoint(x: p.x, y: p.y - 1)) && p.y > screen.frame.maxY - model.notch.height - 1
        let wings = model.wings(symmetric: preferences.settings.symmetric)
        let overNotch = p.x > l.maxX - wings.left && p.x < l.maxX + model.notch.width + wings.right
        if !inBar {
            if model.retracted { model.retracted = false }
        } else if !overNotch, !model.expanded, !model.retracted {
            model.retracted = true
        }
    }
}
