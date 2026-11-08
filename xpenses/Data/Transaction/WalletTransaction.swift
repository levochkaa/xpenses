// WalletTransaction.swift

import SwiftData
import SwiftUI

typealias WalletTransaction = WalletTransaction1

extension WalletTransaction {
    var rawDate: Date { calendar.startOfDay(for: timestamp) }
    var month: Int { calendar.component(.month, from: timestamp) }
    var year: Int { calendar.component(.year, from: timestamp) }
    var rawAmount: Double { type == .expense ? -amount : amount }
    static func rawAmount(type: TransactionType, amount: Double) -> Double { type == .expense ? -amount : amount }

    /// False once the transaction is deleted. A view bound to it can be redrawn once more before its list drops
    /// it, and reading a deleted model's properties traps.
    var isAlive: Bool { !isDeleted && modelContext != nil }
}

// MARK: - WalletTransaction1

@Model final class WalletTransaction1: Identifiable, DataModel {
    var id = UUID()
    var timestamp = Date.now
    var comment = ""
    var categoryID: Category.ID?
    var walletID = Wallet.ID()
    var transferWalletID: Wallet.ID?
    var amount: Double = 0
    var transferAmount: Double?
    var type = TransactionType.expense
    var example = false
    
    init(
        timestamp: Date,
        comment: String,
        categoryID: Category.ID?,
        walletID: Wallet.ID,
        transferWalletID: Wallet.ID?,
        amount: Double,
        transferAmount: Double,
        type: TransactionType,
        example: Bool = false,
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
    
    init(
        timestamp: Date,
        comment: String,
        categoryID: String?,
        walletID: String,
        transferWalletID: Wallet.ID?,
        amount: Double,
        transferAmount: Double,
        type: TransactionType,
        example: Bool = false,
    ) {
        self.timestamp = timestamp
        self.comment = comment
        self.categoryID = UUID(uuidString: categoryID ?? "")
        self.walletID = UUID(uuidString: walletID) ?? UUID()
        self.transferWalletID = transferWalletID
        self.amount = amount
        self.transferAmount = transferAmount
        self.type = type
        self.example = example
    }
}
