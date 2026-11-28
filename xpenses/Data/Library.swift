// Library.swift

import SwiftData
import SwiftUI

// MARK: - Library

/// Everything the screens show, built by `MainView` from its queries. Amounts in the general currency
/// use the cached exchange rates.
struct Library {
    // MARK: - General currency

    struct General: Equatable {
        var code: String
        var symbol: String?
        var name: String

        static func resolve(_ currencies: [DynamicCurrency]) -> General {
            if let currency = currencies.first(where: \.isGeneral) ?? currencies.first(where: { $0.id == "usd" }) {
                return General(code: currency.currencyCode, symbol: currency.symbol, name: currency.name)
            }
            return General(code: "USD", symbol: "$", name: "US Dollar")
        }
    }

    var wallets = [Wallet]()
    var categories = [Category]()
    var transactions = [WalletTransaction]()
    var currencies = [DynamicCurrency]()
    var icons = [DynamicWalletIcon]()
    var rates = [String: Double]()
    /// Archived wallets: still in `wallets`, so their history and balances count, but not offered for new entries.
    var archived = Set<Wallet.ID>()
    /// Subcategory → parent (`Subcategories`). A link to a missing category is ignored.
    var parents = [Category.ID: Category.ID]()
    /// Category → `CategorySymbol` raw value (`CategorySymbols`), for icons the record can't store.
    var symbols = [Category.ID: String]()

    private(set) var walletByID = [Wallet.ID: Wallet]()
    private(set) var categoryByID = [Category.ID: Category]()
    private(set) var currencyByID = [DynamicCurrency.ID: DynamicCurrency]()
    private(set) var iconByID = [DynamicWalletIcon.ID: DynamicWalletIcon]()

    var general: General { .resolve(currencies) }

    /// The wallets offered for new transactions and on the overview.
    var activeWallets: [Wallet] { wallets.filter { !archived.contains($0.id) } }

    var defaultWallet: Wallet? {
        activeWallets.first(where: \.isDefault)
            ?? transactions.first.flatMap { wallet($0.walletID) }.flatMap { archived.contains($0.id) ? nil : $0 }
            ?? activeWallets.first
            ?? wallets.first
    }

    var totalBalance: Double {
        wallets.reduce(0) { $0 + (toGeneral($1.balance, wallet: $1) ?? 0) }
    }

    // MARK: - Subcategories

    /// Categories that are not a subcategory of another, in their order.
    var topCategories: [Category] { categories.filter { parents[$0.id] == nil } }

    init() {}

