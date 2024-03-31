// WalletTransaction.swift

import SwiftUI
import SwiftData

typealias WalletTransaction = SchemaV2.WalletTransactionV2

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
