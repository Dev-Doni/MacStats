import SwiftUI

@MainActor @Observable
final class NotchModel {
    var notch = CGSize(width: 185, height: 32)
    var leftContent: CGFloat = 0
    var rightContent: CGFloat = 0
    var panelHeight: CGFloat = 0
    var expanded = false
    var retracted = false
    /// Läuft gerade eine kurze Meldung, ersetzt sie die Werte.
    var moment: Moment?
    var momentLeft: CGFloat = 0
    var momentRight: CGFloat = 0
    /// Mauszeiger über der Notch, für die Blicke der Figuren.
    var pointer: CGPoint?

    static let expandedWidth: CGFloat = 560
    static let flare: CGFloat = 6
    /// So viel wächst die Notch bei einer Meldung nach unten.
    static let momentDrop: CGFloat = 5

    /// Breite der beiden Flügel im geschlossenen Zustand.
    func wings(symmetric: Bool) -> (left: CGFloat, right: CGFloat) {
        let widest = max(leftContent, rightContent)
        return symmetric ? (widest, widest) : (leftContent, rightContent)
    }
}

struct NotchView: View {
    let model: NotchModel
    let stats: StatsStore
    let preferences: Preferences
    var openSettings: () -> Void = {}
    var toggle: () -> Void = {}
    var hover: (Bool) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let settings = preferences.settings
        let hidden = model.retracted && !model.expanded
        let moment = hidden || model.expanded ? nil : model.moment
        // Bei einer Meldung wächst die Notch, sie wird nie schmaler als mit den Werten.
        let widest = max(model.momentLeft, model.momentRight, model.leftContent + 10, model.rightContent + 10)
        let closed = moment == nil ? model.wings(symmetric: settings.symmetric) : (left: widest, right: widest)
        let extra = model.expanded ? max((NotchModel.expandedWidth - model.notch.width - closed.left - closed.right) / 2, 40) : 0
        let left = hidden ? 0 : closed.left + extra
        let right = hidden ? 0 : closed.right + extra
        let shape = NotchShape(flare: model.expanded ? 10 : NotchModel.flare,
                               radius: model.expanded ? 26 : settings.cornerRadius + (moment == nil ? 0 : 5))
        let motion: Animation = reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: moment == nil ? 0.82 : 0.68)

        VStack(spacing: 0) {
            HStack(spacing: 0) {
                wing(.left, settings.left, moment, width: left, content: closed.left, hidden: hidden)
                Color.clear.frame(width: model.notch.width)
                wing(.right, settings.right, moment, width: right, content: closed.right, hidden: hidden)
            }
            .frame(height: model.notch.height + (moment == nil ? 0 : NotchModel.momentDrop))
            if model.expanded {
                details.transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92, anchor: .top)))
            }
        }
        .modifier(GazeProvider(model: model))
        .padding(.horizontal, model.expanded ? 10 : NotchModel.flare)
        .clipShape(shape)
        .background {
            // Aufgeklappt ein weicher Schatten, bei einer Meldung ein Schimmer in ihrer Farbe.
            shape.fill(.black)
                .shadow(color: model.expanded ? .black.opacity(0.45) : (moment?.color ?? .clear).opacity(moment?.glow ?? 0),
                        radius: model.expanded ? 18 : moment == nil ? 0 : 8, y: model.expanded ? 8 : 0)
        }
        .contentShape(shape)
        .onHover { hover($0) }
        .onContinuousHover(coordinateSpace: .global) { phase in
            if case .active(let p) = phase { model.pointer = p } else { model.pointer = nil }
        }
        .onTapGesture { toggle() }
        .contextMenu {
            Button("Einstellungen …", systemImage: "gearshape", action: openSettings)
            Divider()
            Button("MacStats beenden", systemImage: "power") { NSApp.terminate(nil) }
        }
        // Bei ungleichen Flügeln muss die Mitte auf der Kamera bleiben.
        .offset(x: (right - left) / 2)
        .animation(motion, value: model.expanded)
        .animation(motion, value: model.retracted)
        .animation(motion, value: moment)
        .animation(motion, value: [model.leftContent, model.rightContent, widest])
        .animation(motion, value: settings.symmetric)
        .animation(motion, value: settings.cornerRadius)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
    }

    private func wing(_ side: Side, _ metrics: [Metric], _ moment: Moment?, width: CGFloat, content: CGFloat, hidden: Bool) -> some View {
        ZStack {
            if let moment {
                MomentWing(moment: moment, side: side, icon: preferences.options(moment.metric).icon)
                    .id(moment.kind)
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded(.up) } action: {
                        if side == .left { model.momentLeft = $0 } else { model.momentRight = $0 }
                    }
                    .frame(width: content, alignment: side == .left ? .leading : .trailing)
                    .transition(swap)
            } else {
                HStack(spacing: 11) {
                    ForEach(metrics) { metric in
                        MetricBadge(metric: metric, stats: stats, preferences: preferences)
                            .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, metrics.isEmpty ? 0 : 10)
                .fixedSize()
                .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded(.up) } action: {
                    if side == .left { model.leftContent = $0 } else { model.rightContent = $0 }
                }
                .transition(swap)
            }
        }
        .opacity(hidden ? 0 : 1)
        .blur(radius: hidden ? 6 : 0)
        .frame(width: content)
        .frame(width: width, alignment: side == .left ? .trailing : .leading)
    }

    /// Erst geht das Alte, dann kommt das Neue. Sonst lägen die Texte kurz übereinander.
    private var swap: AnyTransition {
        let change: AnyTransition = reduceMotion ? .opacity : AnyTransition(.blurReplace)
        return .asymmetric(insertion: change.animation(.easeOut(duration: 0.3).delay(0.13)), removal: change.animation(.easeIn(duration: 0.13)))
    }

    private var details: some View {
        let shown = preferences.shown.isEmpty ? [.cpu, .gpu, .ram, .pressure] : preferences.shown
        let columns = shown.count == 1 ? 1 : shown.count == 2 || shown.count == 4 ? 2 : 3
        return VStack(spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                ForEach(shown) { MetricCard(metric: $0, stats: stats, preferences: preferences) }
            }
            if preferences.settings.showTopApps { TopAppsView(stats: stats, preferences: preferences) }
            HStack {
                Button("Aktivitätsanzeige", systemImage: "waveform.path.ecg") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
                }
                Spacer()
                Button("Einstellungen", systemImage: "gearshape.fill", action: openSettings)
            }
            .buttonStyle(PillButtonStyle())
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { model.panelHeight = $0 }
    }
}

/// Eigene kleine Ansicht, damit eine Mausbewegung nicht die ganze Notch neu berechnet.
private struct GazeProvider: ViewModifier {
    let model: NotchModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content.environment(\.gaze, reduceMotion ? nil : model.pointer)
    }
}

struct PillButtonStyle: ButtonStyle {
    @State private var hovering = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 11)
            .frame(height: 26)
            .background(.white.opacity(configuration.isPressed ? 0.24 : hovering ? 0.17 : 0.1), in: .capsule)
            .contentShape(.capsule)
            .onHover { hovering = $0 }
            .animation(.smooth(duration: 0.15), value: hovering)
    }
}
