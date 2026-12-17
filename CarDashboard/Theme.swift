import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Theme {
    static let background = Color(hex: 0x0D0F11)
    static let text = Color(hex: 0xF1EBDD)
    static let muted = Color(hex: 0x9A968B)
    static let track = Color(hex: 0x1D2024)
    static let panel = Color(hex: 0x14181C)
    static let border = Color(hex: 0x2A2E33)
    static let majorTick = Color(hex: 0x8A867B)
    static let minorTick = Color(hex: 0x4A4840)
    static let accent = Color(hex: 0xFFA41B)
    static let danger = Color(hex: 0xFF5A4A)
    static let warning = Color(hex: 0xF2C14E)
}

enum AppFont {
    /// Big Shoulders Display: large numerals (speed, clock, limit).
    static func display(_ size: CGFloat, heavy: Bool = false) -> Font {
        .custom(heavy ? "BigShouldersDisplay-ExtraBold" : "BigShouldersDisplay-SemiBold", fixedSize: size)
    }

    /// Barlow Semi Condensed: labels and secondary values.
    static func body(_ size: CGFloat, semibold: Bool = false) -> Font {
        .custom(semibold ? "BarlowSemiCondensed-SemiBold" : "BarlowSemiCondensed-Medium", fixedSize: size)
    }
}

enum Format {
    static let locale = Locale(identifier: "es_ES")

    static func decimal(_ value: Double, digits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).locale(locale))
    }

    static func integer(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)).grouping(.never).locale(locale))
    }

    static func signedDecimal(_ value: Double, digits: Int) -> String {
        let rounded = (value * pow(10, Double(digits))).rounded() / pow(10, Double(digits))
        let body = decimal(abs(rounded), digits: digits)
        if rounded > 0 { return "+" + body }
        if rounded < 0 { return "−" + body }
        return body
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "HH:mm"
        return f
    }()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "EEE d MMM"
        return f
    }()

    static func time(_ date: Date) -> String { timeFormatter.string(from: date) }

    static func date(_ date: Date) -> String {
        dateFormatter.string(from: date).replacingOccurrences(of: ".", with: "").lowercased()
    }

    static func cardinal(_ degrees: Double) -> String {
        let names = ["Norte", "Nordeste", "Este", "Sudeste", "Sur", "Suroeste", "Oeste", "Noroeste"]
        let index = Int(((degrees.truncatingRemainder(dividingBy: 360) + 360 + 22.5) / 45).rounded(.down)) % 8
        return names[index]
    }

    static func degrees(_ degrees: Double) -> String {
        let value = Int(degrees.rounded()) % 360
        return String(format: "%03d°", value)
    }
}
