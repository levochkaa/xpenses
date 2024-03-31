// xpensesApp.swift

import SwiftUI
import SwiftData

let topPaddingListConstant: CGFloat = -26
let models: [any PersistentModel.Type] = [Wallet.self, Category.self, SchemaV1.WalletTransaction.self, SchemaV2.WalletTransactionV2.self]
let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
let calendar: Calendar = .current

@main
struct xpensesApp: App {
    var sharedModelContainer: ModelContainer = {
        do {
            return try ModelContainer(
                for: Schema(models),
                configurations: ModelConfiguration(
                    isStoredInMemoryOnly: false,
                    allowsSave: true,
                    groupContainer: .automatic,
                    cloudKitDatabase: .none
                )
            )
        } catch {
            fatalError("\(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .onAppear {
                    try? migrateV1toV2()
                }
        }
        .modelContainer(sharedModelContainer)
    }
    
    @MainActor func migrateV1toV2() throws {
        let context = sharedModelContainer.mainContext
        let transactionsOld = try context.fetch(FetchDescriptor<SchemaV1.WalletTransaction>())
        guard !transactionsOld.isEmpty else { return }
        let wallets = try context.fetch(FetchDescriptor<Wallet>())
        let categories = try context.fetch(FetchDescriptor<Category>())
        for old in transactionsOld {
            if let wallet = wallets.first(where: { $0.id == old.wallet }), 
               let category = categories.first(where: { $0.id == old.category }) {
                let new = SchemaV2.WalletTransactionV2(
                    timestamp: old.timestamp,
                    comment: old.comment,
                    category: category,
                    wallet: wallet,
                    amount: old.amount,
                    type: old.type
                )
                context.insert(new)
                context.delete(old)
            }
        }
        context.saveIfNeeded()
    }
}
