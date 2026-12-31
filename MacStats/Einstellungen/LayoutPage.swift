import SwiftUI
import UniformTypeIdentifiers

/// Live-Vorschau, Anordnung per Drag-and-drop und Optionen zum gewählten Wert.
struct LayoutPage: View {
    @Bindable var preferences: Preferences
    let stats: StatsStore
    @State var selected: Metric = .cpu

    var body: some View {
        Form {
            Section {
                NotchPreview(preferences: preferences, stats: stats)
                    .listRowInsets(EdgeInsets())
            }
            Section {
                HStack(alignment: .top, spacing: 10) {
                    bin("Links", preferences.settings.left, .left)
                    bin("Rechts", preferences.settings.right, .right)
                }
                .padding(.vertical, 2)
                bin("Ausgeblendet", Metric.allCases.filter { preferences.side(of: $0) == nil }, nil)
                    .padding(.vertical, 2)
            } header: {
                Text("Anordnung")
            } footer: {
                Text("Zieh die Werte an ihren Platz. Klick einen an, um ihn anzupassen.")
            }
            MetricOptionsSection(metric: selected, preferences: preferences, stats: stats)
        }
        .formStyle(.grouped)
    }

    private func bin(_ title: String, _ metrics: [Metric], _ side: Side?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            FlowLayout(spacing: 6) {
                ForEach(metrics) { metric in
                    MetricChip(metric: metric, reading: stats[metric], icon: preferences.options(metric).icon,
                               selected: metric == selected, blink: stats.blink) { selected = metric }
                        .draggable(metric.rawValue)
                        .dropDestination(for: String.self) { items, _ in drop(items, side, before: metric) }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 30, alignment: .topLeading)
            .padding(8)
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12, style: .continuous))
            .overlay {
                if metrics.isEmpty { Text("Hierher ziehen").font(.callout).foregroundStyle(.tertiary) }
            }
            .dropDestination(for: String.self) { items, _ in drop(items, side, before: nil) }
        }
    }

    @discardableResult
    private func drop(_ items: [String], _ side: Side?, before target: Metric?) -> Bool {
        guard let metric = items.first.flatMap(Metric.init(rawValue:)) else { return false }
        withAnimation(.snappy) { preferences.move(metric, to: side, before: target) }
        selected = metric
        return true
    }
}

private struct MetricChip: View {
    let metric: Metric
    let reading: Reading
    let icon: IconChoice
    let selected: Bool
    let blink: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                IconView(choice: icon, size: 18, mood: reading.mood, level: reading.fraction, blink: blink, tint: metric.tint)
                Text(metric.name).font(.callout).fontWeight(.medium).foregroundStyle(.white)
            }
            .padding(.leading, 7).padding(.trailing, 10)
            .frame(height: 28)
            .background(.black, in: .capsule)
            .overlay { RoundedRectangle(cornerRadius: 13, style: .circular).inset(by: 1).stroke(Color.accentColor, lineWidth: 2).opacity(selected ? 1 : 0) }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Der obere Bildschirmrand als kleine Bühne.
struct NotchPreview: View {
    let preferences: Preferences
    let stats: StatsStore
    @State private var model = NotchModel()

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.36, green: 0.50, blue: 0.98), Color(red: 0.76, green: 0.52, blue: 0.96), Color(red: 1.0, green: 0.66, blue: 0.62)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            NotchView(model: model, stats: stats, preferences: preferences)
                .allowsHitTesting(false)
            // Nur in der Vorschau: die Kamera andeuten.
            Circle().fill(Color(white: 0.11)).overlay { Circle().fill(Color(red: 0.12, green: 0.17, blue: 0.32)).padding(2.5) }
                .frame(width: 9, height: 9)
                .padding(.top, 11)
        }
        .frame(height: 104)
        .clipShape(.rect(cornerRadius: 10, style: .continuous))
        .accessibilityLabel("Vorschau der Notch")
    }
}

private struct MetricOptionsSection: View {
    let metric: Metric
    @Bindable var preferences: Preferences
    let stats: StatsStore
    @State private var choosingIcon = false

