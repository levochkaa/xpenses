// SchemaV2.swift

import SwiftUI
import SwiftData

enum SchemaV2 {
    @Model final class WalletTransactionV2: Identifiable {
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
}
