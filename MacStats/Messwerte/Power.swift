import Foundation
import IOKit.ps

/// Zustand der eingebauten Batterie.
struct PowerState: Equatable {
    var share: Double
    var plugged: Bool
    var charging: Bool
    /// Bis voll beim Laden, sonst bis leer. Kurz nach dem Umstecken weiß macOS das noch nicht.
    var minutes: Int? = nil

    static func current() -> PowerState? {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = d[kIOPSCurrentCapacityKey] as? Int, let maximum = d[kIOPSMaxCapacityKey] as? Int, maximum > 0
            else { continue }
            let charging = d[kIOPSIsChargingKey] as? Bool ?? false
            let minutes = d[charging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int ?? -1
            return PowerState(share: Double(current) / Double(maximum),
                              plugged: d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue,
                              charging: charging, minutes: minutes > 0 ? minutes : nil)
        }
        return nil
    }
}

/// Bekommt von macOS Bescheid, sobald sich an der Stromversorgung etwas ändert. Fragt nie von sich aus nach.
@MainActor
final class PowerMonitor {
    private let changed: (PowerState) -> Void

    init(changed: @escaping (PowerState) -> Void) {
        self.changed = changed
        let me = Unmanaged.passUnretained(self).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.report() }
        }, me)?.takeRetainedValue() else { return }
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        report()
    }
    private var source: CFRunLoopSource?

    /// Danach darf macOS nicht mehr anrufen, sonst zeigt der Verweis ins Leere.
    func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        source = nil
    }

    private func report() { if let state = PowerState.current() { changed(state) } }
}
