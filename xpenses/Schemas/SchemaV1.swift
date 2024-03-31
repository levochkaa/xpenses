// SchemaV1.swift

import SwiftUI
import SwiftData

enum SchemaV1 {
    @Model final class WalletTransaction: Identifiable {
        @Attribute(.unique) let id = UUID()
        var timestamp: Date
        var comment: String
        var category: Category.ID?
        var wallet: Wallet.ID?
        var amount: Double
        var type: TransactionType
        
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
}
