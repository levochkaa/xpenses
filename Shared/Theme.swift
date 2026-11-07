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

    /// Vivid indigo, the app's accent.
    static let brand = Color(hex: 0x5B4BFF)
    static let brandPurple = Color(hex: 0xA445FF)
    static let brandPink = Color(hex: 0xFF4F9A)
    static let brandOrange = Color(hex: 0xFF9F2E)
    static let income = Color(hex: 0x14C27A)
    static let expense = Color(hex: 0xFF5B6B)
}

// MARK: - Brand

enum Brand {
    static let gradient = LinearGradient(
        colors: [.brand, .brandPurple, .brandPink],
        startPoint: .topLeading,
        endPoint: .bottomTrailing,
    )

    static let mesh = MeshGradient(
        width: 3,
        height: 3,
        points: [
            [0, 0], [0.5, 0], [1, 0],
            [0, 0.5], [0.6, 0.45], [1, 0.5],
            [0, 1], [0.5, 1], [1, 1],
        ],
        colors: [
            Color(hex: 0x3D2BFF), Color(hex: 0x5B4BFF), Color(hex: 0x8A3DFF),
            Color(hex: 0x4F46E5), Color(hex: 0x9B4DFF), Color(hex: 0xE0479E),
            Color(hex: 0x7C3AED), Color(hex: 0xD946EF), Color(hex: 0xFF7A59),
        ],
    )
}

// MARK: - Money

enum Money {
    private static let isoCodes = Set(Locale.commonISOCurrencyCodes.map { $0.uppercased() })

    /// Formats `amount` in a currency. ISO currencies use the locale's currency style ("$4.50", "1 200 ₽"),
    /// crypto and custom ones get the number and their code ("0.25 BTC"): their symbols, like "$" for USDT, are
    /// ambiguous.
    static func format(
        _ amount: Double,
        code: String,
        symbol _: String? = nil,
        sign: Bool = false,
        compact: Bool = false,
    ) -> String {
        let upper = code.uppercased()
        let whole = abs(amount.rounded() - amount) < 0.005
        let digits = compact || whole || abs(amount) >= 10000 ? 0 : 2
        var text: String
        if isoCodes.contains(upper) {
            text = amount.formatted(
                .currency(code: upper)
                    .precision(.fractionLength(digits))
                    .notation(compact && abs(amount) >= 10000 ? .compactName : .automatic),
            )
        } else {
            let number = amount.formatted(
                .number
                    .precision(.fractionLength(0...(compact ? 0 : 6)))
                    .notation(compact && abs(amount) >= 10000 ? .compactName : .automatic),
            )
            text = "\(number) \(upper)"
        }
        if sign, amount > 0 { text = "+" + text }
        return text
    }
}
