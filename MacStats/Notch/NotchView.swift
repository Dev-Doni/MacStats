import SwiftUI

@MainActor @Observable
final class NotchModel {
    var notch = CGSize(width: 185, height: 32)
    var leftContent: CGFloat = 0
    var rightContent: CGFloat = 0
    var panelHeight: CGFloat = 0
    var expanded = false
    var retracted = false
    var hovering = false

    static let expandedWidth: CGFloat = 560
    static let flare: CGFloat = 6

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

    static let motion = Animation.spring(response: 0.42, dampingFraction: 0.82)

    var body: some View {
        let settings = preferences.settings
        let closed = model.wings(symmetric: settings.symmetric)
        let hidden = model.retracted && !model.expanded
        let extra = model.expanded ? max((NotchModel.expandedWidth - model.notch.width - closed.left - closed.right) / 2, 40) : 0
        let left = hidden ? 0 : closed.left + extra
        let right = hidden ? 0 : closed.right + extra
        let shape = NotchShape(flare: model.expanded ? 10 : NotchModel.flare, radius: model.expanded ? 26 : settings.cornerRadius)

        VStack(spacing: 0) {
            HStack(spacing: 0) {
                wing(settings.left, inner: .trailing, width: left, content: closed.left, hidden: hidden) { model.leftContent = $0 }
                Color.clear.frame(width: model.notch.width)
                wing(settings.right, inner: .leading, width: right, content: closed.right, hidden: hidden) { model.rightContent = $0 }
            }
            .frame(height: model.notch.height)
            if model.expanded {
                details.transition(.opacity.combined(with: .scale(scale: 0.92, anchor: .top)))
            }
        }
        .padding(.horizontal, model.expanded ? 10 : NotchModel.flare)
        .background { shape.fill(.black) }
        .clipShape(shape)
        .contentShape(shape)
        .shadow(color: .black.opacity(model.expanded ? 0.45 : 0), radius: 18, y: 8)
        .onHover { model.hovering = $0; hover($0) }
        .onTapGesture { toggle() }
        .contextMenu {
            Button("Einstellungen …", systemImage: "gearshape", action: openSettings)
            Divider()
            Button("MacStats beenden", systemImage: "power") { NSApp.terminate(nil) }
        }
        // Bei ungleichen Flügeln muss die Mitte auf der Kamera bleiben.
        .offset(x: (right - left) / 2)
        .animation(Self.motion, value: model.expanded)
        .animation(Self.motion, value: model.retracted)
        .animation(Self.motion, value: model.leftContent)
        .animation(Self.motion, value: model.rightContent)
        .animation(Self.motion, value: settings.symmetric)
        .animation(Self.motion, value: settings.cornerRadius)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
    }

    private func wing(_ metrics: [Metric], inner: HorizontalEdge, width: CGFloat, content: CGFloat, hidden: Bool,
                      measured: @escaping (CGFloat) -> Void) -> some View {
        HStack(spacing: 11) {
            ForEach(metrics) { metric in
                MetricBadge(metric: metric, stats: stats, preferences: preferences)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .padding(.horizontal, metrics.isEmpty ? 0 : 10)
        .fixedSize()
        .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded(.up) } action: { measured($0) }
        .opacity(hidden ? 0 : 1)
        .blur(radius: hidden ? 6 : 0)
        .frame(width: content)
        .frame(width: width, alignment: inner == .trailing ? .trailing : .leading)
    }

    private var details: some View {
        let shown = preferences.shown.isEmpty ? [.cpu, .gpu, .ram, .pressure] : preferences.shown
        let columns = shown.count == 1 ? 1 : shown.count == 2 || shown.count == 4 ? 2 : 3
        return VStack(spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                ForEach(shown) { MetricCard(metric: $0, stats: stats, preferences: preferences) }
            }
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
