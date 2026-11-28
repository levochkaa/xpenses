// Ledger.swift

import SwiftData
import SwiftUI

// MARK: - TransactionDraft

/// A transaction before it is saved: from the editor, an intent or a parsed phrase.
struct TransactionDraft: Equatable {
    var type = TransactionType.expense
    var amount: Double = 0
    var transferAmount: Double?
    var walletID: Wallet.ID?
    var transferWalletID: Wallet.ID?
    var categoryID: Category.ID?
    var timestamp = Date.now
    var comment = ""

    var isValid: Bool {
        guard amount > 0, walletID != nil else { return false }
        if type == .transfer {
            return transferWalletID != nil && transferWalletID != walletID && (transferAmount ?? 0) > 0
        }
        return true
    }

    init(
        type: TransactionType = .expense,
        amount: Double = 0,
        transferAmount: Double? = nil,
        walletID: Wallet.ID? = nil,
        transferWalletID: Wallet.ID? = nil,
        categoryID: Category.ID? = nil,
        timestamp: Date = .now,
        comment: String = "",
    ) {
        self.type = type
        self.amount = amount
        self.transferAmount = transferAmount
        self.walletID = walletID
        self.transferWalletID = transferWalletID
        self.categoryID = categoryID
        self.timestamp = timestamp
        self.comment = comment
    }

    init(_ transaction: WalletTransaction) {
        self.type = transaction.type
        self.amount = transaction.amount
        self.transferAmount = transaction.transferAmount
        self.walletID = transaction.walletID
        self.transferWalletID = transaction.transferWalletID
        self.categoryID = transaction.categoryID
        self.timestamp = transaction.timestamp
        self.comment = transaction.comment
    }
}

// MARK: - Ledger

/// The only place that changes wallet balances. A transaction moves money when it is added,
/// moves it back when it is deleted, and an edit is a delete plus an add.
@MainActor enum Ledger {
    @discardableResult static func add(_ draft: TransactionDraft, context: ModelContext? = nil) -> WalletTransaction? {
        let context = context ?? Persistence.context
        guard let walletID = draft.walletID else { return nil }
        let transaction = WalletTransaction(
            timestamp: draft.timestamp,
            comment: draft.comment,
            categoryID: draft.type == .transfer ? nil : draft.categoryID,
            walletID: walletID,
            transferWalletID: draft.type == .transfer ? draft.transferWalletID : nil,
            amount: draft.amount,
            transferAmount: draft.type == .transfer ? (draft.transferAmount ?? draft.amount) : 0,
            type: draft.type,
        )
        context.insert(transaction)
        move(transaction, direction: 1, context: context)
        commit(context)
        return transaction
    }

    static func update(_ transaction: WalletTransaction, with draft: TransactionDraft, context: ModelContext? = nil) {
        let context = context ?? Persistence.context
        guard let walletID = draft.walletID else { return }
        // An example never moved money, so an edited one only adds its new amount.
        if !transaction.example { move(transaction, direction: -1, context: context) }
        transaction.type = draft.type
        transaction.amount = draft.amount
        transaction.walletID = walletID
        transaction.timestamp = draft.timestamp
        transaction.comment = draft.comment
        transaction.categoryID = draft.type == .transfer ? nil : draft.categoryID
        transaction.transferWalletID = draft.type == .transfer ? draft.transferWalletID : nil
        transaction.transferAmount = draft.type == .transfer ? (draft.transferAmount ?? draft.amount) : 0
        transaction.example = false
        move(transaction, direction: 1, context: context)
        commit(context)
    }

    static func delete(_ transactions: [WalletTransaction], context: ModelContext? = nil) {
        let context = context ?? Persistence.context
        for transaction in transactions {
            // Example transactions never moved money, so deleting them must not either.
            if !transaction.example { move(transaction, direction: -1, context: context) }
            context.delete(transaction)
        }
        commit(context)
    }

    static func removeExamples(context: ModelContext? = nil) {
        let context = context ?? Persistence.context
        ExampleData.removeBalances(context: context)
        commit(context)
        // Deleted in a context of their own, the examples leave the main context together with its queries, as
        // a deletion synced from iCloud does. Deleted here, the views bound to them would redraw first and read
        // deleted models, which traps.
        let other = ModelContext(context.container)
        do {
            try other.delete(model: WalletTransaction.self, where: #Predicate { $0.example })
            try other.save()
        } catch {
            print("removeExamples: \(error)")
            DiagnosticsLog.shared.record("Removing examples failed: \(DiagnosticsLog.describe(error))")
        }
        UserDefaults.shared.set(false, forKey: "example")
        if context === Persistence.context { AppSync.refresh() }
    }

    static func delete(wallet: Wallet, context: ModelContext? = nil) {
        let context = context ?? Persistence.context
        context.delete(wallet)
        commit(context)
    }

    static func commit(_ context: ModelContext? = nil) {
        let context = context ?? Persistence.context
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("save: \(error)")
                DiagnosticsLog.shared.record("Save failed: \(DiagnosticsLog.describe(error))")
            }
        }
        // Tests pass their own in-memory context; only the app's store feeds widgets.
        if context === Persistence.context { AppSync.refresh() }
    }

    /// Applies (`direction` 1) or reverts (-1) a transaction's effect on its wallets.
    private static func move(_ transaction: WalletTransaction, direction: Double, context: ModelContext) {
        let from = wallet(transaction.walletID, context: context)
        switch transaction.type {
        case .expense:
            from?.balance -= direction * transaction.amount
        case .income:
            from?.balance += direction * transaction.amount
        case .transfer:
            from?.balance -= direction * transaction.amount
            if let id = transaction.transferWalletID {
                wallet(id, context: context)?.balance += direction * (transaction.transferAmount ?? transaction.amount)
            }
        }
    }

    private static func wallet(_ id: Wallet.ID, context: ModelContext) -> Wallet? {
        var descriptor = FetchDescriptor<Wallet>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }
}
