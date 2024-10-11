// Currency.swift

import SwiftUI
import SwiftData

enum Currency: String, Codable {
    case usd, rub, `try`, gel, kgs, eur, czk
}

@Model final class DynamicCurrency: Identifiable, DataModel {
    var id: String = ""
    var name: String = ""
    var currencyCode: String = ""
    var symbol: String? = nil
    var abbreviation: String? = nil
    
    var shortCode: String {
        symbol ?? abbreviation ?? currencyCode
    }
    
    init(
        _ id: String = UUID().uuidString,
        name: String,
        currencyCode: String,
        symbol: String?,
        abbreviation: String?
    ) {
        self.id = id
        self.name = name
        self.currencyCode = currencyCode
        self.symbol = symbol
        self.abbreviation = abbreviation
    }
    
    static var usd: DynamicCurrency { .init("usd", name: "United States Dollar", currencyCode: "USD", symbol: "$", abbreviation: "US$") }
    static var rub: DynamicCurrency { .init("rub", name: "Russian Ruble", currencyCode: "RUB", symbol: "₽", abbreviation: "rub") }
    static var gel: DynamicCurrency { .init("gel", name: "Georgian Lari", currencyCode: "GEL", symbol: "₾", abbreviation: nil) }
    static var kgs: DynamicCurrency { .init("kgs", name: "Kyrgyzstan Som", currencyCode: "KGS", symbol: nil, abbreviation: "som") }
    static var `try`: DynamicCurrency { .init("try", name: "Turkish Lira", currencyCode: "TRY", symbol: "₺", abbreviation: "TL") }
    static var eur: DynamicCurrency { .init("eur", name: "Euro", currencyCode: "EUR", symbol: "€", abbreviation: nil) }
    static var czk: DynamicCurrency { .init("czk", name: "Czech Koruna", currencyCode: "CZK", symbol: "Kč", abbreviation: nil) }
    static var usdt: DynamicCurrency { .init("usdt", name: "Tether USDT", currencyCode: "USDT", symbol: "$", abbreviation: "$USDT") }
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
        || currencyCode.lowercased().contains(query)
        || symbol?.lowercased().contains(query) ?? false
        || abbreviation?.lowercased().contains(query) ?? false
    }
}

extension [DynamicCurrency] {
    static var `default`: [DynamicCurrency] {
        [.usd, .rub, .gel, .kgs, .try, .eur, .czk, .usdt]
    }
}
