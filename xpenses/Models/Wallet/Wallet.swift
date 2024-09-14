// Wallet.swift

import SwiftUI
import SwiftData

typealias Wallet = Wallet1

extension Wallet {
    func display(_ amount: Double = 0, code: String) -> String {
        NumberFormatter.transaction.string(
            from: balance + amount,
            code: code
        )
    }
    
    func filtered(query: String, currency: DynamicCurrency?) -> Bool {
        name.lowercased().contains(query)
        || currency?.filtered(query: query) ?? false
        || icon?.filtered(query: query) ?? false
    }
}

@Model final class Wallet1: Identifiable {
    let id = UUID()
    var name: String = ""
    @available(*, deprecated, renamed: "currencyID", message: "Dynamic currency is now used")
    var currency: Currency = Currency.usd
    var currencyID: DynamicCurrency.ID = "usd"
    var balance: Double = 0
    var isDefault: Bool = false
    var icon: WalletIcon?
    var order: Int = 0
    
    init(
        name: String,
        currencyID: DynamicCurrency.ID,
        balance: Double,
        isDefault: Bool,
        icon: WalletIcon?,
        order: Int = 0
    ) {
        self.name = name
        self.currencyID = currencyID
        self.balance = balance
        self.isDefault = isDefault
        self.icon = icon
        self.order = order
    }
}
