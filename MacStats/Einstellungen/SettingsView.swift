import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @Bindable var preferences: Preferences
    let stats: StatsStore
    var showExamples: () -> Void = {}
    @State var page: Page? = .notch

    enum Page: String, CaseIterable, Identifiable {
        case notch, look, general
        var id: String { rawValue }
        var title: String {
            switch self {
            case .notch: "Notch"
            case .look: "Aussehen"
            case .general: "Allgemein"
            }
        }
        var symbol: String {
            switch self {
            case .notch: "macbook"
            case .look: "paintbrush.fill"
            case .general: "gearshape.fill"
            }
        }
        var color: Color {
            switch self {
            case .notch: .blue
            case .look: .pink
            case .general: .gray
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(Page.allCases, selection: $page) { page in
                Label {
                    Text(page.title)
                } icon: {
                    Image(systemName: page.symbol)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 21, height: 21)
                        .background(page.color.gradient, in: .rect(cornerRadius: 6, style: .continuous))
                }
                .tag(page)
            }
            .navigationSplitViewColumnWidth(min: 170, ideal: 180, max: 220)
        } detail: {
            Group {
                switch page ?? .notch {
                case .notch: LayoutPage(preferences: preferences, stats: stats)
                case .look: LookPage(preferences: preferences, stats: stats)
                case .general: GeneralPage(preferences: preferences, showExamples: showExamples)
                }
            }
            .navigationTitle((page ?? .notch).title)
        }
    }
}

// MARK: Aussehen

struct LookPage: View {
    @Bindable var preferences: Preferences
    let stats: StatsStore

    var body: some View {
        Form {
            Section("Symbole für alle Werte") {
                HStack(spacing: 10) {
                    ForEach(IconSet.allCases) { set in
                        IconSetButton(set: set, selected: isActive(set)) { preferences.applyIconSet(set) }
                    }
                }
                .padding(.vertical, 4)
                Toggle("Symbole anzeigen", isOn: $preferences.settings.showIcons)
                LabeledContent("Symbolgröße") {
                    Slider(value: $preferences.settings.iconSize, in: 14...22, step: 1) {} minimumValueLabel: {
                        Image(systemName: "pawprint.fill").font(.system(size: 9))
                    } maximumValueLabel: {
                        Image(systemName: "pawprint.fill").font(.system(size: 15))
                    }
                    .frame(width: 220)
                }
                .disabled(!preferences.settings.showIcons)
            }
            Section {
                LabeledContent("Rundung unten") {
                    Slider(value: $preferences.settings.cornerRadius, in: 6...16, step: 0.5) {} minimumValueLabel: {
                        Image(systemName: "square")
                    } maximumValueLabel: {
                        Image(systemName: "app")
                    }
                    .frame(width: 220)
                }
                Toggle("Beide Seiten gleich breit", isOn: $preferences.settings.symmetric)
                Toggle(isOn: $preferences.settings.warningColors) {
                    Text("Warnfarben")
                    Text("Hohe Werte werden orange, kritische rot.")
                }
            } header: {
                Text("Form und Farbe")
            }
        }
        .formStyle(.grouped)
    }

    private func isActive(_ set: IconSet) -> Bool {
        Metric.allCases.allSatisfy { preferences.options($0).icon == set.icon(for: $0) }
    }
}

private struct IconSetButton: View {
    let set: IconSet
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    ForEach([Metric.cpu, .gpu, .ram, .pressure]) { m in
                        IconView(choice: set.icon(for: m), size: 24, tint: m.tint)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(.black, in: .rect(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14.5, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: 2.5).padding(-4).opacity(selected ? 1 : 0)
                }
                Text(set.name).font(.callout).fontWeight(selected ? .semibold : .regular)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: Allgemein

struct GeneralPage: View {
    @Bindable var preferences: Preferences
    let showExamples: () -> Void
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                Toggle("Beim Anmelden öffnen", isOn: Binding { login } set: { setLogin($0) })
                if let loginError { Text(loginError).font(.callout).foregroundStyle(.red) }
                Picker("Aktualisieren", selection: $preferences.settings.interval) {
                    Text("Jede Sekunde").tag(1.0)
                    Text("Alle 2 Sekunden").tag(2.0)
                    Text("Alle 5 Sekunden").tag(5.0)
                }
            } footer: {
                Text("Im Stromsparmodus misst MacStats höchstens alle 5 Sekunden.")
            }
            Section("Details") {
                Picker("Aufklappen", selection: $preferences.settings.openOnHover) {
                    Text("Per Klick").tag(false)
                    Text("Beim Darüberfahren").tag(true)
                }
                Toggle(isOn: $preferences.settings.showTopApps) {
                    Text("Größte Verbraucher")
                    Text("Zeigt aufgeklappt, welche Apps gerade am meisten Prozessor und Speicher brauchen.")
                }
            }
            Section {
                Toggle(isOn: $preferences.settings.powerMoments) {
                    Text("Beim Laden")
                    Text("Zeigt kurz den Ladestand, wenn du das Netzteil ein- oder aussteckst.")
                }
                Toggle(isOn: $preferences.settings.alertMoments) {
                    Text("Wenn es eng wird")
                    Text("Bei schwacher Batterie, knappem Speicher, großer Hitze oder fast voller Festplatte.")
                }
            } header: {
                HStack {
                    Text("Notchi meldet sich")
                    Spacer()
                    Button("Zeig mal", action: showExamples).buttonStyle(.link).font(.callout)
                }
            }
            Section("Platz machen") {
                Toggle(isOn: $preferences.settings.yieldToMenuBar) {
                    Text("Menüleiste freigeben")
                    Text("Die Anzeige zieht sich ein, solange der Mauszeiger in der Menüleiste ist. Praktisch bei Apps mit vielen Menüs.")
                }
                Toggle("Im Vollbild ausblenden", isOn: $preferences.settings.hideInFullScreen)
            }
            Section {
                HStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 44, height: 44).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MacStats \(version)").font(.headline)
                        Text("Open Source unter der MIT-Lizenz").font(.callout).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Link("Projektseite", destination: URL(string: "https://github.com/Dev-Doni/MacStats")!)
                    Link("Neue Versionen", destination: URL(string: "https://github.com/Dev-Doni/MacStats/releases")!)
                }
                HStack {
                    Spacer()
                    Button("MacStats beenden") { NSApp.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    private func setLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = "Das hat nicht geklappt: \(error.localizedDescription)"
        }
        login = SMAppService.mainApp.status == .enabled
        if on, SMAppService.mainApp.status == .requiresApproval {
            loginError = "Bitte in den Systemeinstellungen unter „Anmeldeobjekte“ erlauben."
        }
    }
}
