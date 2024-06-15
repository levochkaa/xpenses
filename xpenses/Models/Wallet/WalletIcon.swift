// WalletIcon.swift

import SwiftUI

enum WalletIcon: String, Identifiable, CaseIterable, Codable {
    case tinkoff, bakai, binance, ozon, qiwi, trust, cryptobot, telegram, ininal, tonkeeper, sberbank
    
    var id: String { rawValue }
    var image: String { "walletIcons/\(rawValue)" }
    var name: String {
        switch self {
            case .tinkoff: "Tinkoff"
            case .bakai: "Bakai Bank"
            case .binance: "Binance"
            case .ozon: "Ozon Bank"
            case .qiwi: "Qiwi"
            case .trust: "Trust Wallet"
            case .cryptobot: "CryptoBot"
            case .telegram: "Telegram Wallet"
            case .ininal: "ininal"
            case .tonkeeper: "Tonkeeper"
            case .sberbank: "Sberbank"
        }
    }
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
    }
}
