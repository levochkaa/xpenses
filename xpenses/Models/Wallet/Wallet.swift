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
    
    func filtered(query: String, currency: DynamicCurrency?, icon: DynamicWalletIcon?) -> Bool {
        name.localized.lowercased().contains(query)
        || currency?.filtered(query: query) ?? false
        || icon?.filtered(query: query) ?? false
    }
}

@Model final class Wallet1: Identifiable, DataModel {
    var id: UUID = UUID()
    var name: String = ""
    /// @available(*, deprecated, renamed: "currencyID", message: "Dynamic currency is now used")
    var currency: Currency = Currency.usd
    var currencyID: DynamicCurrency.ID = "usd"
    var balance: Double = 0
    var isDefault: Bool = false
    /// @available(*, deprecated, renamed: "iconID", message: "Dynamic wallet icon is now used")
    var icon: WalletIcon?
    var iconID: DynamicWalletIcon.ID?
    var order: Int = 0
    
    init(
        id: String = UUID().uuidString,
        name: String,
        currencyID: DynamicCurrency.ID,
        balance: Double,
        isDefault: Bool,
        iconID: DynamicWalletIcon.ID?,
        order: Int = 0
    ) {
        self.id = UUID(uuidString: id) ?? UUID()
        self.name = name
        self.currencyID = currencyID
        self.balance = balance
        self.isDefault = isDefault
        self.iconID = iconID
        self.order = order
    }
}

extension [Wallet] {
    static var `default`: [Wallet] {
        [
            .init(
                id: "00000000-0000-0000-0000-000000000000",
                name: "Bank account",
                currencyID: "usd",
                balance: 5000,
                isDefault: true,
                iconID: "telegram",
                order: 0
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000001",
                name: "Crypto wallet",
                currencyID: "usdt",
                balance: 2000,
                isDefault: false,
                iconID: "trust",
                order: 1
            )
        ]
    }
}
