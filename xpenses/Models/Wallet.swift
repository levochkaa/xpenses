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
    let id = UUID()
    var name: String = ""
    var currency: Currency = Currency.usd
    var balance: Double = 0
    var isDefault: Bool = false
    var icon: WalletIcon?
    var order: Int = 0
    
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
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
        || currency.name.lowercased().contains(query)
        || currency.shortCode.contains(query)
        || icon?.name.contains(query) ?? false
        || icon?.image.contains(query) ?? false
    }
}
