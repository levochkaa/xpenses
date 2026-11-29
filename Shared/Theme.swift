// Theme.swift

import SwiftUI

extension Color {
    init(hex: Int, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity,
        )
    }

    /// Ink: the brand color (DESIGN.md). Lighter in dark mode to keep contrast on near-black.
    static let brand = Color(light: 0x3B2FE0, dark: 0x8A80FF)
    /// Highlighter: the one accent, only where money is being written down now.
    static let highlight = Color(hex: 0xC6F23E)
    /// Ink for large filled surfaces with white text, the same in both themes (white on it: 7.87:1).
    static let brandFill = Color(hex: 0x3B2FE0)
    /// Ink on highlighter and on light surfaces in both themes.
    static let ink = Color(hex: 0x1B1464)
    static let brandPurple = Color(hex: 0x8B5CF6)
    static let brandPink = Color(hex: 0xEC4899)
    static let brandOrange = Color(hex: 0xF59E0B)
    static let income = Color(light: 0x0A7F4B, dark: 0x2ED18A)
    static let expense = Color(.systemRed)

    init(light: Int, dark: Int) {
        self.init(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1,
            )
        })
    }
}

// MARK: - Money

enum Money {
    private static let isoCodes = Set(Locale.commonISOCurrencyCodes.map { $0.uppercased() })
    private static let fractionDigits = NSCache<NSString, NSNumber>()
    private static let narrow = NSCache<NSString, NSNumber>()

    /// Formats `amount` in a currency. ISO currencies use the locale's currency style ("$4.50", "1 200 ₽"), with
    /// the currency's own sign where the locale writes its code: "₽1,200" and "₾40" in English. Dollars other than
    /// the US one keep their letters ("CA$5"). Crypto and custom currencies get the number and their code
    /// ("0.25 BTC"): their symbols, like "$" for USDT, are ambiguous. Whole amounts have no fraction ("$5").
    static func format(
        _ amount: Double,
        code: String,
        symbol _: String? = nil,
        sign: Bool = false,
        compact: Bool = false,
    ) -> String {
        let upper = code.uppercased()
        let whole = abs(amount.rounded() - amount) < 0.005
        let digits = compact || whole || abs(amount) >= 10000 ? 0 : min(2, fractionDigits(upper))
        var text: String
        if isoCodes.contains(upper) {
            text = amount.formatted(
                .currency(code: upper)
                    .presentation(usesNarrowSymbol(upper) ? .narrow : .standard)
                    .precision(.fractionLength(digits))
                    .notation(compact && abs(amount) >= 10000 ? .compactName : .automatic),
            )
        } else {
            let number = amount.formatted(
                .number
                    .precision(.fractionLength(0...(compact ? 0 : 8)))
                    .notation(compact && abs(amount) >= 10000 ? .compactName : .automatic),
            )
            text = "\(number) \(upper)"
        }
        if sign, amount > 0 { text = "+" + text }
        return text
    }

    /// True when the locale writes the currency's code and the currency has a sign of its own that no dollar
    /// shares: ₽, ₾, ₺, ₸, zł.
    static func usesNarrowSymbol(_ code: String) -> Bool {
        if let cached = narrow.object(forKey: code as NSString) { return cached.boolValue }
        let standard = 1.0.formatted(.currency(code: code).presentation(.standard))
        let short = 1.0.formatted(.currency(code: code).presentation(.narrow))
        let result = standard.contains(code) && !short.contains(code) && !short.contains("$")
        narrow.setObject(result as NSNumber, forKey: code as NSString)
        return result
    }

    /// The fraction digits a currency is shown with: none for yen, won or forint.
    private static func fractionDigits(_ code: String) -> Int {
        if let cached = fractionDigits.object(forKey: code as NSString) { return cached.intValue }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        fractionDigits.setObject(formatter.maximumFractionDigits as NSNumber, forKey: code as NSString)
        return formatter.maximumFractionDigits
    }
}
