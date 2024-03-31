// Wallet.swift

import SwiftUI
import SwiftData

@Model final class Wallet: Identifiable {
    @Attribute(.unique) let id = UUID()
    var name: String
    var currency: Currency
    var balance: Double
    var isDefault: Bool
    var icon: WalletIcon?
    
    init(name: String, currency: Currency, balance: Double, isDefault: Bool, icon: WalletIcon?) {
        self.name = name
        self.currency = currency
        self.balance = balance
        self.isDefault = isDefault
        self.icon = icon
    }
}

extension Wallet {
    var displayBalance: String {
        NumberFormatter.transaction.string(from: balance, code: currency.shortCode)
    }
}