    var body: some View {
        let options = preferences.options(metric)
        let reading = stats[metric]
        Section {
            HStack(spacing: 12) {
                IconView(choice: options.icon, size: 34, mood: reading.mood, level: reading.fraction, blink: stats.blink, tint: metric.tint)
                    .frame(width: 52, height: 52)
                    .background(.black, in: .rect(cornerRadius: 13, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(metric.name).font(.headline)
                    Text(metric.explanation).font(.callout).foregroundStyle(.secondary)
                    Text(reading.detail).font(.callout).monospacedDigit().foregroundStyle(.secondary)
                }
                Spacer()
                Button("Symbol ändern …") { choosingIcon = true }
                    .popover(isPresented: $choosingIcon, arrowEdge: .bottom) {
                        IconPicker(selection: preferences.binding(metric, \.icon), metric: metric, forgetImage: preferences.forgetImage)
                    }
            }
            Picker("Position", selection: Binding { preferences.side(of: metric) } set: { side in
                withAnimation(.snappy) { preferences.move(metric, to: side) }
            }) {
                Text("Links").tag(Side?.some(.left))
                Text("Rechts").tag(Side?.some(.right))
                Text("Ausgeblendet").tag(Side?.none)
            }
            if preferences.side(of: metric) != nil {
                LabeledContent("Reihenfolge") {
                    ControlGroup {
                        Button("Nach links", systemImage: "chevron.left") { withAnimation(.snappy) { preferences.shift(metric, by: -1) } }
                        Button("Nach rechts", systemImage: "chevron.right") { withAnimation(.snappy) { preferences.shift(metric, by: 1) } }
                    }
                    .labelStyle(.iconOnly)
                    .fixedSize()
                }
            }
            if metric.supportsStyles {
                Picker("Darstellung", selection: preferences.binding(metric, \.style)) {
                    ForEach(DisplayStyle.allCases) { Text($0.name).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            if metric.supportsGigabytes, options.style == .number {
                Picker("Einheit", selection: preferences.binding(metric, \.gigabytes)) {
                    Text("Prozent").tag(false)
                    Text("Gigabyte").tag(true)
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

struct IconPicker: View {
    @Binding var selection: IconChoice
    let metric: Metric
    var forgetImage: (String) -> Void = { _ in }
    private var tint: Color { metric.tint }
    @State private var emoji = ""
    @State private var importing = false
    @State private var images = CustomIcons.all
    @State private var error: String?

    private let columns = Array(repeating: GridItem(.fixed(38), spacing: 6), count: 9)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                group("Passend zu \(metric.name)", Figure.matching(metric).map(IconChoice.figure))
                group("Für andere Werte", Metric.allCases.filter { $0 != metric }.flatMap(Figure.matching).map(IconChoice.figure))
                group("Figürchen", Figure.gadgets.map(IconChoice.figure))
                group("Tierchen", Figure.animals.map(IconChoice.figure))
                group("Klassisch", IconSet.symbols.map(IconChoice.symbol))
                VStack(alignment: .leading, spacing: 6) {
                    header("Eigene")
                    if !images.isEmpty { grid(images.map(IconChoice.image)) }
                    HStack {
                        TextField("Emoji", text: $emoji, prompt: Text("Emoji eingeben"))
                            .textFieldStyle(.roundedBorder)
                            .labelsHidden()
                            .frame(width: 130)
                            .onChange(of: emoji) { _, new in
                                // Buchstaben und Ziffern sind keine Symbole.
                                let kept = new.last(where: \.isEmoji).map(String.init) ?? ""
                                if kept != new { emoji = kept }
                                if !kept.isEmpty { selection = .emoji(kept) }
                            }
                        Button("Bild auswählen …", systemImage: "photo") { importing = true }
                    }
                    if let error { Text(error).font(.callout).foregroundStyle(.red) }
                }
            }
            .padding(16)
        }
        .frame(width: 422, height: 440)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image, .svg]) { result in
            do {
                let url = try result.get()
                let secured = url.startAccessingSecurityScopedResource()
                defer { if secured { url.stopAccessingSecurityScopedResource() } }
                let name = try CustomIcons.add(from: url)
                images = CustomIcons.all
                selection = .image(name)
                error = nil
            } catch {
                self.error = "Das Bild ließ sich nicht laden."
            }
        }
    }

    private func header(_ text: String) -> some View {
        Text(text).font(.subheadline).fontWeight(.semibold).foregroundStyle(.secondary)
    }

    private func group(_ title: String, _ choices: [IconChoice]) -> some View {
        VStack(alignment: .leading, spacing: 6) { header(title); grid(choices) }
    }

    private func grid(_ choices: [IconChoice]) -> some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
            ForEach(choices, id: \.self) { choice in
                Button { selection = choice } label: {
                    IconView(choice: choice, size: 25, tint: tint)
                        .frame(width: 38, height: 38)
                        .background(.black, in: .rect(cornerRadius: 10, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.accentColor, lineWidth: 2.5).opacity(selection == choice ? 1 : 0)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label(choice))
                .help(label(choice))
                .contextMenu {
                    if case .image(let name) = choice {
                        Button("In den Papierkorb legen", systemImage: "trash") {
                            forgetImage(name)
                            CustomIcons.remove(name)
                            images = CustomIcons.all
                        }
                    }
                }
            }
        }
    }

    private func label(_ choice: IconChoice) -> String {
        switch choice {
        case .figure(let f): f.name
        case .symbol(let s): IconSet.symbolNames.first { $0.key == s }?.value ?? "Symbol"
        case .emoji(let e): e
        case .image: "Eigenes Bild"
        }
    }
}

extension Character {
    var isEmoji: Bool {
        guard let first = unicodeScalars.first else { return false }
        return first.properties.isEmojiPresentation || (first.properties.isEmoji && unicodeScalars.count > 1)
    }
}

/// Bricht Elemente wie Text um.
struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, p) in zip(subviews, arrange(bounds.width, subviews).points) {
            view.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }
    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var points: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let s = view.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { x = 0; y += row + spacing; row = 0 }
            points.append(CGPoint(x: x, y: y))
            x += s.width + spacing
            row = max(row, s.height)
            widest = max(widest, x - spacing)
        }
        return (points, CGSize(width: widest, height: y + row))
    }
}
