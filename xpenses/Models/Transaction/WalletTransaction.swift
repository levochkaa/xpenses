// WalletTransaction.swift

import SwiftUI
import SwiftData

typealias WalletTransaction = WalletTransaction1

extension WalletTransaction {
    var rawDate: Date { calendar.startOfDay(for: timestamp) }
    var month: Int { calendar.component(.month, from: timestamp) }
    var year: Int { calendar.component(.year, from: timestamp) }
    var rawAmount: Double { type == .expense ? -amount : amount }
    static func rawAmount(type: TransactionType, amount: Double) -> Double { type == .expense ? -amount : amount }
    
    func displayAmountUSD(rate: Double) -> String {
        "\(type == .income ? "+" : "-")\(NumberFormatter.transaction.string(from: amount / rate, code: "$"))"
    }
    func displayAmount(code: String) -> String {
        "\(type == .income ? "+" : "-")\(NumberFormatter.transaction.string(from: amount, code: code))"
    }
    
    func displayTransferAmount(code: String) -> String {
        guard let transferAmount else { return "..." }
        return "+\(NumberFormatter.transaction.string(from: transferAmount, code: code))"
    }
}

@Model final class WalletTransaction1: Identifiable, DataModel {
    var id = UUID()
    var timestamp: Date = Date.now
    var comment: String = ""
    var categoryID: Category.ID?
    var walletID: Wallet.ID = Wallet.ID()
    var transferWalletID: Wallet.ID?
    var amount: Double = 0
    var transferAmount: Double?
    var type: TransactionType = TransactionType.expense
    var example: Bool = false
    
    init(
        timestamp: Date,
        comment: String,
        categoryID: Category.ID?,
        walletID: Wallet.ID,
        transferWalletID: Wallet.ID?,
        amount: Double,
        transferAmount: Double,
        type: TransactionType,
        example: Bool = false
    ) {
        self.timestamp = timestamp
        self.comment = comment
        self.categoryID = categoryID
        self.walletID = walletID
        self.transferWalletID = transferWalletID
        self.amount = amount
        self.transferAmount = transferAmount
        self.type = type
        self.example = example
    }
}

extension [WalletTransaction] {
    static var example: [WalletTransaction] {
        []
    }
}
