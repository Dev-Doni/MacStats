import AppKit

MainActor.assumeIsolated {
    let app = NSApplication.shared
    #if DEBUG
    if let i = CommandLine.arguments.firstIndex(of: "--bilder"), CommandLine.arguments.count > i + 1 {
        Snapshots.render(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
        exit(0)
    }
    if CommandLine.arguments.contains("--selbsttest") { exit(SelfTest.run()) }
    #endif
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
