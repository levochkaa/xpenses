// WalletIcon.swift

import SwiftData
import SwiftUI

// MARK: - WalletIcon

enum WalletIcon: String, Codable {
    case tinkoff, bakai, binance, ozon, qiwi, trust, cryptobot, telegram, ininal, tonkeeper, sberbank
}

// MARK: - DynamicWalletIcon

@Model final class DynamicWalletIcon: Identifiable, DataModel {
    static var tinkoff: DynamicWalletIcon { .init(name: "Tinkoff", imageName: "tinkoff") }
    static var bakai: DynamicWalletIcon { .init(name: "Bakai Bank", imageName: "bakai") }
    static var binance: DynamicWalletIcon { .init(name: "Binance", imageName: "binance") }
    static var ozon: DynamicWalletIcon { .init(name: "Ozon Bank", imageName: "ozon") }
    static var qiwi: DynamicWalletIcon { .init(name: "Qiwi", imageName: "qiwi") }
    static var trust: DynamicWalletIcon { .init(name: "Trust Wallet", imageName: "trust") }
    static var cryptobot: DynamicWalletIcon { .init(name: "CryptoBot", imageName: "cryptobot") }
    static var telegram: DynamicWalletIcon { .init(name: "Telegram Wallet", imageName: "telegram") }
    static var ininal: DynamicWalletIcon { .init(name: "ininal", imageName: "ininal") }
    static var tonkeeper: DynamicWalletIcon { .init(name: "Tonkeeper", imageName: "tonkeeper") }
    static var sberbank: DynamicWalletIcon { .init(name: "Sberbank", imageName: "sberbank") }
    static var bybit: DynamicWalletIcon { .init(name: "Bybit", imageName: "bybit") }
    static var bog: DynamicWalletIcon { .init(name: "Bank of Georgia", imageName: "bog") }
    static var solo: DynamicWalletIcon { .init(name: "Solo", imageName: "solo") }
    
    var id = ""
    var name = ""
    var imageData: Data?
    var imageName: String?
    
    var image: Image {
        guard let imageData, let uiImage = UIImage(data: imageData) else {
            return Image(systemName: "exclamationmark.triangle")
        }
        return Image(uiImage: uiImage)
    }
    
    var optionalImage: Image? {
        guard let imageData, let uiImage = UIImage(data: imageData) else {
            return nil
        }
        return Image(uiImage: uiImage)
    }
    
    init(
        id: String = UUID().uuidString,
        name: String,
        imageData: Data,
    ) {
        self.id = id
        self.name = name
        self.imageData = imageData
    }
    
    init(
        name: String,
        imageName: String,
    ) {
        self.id = imageName
        self.name = name
        self.imageName = imageName
        self.imageData = UIImage(named: "walletIcons/\(imageName)")?.pngData()
    }

    func filtered(query: String) -> Bool {
        name.localized.lowercased().contains(query)
    }
}

extension [DynamicWalletIcon] {
    static var `default`: [DynamicWalletIcon] {
        [
            .tinkoff,
            .bakai,
            .binance,
            .ozon,
            .qiwi,
            .trust,
            .cryptobot,
            .telegram,
            .ininal,
            .tonkeeper,
            .sberbank,
            .bybit,
            .bog,
            .solo,
        ]
    }
}
