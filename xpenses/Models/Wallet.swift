// Wallet.swift

import SwiftUI
import SwiftData

typealias Wallet = Wallet1

extension Wallet {
    var displayBalance: String {
        NumberFormatter.transaction.string(from: balance, code: currency.shortCode)
    }
}

@Model final class Wallet1: Identifiable {
    @Attribute(.unique) let id = UUID()
    var name: String
    var currency: Currency
    var balance: Double
    var isDefault: Bool
    var icon: WalletIcon?
    var order: Int
    
    init(
        name: String,
        currency: Currency,
        balance: Double,
        isDefault: Bool,
        icon: WalletIcon?,
        order: Int = 0
    ) {
        self.name = name
        self.currency = currency
        self.balance = balance
        self.isDefault = isDefault
        self.icon = icon
        self.order = order
    }
}
