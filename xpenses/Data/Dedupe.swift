// Dedupe.swift

import SwiftData

/// Removes copies of the built-in records that two devices created before iCloud synced them:
/// the default currencies, icons, categories and wallets have fixed IDs, so a second copy has the
/// same ID. Only clear copies go: a wallet copy is removed only while it is empty and keeps its
/// default name. Transactions are never touched.
@MainActor enum Dedupe {
    private static let defaultWalletNames: Set = ["Bank account", "Cash", "Crypto wallet", "Savings"]

    static func run(context: ModelContext? = nil) {
        let context = context ?? Persistence.context
        var changed = false

        let currencies = (try? context.fetch(FetchDescriptor<DynamicCurrency>())) ?? []
        for (_, group) in Dictionary(grouping: currencies, by: \.id) where group.count > 1 {
            let keep = group.first(where: \.isGeneral) ?? group[0]
            for extra in group where extra !== keep {
                context.delete(extra)
                changed = true
            }
        }

        let icons = (try? context.fetch(FetchDescriptor<DynamicWalletIcon>())) ?? []
        for (_, group) in Dictionary(grouping: icons, by: \.id) where group.count > 1 {
            let keep = group.first(where: { $0.imageData != nil }) ?? group[0]
            for extra in group where extra !== keep {
                context.delete(extra)
                changed = true
            }
        }

        let defaults = Dictionary([Category].default.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let categories = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        for (id, group) in Dictionary(grouping: categories, by: \.id) where group.count > 1 {
            // Prefer the copy the user edited.
            let pristine = defaults[id]
            let keep = group.first(where: { category in
                guard let pristine else { return false }
                return category.name != pristine.name || category.icon != pristine.icon
                    || category.colorComponents.hex != pristine.colorComponents.hex
            }) ?? group[0]
            for extra in group where extra !== keep {
                context.delete(extra)
                changed = true
            }
        }

        let wallets = (try? context.fetch(FetchDescriptor<Wallet>())) ?? []
        for (_, group) in Dictionary(grouping: wallets, by: \.id) where group.count > 1 {
            func isPristine(_ wallet: Wallet) -> Bool {
                wallet.balance == 0 && defaultWalletNames.contains(wallet.name) && wallet.iconID == nil
            }
            let keep = group.first(where: { !isPristine($0) }) ?? group[0]
            for extra in group where extra !== keep && isPristine(extra) {
                context.delete(extra)
                changed = true
            }
        }

        if changed { Ledger.commit(context) }
    }
}
