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
    
    init(
        timestamp: Date,
        comment: String,
        categoryID: String?,
        walletID: String,
        transferWalletID: Wallet.ID?,
        amount: Double,
        transferAmount: Double,
        type: TransactionType,
        example: Bool = false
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

extension [WalletTransaction] {
    static var example: [WalletTransaction] {
        [
            WalletTransaction(
                timestamp: .now,
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000000",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 450.0,
                transferAmount: 0,
                type: .income,
                example: true
            ),
            WalletTransaction(
                timestamp: .now,
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000004",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 35.6,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(1),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 14.6,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(3),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 67.5,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(3),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000005",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 79.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(3),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000001",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 12.8,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(4),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 13.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(4),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000000",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 900.0,
                transferAmount: 0,
                type: .income,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(5),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000002",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 95.6,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(5),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000002",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 540.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(6),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 9.66,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(8),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000001",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 12.7,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(8),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 24.95,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(8),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000005",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 34.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(9),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000004",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 82.64,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(10),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000007",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 15.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(10),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 11.45,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(12),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000006",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 39.99,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(12),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000000",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 1720.0,
                transferAmount: 0,
                type: .income,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(12),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 8.6,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(14),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 9.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(16),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000007",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 12.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(17),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 57.8,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(17),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000000",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 705.0,
                transferAmount: 0,
                type: .income,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(17),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000001",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 19.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(20),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 42.0,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(22),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 17.16,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(22),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000005",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 14.65,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
            WalletTransaction(
                timestamp: .now.decreasingDays(23),
                comment: "",
                categoryID: "00000000-0000-0000-0000-000000000003",
                walletID: "00000000-0000-0000-0000-000000000000",
                transferWalletID: nil,
                amount: 8.77,
                transferAmount: 0,
                type: .expense,
                example: true
            ),
        ]
    }
}
