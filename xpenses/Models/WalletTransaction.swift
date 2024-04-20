// WalletTransaction.swift

import SwiftUI
import SwiftData

typealias WalletTransaction = WalletTransaction1

extension WalletTransaction {
    var rawDate: Date { calendar.startOfDay(for: timestamp) }
    var rawAmount: Double { type == .income ? amount : -amount }
    func displayAmount(code: String) -> String {
        var string = type == .income ? "+" : ""
        string.append(NumberFormatter.transaction.string(from: rawAmount, code: code))
        return string
    }
}

@Model final class WalletTransaction1: Identifiable {
    let id = UUID()
    var timestamp: Date = Date.now
    var comment: String = ""
    var categoryID: Category.ID?
    var walletID: Wallet.ID = Wallet.ID()
    var amount: Double = 0
    var type: TransactionType = TransactionType.expense
    
    init(
        timestamp: Date,
        comment: String,
        categoryID: Category.ID?,
        walletID: Wallet.ID,
        amount: Double,
        type: TransactionType
    ) {
        self.timestamp = timestamp
        self.comment = comment
        self.categoryID = categoryID
        self.walletID = walletID
        self.amount = amount
        self.type = type
    }
}
