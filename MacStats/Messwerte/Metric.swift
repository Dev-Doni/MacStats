import SwiftUI

/// Alles, was MacStats messen kann.
enum Metric: String, Codable, CaseIterable, Identifiable {
    case cpu, gpu, ram, pressure, temperature, fan, network, disk, battery

    var id: String { rawValue }

    var name: String {
        switch self {
        case .cpu: "CPU"
        case .gpu: "GPU"
        case .ram: "RAM"
        case .pressure: "Speicherdruck"
        case .temperature: "Temperatur"
        case .fan: "Lüfter"
        case .network: "Netzwerk"
        case .disk: "Festplatte"
        case .battery: "Batterie"
        }
    }

    var explanation: String {
        switch self {
        case .cpu: "Auslastung aller Prozessorkerne"
        case .gpu: "Auslastung der Grafikeinheit"
        case .ram: "Belegter Arbeitsspeicher"
        case .pressure: "Wie sehr der Arbeitsspeicher unter Druck steht"
        case .temperature: "Mittlere Temperatur des Chips"
        case .fan: "Drehzahl des schnellsten Lüfters"
        case .network: "Aktueller Down- und Upload"
        case .disk: "Belegter Platz auf dem Startvolume"
        case .battery: "Ladestand der Batterie"
        }
    }

    var tint: Color {
        switch self {
        case .cpu: Color(red: 0.36, green: 0.87, blue: 0.75)
        case .gpu: Color(red: 0.72, green: 0.58, blue: 1.00)
        case .ram: Color(red: 0.42, green: 0.73, blue: 1.00)
        case .pressure: Color(red: 1.00, green: 0.62, blue: 0.66)
        case .temperature: Color(red: 1.00, green: 0.64, blue: 0.32)
        case .fan: Color(red: 0.55, green: 0.86, blue: 0.98)
        case .network: Color(red: 0.45, green: 0.62, blue: 1.00)
        case .disk: Color(red: 0.78, green: 0.80, blue: 0.90)
        case .battery: Color(red: 0.44, green: 0.88, blue: 0.48)
        }
    }

    /// Nur diese Werte lassen sich auch in GB anzeigen.
    var supportsGigabytes: Bool { self == .ram || self == .disk }
    var supportsStyles: Bool { self != .network }
}

/// Wie angestrengt ein Wert ist. Bestimmt Farbe und Gesichtsausdruck.
enum Mood: Int, Codable, Comparable {
    case asleep, happy, busy, stressed
    static func < (a: Mood, b: Mood) -> Bool { a.rawValue < b.rawValue }

    var warning: Color? {
        switch self {
        case .asleep, .happy: nil
        case .busy: Color(red: 1.0, green: 0.72, blue: 0.25)
        case .stressed: Color(red: 1.0, green: 0.38, blue: 0.36)
        }
    }
}

struct Reading: Equatable {
    var fraction: Double = 0        // 0…1 für Ring, Balken und Verlauf
    var text = "–"
    var unit = ""
    var gigabytes: String? = nil
    var second: String? = nil       // Upload beim Netzwerk
    var detail = "Wird gemessen …"
    var mood: Mood = .happy
    var available = true
}
