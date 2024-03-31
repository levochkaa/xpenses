// WalletTransaction.swift

import SwiftUI
import SwiftData

@Model final class WalletTransaction: Identifiable {
    @Attribute(.unique) let id = UUID()
    var timestamp: Date
    var comment: String
    var category: Category.ID?
    var wallet: Wallet.ID? // making non-optional crashes preview for some reason
    var amount: Double
    var type: TransactionType
    
    var rawDate: Date { calendar.startOfDay(for: timestamp) }
    var rawAmount: Double { type == .income ? amount : -amount }
    func displayAmount(code: String) -> String {
        var string = type == .income ? "+" : ""
        string.append(NumberFormatter.transaction.string(from: .init(value: rawAmount)) ?? "")
        string.append(" ")
        string.append(code)
        return string
    }
    
    init(
        timestamp: Date,
        comment: String,
        category: Category.ID?,
        wallet: Wallet.ID,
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
