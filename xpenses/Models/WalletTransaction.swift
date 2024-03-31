// WalletTransaction.swift

import SwiftUI
import SwiftData

@Model final class WalletTransaction: Identifiable {
    @Attribute(.unique) let id = UUID()
    var timestamp: Date
    var comment: String
    var category: Category?
    var wallet: Wallet
    var amount: Double
    var type: TransactionType
    
    init(
        timestamp: Date,
        comment: String,
        category: Category?,
        wallet: Wallet,
        amount: Double,
        type: TransactionType
    ) {
        self.timestamp = timestamp
        self.comment = comment
        self.category = category
        self.wallet = wallet
        self.amount = amount
        self.type = type
    }
}

extension WalletTransaction {
    var rawDate: Date { calendar.startOfDay(for: timestamp) }
    var rawAmount: Double { type == .income ? amount : -amount }
    var displayAmount: String {
        var string = type == .income ? "+" : ""
        string.append(NumberFormatter.transaction.string(from: .init(value: rawAmount)) ?? "")
        string.append(" ")
        string.append(wallet.currency.code)
        return string
    }
}
