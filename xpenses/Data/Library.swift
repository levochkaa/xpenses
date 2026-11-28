// Library.swift

import SwiftData
import SwiftUI

// MARK: - Library

/// Everything the screens show, built by `MainView` from its queries. Amounts in the general currency
/// use the cached exchange rates.
///
/// `MainView` builds a new one on every change of its queries, and every screen reads it many times a frame, so
/// what it can work out once it keeps: the general currency, each wallet's rate, category names, and, worked out on
/// first use, the transactions' dates and day groups. A SwiftData property read is far slower than a dictionary
/// lookup, and the general currency alone used to cost a pass over every currency on each amount.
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

    /// The transactions of one day, newest first, with their net in the general currency.
    struct Day: Identifiable {
        let date: Date
        var transactions: [WalletTransaction]
        var net: Double

        var id: Date { date }
    }

    // MARK: - Days and search

    /// What filters and day groups need of a transaction, read once: each SwiftData read costs more than the
    /// filter it feeds.
    struct Entry {
        let day: Date
        /// In the general currency: expenses negative, income positive, transfers zero.
        let net: Double
        let type: TransactionType
        let walletID: Wallet.ID
        let transferWalletID: Wallet.ID?
    }

    private(set) var wallets = [Wallet]()
    private(set) var categories = [Category]()
    /// Newest first, as the queries sort them.
    private(set) var transactions = [WalletTransaction]()
    private(set) var currencies = [DynamicCurrency]()
    private(set) var icons = [DynamicWalletIcon]()
    private(set) var rates = [String: Double]()
    /// Archived wallets: still in `wallets`, so their history and balances count, but not offered for new entries.
    private(set) var archived = Set<Wallet.ID>()
    /// Subcategory → parent (`Subcategories`). A link to a missing category is ignored.
    private(set) var parents = [Category.ID: Category.ID]()
    /// Category → `CategorySymbol` raw value (`CategorySymbols`), for icons the record can't store.
    private(set) var symbols = [Category.ID: String]()

    private(set) var general = General(code: "USD", symbol: "$", name: "US Dollar")

    private var walletByID = [Wallet.ID: Wallet]()
    private var categoryByID = [Category.ID: Category]()
    private var currencyByID = [DynamicCurrency.ID: DynamicCurrency]()
    private var iconByID = [DynamicWalletIcon.ID: DynamicWalletIcon]()
    /// The currency code each wallet shows, and what one unit of the general currency is in it. A wallet in the
    /// general currency has 1; one without a known rate has none.
    private var walletCodes = [Wallet.ID: String]()
    private var walletRates = [Wallet.ID: Double]()
    private var walletNames = [Wallet.ID: String]()
    private var categoryNames = [Category.ID: String]()
    private let cache = Cache()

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

    /// One per transaction, in `transactions` order.
    var entries: [Entry] {
        if let entries = cache.entries { return entries }
        let entries = transactions.map { transaction in
            Entry(
                day: calendar.startOfDay(for: transaction.timestamp),
                net: signedGeneral(transaction),
                type: transaction.type,
                walletID: transaction.walletID,
                transferWalletID: transaction.transferWalletID,
            )
        }
        cache.entries = entries
        return entries
    }

    /// Every transaction grouped by day, newest first.
    var days: [Day] {
        if let days = cache.days { return days }
        let days = days { _, _ in true }
        cache.days = days
        return days
    }

    /// What a search matches each transaction by, lowercased, in `transactions` order: the note, the title, the
    /// wallet and the amount.
    var searchTexts: [String] {
        if let texts = cache.searchTexts { return texts }
        let texts = transactions.map { transaction in
            [
                transaction.comment,
                title(transaction),
                name(of: wallet(transaction.walletID)) ?? "",
                Self.plain(transaction.amount),
            ]
                .joined(separator: "\n")
                .lowercased()
        }
        cache.searchTexts = texts
        return texts
    }

    /// How many transactions of the last 90 days went to each top-level category, for the editor's order.
    var recentCategoryUses: [Category.ID: Int] {
        if let uses = cache.recentCategoryUses { return uses }
        var uses = [Category.ID: Int]()
        let now = Date.now
        for transaction in transactions(in: DateInterval(start: now.addingTimeInterval(-90 * 86400), end: now + 1)) {
            if let id = topID(transaction.categoryID) { uses[id, default: 0] += 1 }
        }
        cache.recentCategoryUses = uses
        return uses
    }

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
        general: General? = nil,
    ) {
        self.wallets = wallets
        self.categories = categories
        self.transactions = transactions
        self.currencies = currencies
        self.icons = icons
        self.rates = rates
        self.archived = archived
        self.symbols = symbols
        self.general = general ?? .resolve(currencies)
        self.walletByID = Dictionary(wallets.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.categoryByID = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.currencyByID = Dictionary(currencies.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.iconByID = Dictionary(icons.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let categoryByID = categoryByID
        self.parents = parents.filter { categoryByID[$0.key] != nil && categoryByID[$0.value] != nil }

        let generalCode = self.general.code.lowercased()
        for wallet in walletByID.values {
            let code = currencyByID[wallet.currencyID]?.currencyCode ?? self.general.code
            walletCodes[wallet.id] = code
            walletNames[wallet.id] = wallet.name.localized
            let lowered = code.lowercased()
            if lowered == generalCode {
                walletRates[wallet.id] = 1
            } else if let rate = rates[lowered], rate > 0 {
                walletRates[wallet.id] = rate
            }
        }
        for category in categoryByID.values {
            let name = category.name.localized
            categoryNames[category.id] =
                if let parent = self.parents[category.id].flatMap({ categoryByID[$0] }) {
                    "\(parent.name.localized) · \(name)"
                } else {
                    name
                }
        }
    }

    /// Fetches everything directly, for intents and the widget snapshot, which run outside views. `since` leaves
    /// out older transactions, except that the five latest always come.
    @MainActor static func fetch(context: ModelContext? = nil, since: Date? = nil) -> Library {
        let context = context ?? Persistence.context
        let wallets = (try? context.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.order)]))) ?? []
        let categories = (try? context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.order)]))) ?? []
        let newestFirst = [SortDescriptor(\WalletTransaction.timestamp, order: .reverse)]
        var transactions: [WalletTransaction]
        if let since {
            let descriptor = FetchDescriptor<WalletTransaction>(
                predicate: #Predicate { $0.timestamp >= since },
                sortBy: newestFirst,
            )
            transactions = (try? context.fetch(descriptor)) ?? []
            if transactions.count < 5 {
                // The newest five include everything since then.
                var latest = FetchDescriptor<WalletTransaction>(sortBy: newestFirst)
                latest.fetchLimit = 5
                transactions = (try? context.fetch(latest)) ?? transactions
            }
        } else {
            transactions = (try? context.fetch(FetchDescriptor<WalletTransaction>(sortBy: newestFirst))) ?? []
        }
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
            general: general,
        )
    }

    /// The wallet new transactions go to, without fetching every transaction as `fetch()` does.
    @MainActor static func defaultWalletID(context: ModelContext? = nil) -> Wallet.ID? {
        let context = context ?? Persistence.context
        let wallets = (try? context.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.order)]))) ?? []
        let archived = WalletArchive.stored
        let active = wallets.filter { !archived.contains($0.id) }
        if let wallet = active.first(where: \.isDefault) { return wallet.id }
        var latest = FetchDescriptor<WalletTransaction>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        latest.fetchLimit = 1
        if let walletID = (try? context.fetch(latest))?.first?.walletID,
           active.contains(where: { $0.id == walletID }) { return walletID }
        return active.first?.id ?? wallets.first?.id
    }

    /// The first index whose date is before `date`, in dates sorted newest first.
    private static func firstIndex(in dates: [Date], before date: Date) -> Int {
        var low = 0
        var high = dates.count
        while low < high {
            let middle = (low + high) / 2
            if dates[middle] < date { high = middle } else { low = middle + 1 }
        }
        return low
    }

    /// "4.5", "1200": as `TransactionEditor.plain` writes amounts, without a number formatter per transaction.
    private static func plain(_ value: Double) -> String {
        var text = String(format: "%.6f", value)
        while text.hasSuffix("0") {
            text.removeLast()
        }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    // MARK: - Lookups

    func wallet(_ id: Wallet.ID?) -> Wallet? { id.flatMap { walletByID[$0] } }
    func category(_ id: Category.ID?) -> Category? { id.flatMap { categoryByID[$0] } }
    func currency(of wallet: Wallet?) -> DynamicCurrency? { wallet.flatMap { currencyByID[$0.currencyID] } }
    func icon(of wallet: Wallet?) -> DynamicWalletIcon? { wallet?.iconID.flatMap { iconByID[$0] } }
    func symbol(of category: Category) -> CategorySymbol { .of(category.icon, saved: symbols[category.id]) }

    func code(of wallet: Wallet?) -> String {
        guard let wallet else { return general.code }
        return walletCodes[wallet.id] ?? currency(of: wallet)?.currencyCode ?? general.code
    }

    /// The wallet's name as shown.
    func name(of wallet: Wallet?) -> String? {
        guard let wallet else { return nil }
        return walletNames[wallet.id] ?? wallet.name.localized
    }

    func parent(of id: Category.ID?) -> Category? { id.flatMap { parents[$0] }.flatMap { categoryByID[$0] } }

    func subcategories(of id: Category.ID?) -> [Category] {
        guard let id else { return [] }
        return categories.filter { parents[$0.id] == id }
    }

    /// The top-level category a transaction counts toward: a subcategory's parent, else the category itself.
    func topID(_ id: Category.ID?) -> Category.ID? { id.flatMap { parents[$0] } ?? id }

    /// "Eating out · Coffee" for a subcategory, the name for a top-level category.
    func categoryName(_ id: Category.ID?) -> String? {
        id.flatMap { categoryNames[$0] }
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
        guard let wallet else { return amount }
        if let rate = walletRates[wallet.id] { return amount / rate }
        if walletCodes[wallet.id] != nil { return nil }
        return toGeneral(amount, code: code(of: wallet))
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

    /// From `interval.start` up to but not including `interval.end`, newest first.
    func transactions(in interval: DateInterval) -> [WalletTransaction] {
        guard let timestamps = cache.timestamps(of: transactions) else {
            return transactions.filter { interval.contains($0.timestamp) && $0.timestamp < interval.end }
        }
        // Newest first: the range starts at the first one before the end and stops at the first one before the start.
        let lower = Self.firstIndex(in: timestamps, before: interval.end)
        let upper = Self.firstIndex(in: timestamps, before: interval.start)
        return lower < upper ? Array(transactions[lower..<upper]) : []
    }

    /// The transactions `include` keeps, given each one's index in `transactions` and its entry, grouped by day:
    /// newest day first, in their order within a day.
    func days(where include: (Int, Entry) -> Bool) -> [Day] {
        let entries = entries
        var days = [Day]()
        var indexByDate = [Date: Int]()
        var lastDate: Date?
        var lastIndex = 0
        for (offset, entry) in entries.enumerated() where include(offset, entry) {
            let index: Int
            if entry.day == lastDate {
                index = lastIndex
            } else if let existing = indexByDate[entry.day] {
                index = existing
            } else {
                index = days.count
                indexByDate[entry.day] = index
                days.append(Day(date: entry.day, transactions: [], net: 0))
            }
            days[index].transactions.append(transactions[offset])
            days[index].net += entry.net
            lastDate = entry.day
            lastIndex = index
        }
        return days.sorted { $0.date > $1.date }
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
            let from = name(of: wallet(transaction.walletID)) ?? String(localized: "No wallet")
            let to = name(of: wallet(transaction.transferWalletID)) ?? String(localized: "No wallet")
            return "\(from) → \(to)"
        case .expense,
             .income:
            return categoryName(transaction.categoryID) ?? String(localized: "No category")
        }
    }
}

// MARK: - Cache

/// What a `Library` works out from its transactions on first use. Shared by its copies, which all hold the same
/// transactions.
private final class Cache {
    var entries: [Library.Entry]?
    var days: [Library.Day]?
    var searchTexts: [String]?
    var recentCategoryUses: [Category.ID: Int]?

    /// Nil until read; then the dates, or empty when the transactions are not newest first.
    private var dates: [Date]?
    private var sorted = false

    /// The transactions' dates when they are newest first, for binary search; nil when they are not.
    func timestamps(of transactions: [WalletTransaction]) -> [Date]? {
        if dates == nil {
            let all = transactions.map(\.timestamp)
            sorted = zip(all, all.dropFirst()).allSatisfy { $0 >= $1 }
            dates = all
        }
        return sorted ? dates : nil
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