    init(
        wallets: [Wallet],
        categories: [Category],
        transactions: [WalletTransaction],
        currencies: [DynamicCurrency],
        icons: [DynamicWalletIcon],
        rates: [String: Double],
        archived: Set<Wallet.ID> = [],
        parents: [Category.ID: Category.ID] = [:],
        symbols: [Category.ID: String] = [:],
    ) {
        self.wallets = wallets
        self.categories = categories
        self.transactions = transactions
        self.currencies = currencies
        self.icons = icons
        self.rates = rates
        self.archived = archived
        self.symbols = symbols
        self.walletByID = Dictionary(wallets.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.categoryByID = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.currencyByID = Dictionary(currencies.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.iconByID = Dictionary(icons.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let categoryByID = categoryByID
        self.parents = parents.filter { categoryByID[$0.key] != nil && categoryByID[$0.value] != nil }
    }

    /// Fetches everything directly, for intents and the widget snapshot, which run outside views.
    @MainActor static func fetch(context: ModelContext? = nil) -> Library {
        let context = context ?? Persistence.context
        let wallets = (try? context.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.order)]))) ?? []
        let categories = (try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.order)]))) ?? []
        let transactions = (try? context.fetch(FetchDescriptor<WalletTransaction>(sortBy: [SortDescriptor(
            \.timestamp,
            order: .reverse,
        )]))) ?? []
        let currencies = (try? context.fetch(FetchDescriptor<DynamicCurrency>())) ?? []
        let icons = (try? context.fetch(FetchDescriptor<DynamicWalletIcon>())) ?? []
        let general = General.resolve(currencies)
        return Library(
            wallets: wallets,
            categories: categories,
            transactions: transactions,
            currencies: currencies,
            icons: icons,
            rates: Rates.shared.rates(base: general.code),
            archived: WalletArchive.stored,
            parents: Subcategories.stored,
            symbols: CategorySymbols.stored,
        )
    }

    // MARK: - Lookups

    func wallet(_ id: Wallet.ID?) -> Wallet? { id.flatMap { walletByID[$0] } }
    func category(_ id: Category.ID?) -> Category? { id.flatMap { categoryByID[$0] } }
    func currency(of wallet: Wallet?) -> DynamicCurrency? { wallet.flatMap { currencyByID[$0.currencyID] } }
    func icon(of wallet: Wallet?) -> DynamicWalletIcon? { wallet?.iconID.flatMap { iconByID[$0] } }
    func symbol(of category: Category) -> CategorySymbol { .of(category.icon, saved: symbols[category.id]) }

    func code(of wallet: Wallet?) -> String { currency(of: wallet)?.currencyCode ?? general.code }

    func parent(of id: Category.ID?) -> Category? { id.flatMap { parents[$0] }.flatMap { categoryByID[$0] } }

    func subcategories(of id: Category.ID?) -> [Category] {
        guard let id else { return [] }
        return categories.filter { parents[$0.id] == id }
    }

    /// The top-level category a transaction counts toward: a subcategory's parent, else the category itself.
    func topID(_ id: Category.ID?) -> Category.ID? { id.flatMap { parents[$0] } ?? id }

    /// "Eating out · Coffee" for a subcategory, the name for a top-level category.
    func categoryName(_ id: Category.ID?) -> String? {
        guard let category = category(id) else { return nil }
        guard let parent = parent(of: id) else { return category.name.localized }
        return "\(parent.name.localized) · \(category.name.localized)"
    }

    /// "Eating out / Coffee" for a subcategory, as ZenMoney writes it, so an export imports back the same way.
    func categoryPath(_ id: Category.ID?) -> String {
        guard let category = category(id) else { return "" }
        guard let parent = parent(of: id) else { return category.name.localized }
        return "\(parent.name.localized) / \(category.name.localized)"
    }

    // MARK: - Conversion

    /// Converts an amount in `code` to the general currency. Nil when the rate is unknown.
    func toGeneral(_ amount: Double, code: String) -> Double? {
        let code = code.lowercased()
        if code == general.code.lowercased() { return amount }
        guard let rate = rates[code], rate > 0 else { return nil }
        return amount / rate
    }

    func toGeneral(_ amount: Double, wallet: Wallet?) -> Double? {
        toGeneral(amount, code: code(of: wallet))
    }

    /// Signed amount in the general currency: expenses negative, income positive, transfers zero.
    func signedGeneral(_ transaction: WalletTransaction) -> Double {
        guard transaction.type != .transfer else { return 0 }
        return toGeneral(transaction.rawAmount, wallet: wallet(transaction.walletID)) ?? 0
    }

    func spent(_ transactions: some Sequence<WalletTransaction>) -> Double {
        transactions.reduce(0) { sum, transaction in
            transaction.type == .expense
                ? sum + (toGeneral(transaction.amount, wallet: wallet(transaction.walletID)) ?? 0)
                : sum
        }
    }

    func earned(_ transactions: some Sequence<WalletTransaction>) -> Double {
        transactions.reduce(0) { sum, transaction in
            transaction.type == .income
                ? sum + (toGeneral(transaction.amount, wallet: wallet(transaction.walletID)) ?? 0)
                : sum
        }
    }

    func transactions(in interval: DateInterval) -> [WalletTransaction] {
        transactions.filter { interval.contains($0.timestamp) && $0.timestamp < interval.end }
    }

    // MARK: - Formatting

    func money(_ amount: Double, sign: Bool = false, compact: Bool = false) -> String {
        Money.format(amount, code: general.code, symbol: general.symbol, sign: sign, compact: compact)
    }

    func money(_ amount: Double, wallet: Wallet?, sign: Bool = false) -> String {
        let currency = currency(of: wallet)
        return Money.format(
            amount,
            code: currency?.currencyCode ?? general.code,
            symbol: currency?.symbol ?? general.symbol,
            sign: sign,
        )
    }

    /// "-$4.50", "+$1,200" in the transaction's wallet currency.
    func amountText(_ transaction: WalletTransaction) -> String {
        switch transaction.type {
        case .expense: money(-transaction.amount, wallet: wallet(transaction.walletID))
        case .income: money(transaction.amount, wallet: wallet(transaction.walletID), sign: true)
        case .transfer: money(transaction.amount, wallet: wallet(transaction.walletID))
        }
    }

    func title(_ transaction: WalletTransaction) -> String {
        switch transaction.type {
        case .transfer:
            let from = wallet(transaction.walletID)?.name.localized ?? String(localized: "No wallet")
            let to = wallet(transaction.transferWalletID)?.name.localized ?? String(localized: "No wallet")
            return "\(from) → \(to)"
        case .expense,
             .income:
            return categoryName(transaction.categoryID) ?? String(localized: "No category")
        }
    }
}

extension EnvironmentValues {
    @Entry var library = Library()
}

extension DateInterval {
    static func day(_ date: Date = .now) -> DateInterval {
        calendar.dateInterval(of: .day, for: date) ?? DateInterval(start: date, duration: 86400)
    }

    static func month(_ date: Date = .now) -> DateInterval {
        calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 86400 * 30)
    }

    static func week(_ date: Date = .now) -> DateInterval {
        calendar.dateInterval(of: .weekOfYear, for: date) ?? DateInterval(start: date, duration: 86400 * 7)
    }
}
