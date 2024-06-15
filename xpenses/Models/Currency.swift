// Currency.swift

import SwiftUI

enum Currency: String, Identifiable, CaseIterable, Codable {
    case usd, rub, kgs, `try`
    
    var id: String { rawValue }
    var name: String { rawValue }
    var code: String {
        switch self {
        case .usd: "USD"
        case .rub: "RUB"
        case .kgs: "KGS"
        case .try: "TRY"
        }
    }
    var shortCode: String {
        switch self {
        case .usd: "$"
        case .rub: "₽"
        case .kgs: "c"
        case .try: "₺"
        }
    }
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
        || shortCode.contains(query)
    }
}
