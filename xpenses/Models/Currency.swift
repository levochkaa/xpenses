// Currency.swift

import SwiftUI

enum Currency: String, Identifiable, CaseIterable, Codable {
    case usd, rub, kgs
    
    var id: String { rawValue }
    var name: String { rawValue }
    var code: String {
        switch self {
        case .usd: "USD"
        case .rub: "RUB"
        case .kgs: "KGS"
        }
    }
    var shortCode: String {
        switch self {
        case .usd: "$"
        case .rub: "₽"
        case .kgs: "KGS"
        }
    }
}
