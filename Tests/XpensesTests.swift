// XpensesTests.swift

import CloudKit
import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import xpenses

// MARK: - CalculatorTests

struct CalculatorTests {
    @Test func evaluatesLeftToRightWithPrecedence() {
        #expect(Calculator.evaluate("12+3.5×2") == 19)
        #expect(Calculator.evaluate("10÷4") == 2.5)
        #expect(Calculator.evaluate("100−20−5") == 75)
        #expect(Calculator.evaluate("7+") == 7)
        #expect(Calculator.evaluate("") == 0)
        #expect(Calculator.evaluate("5÷0") == 0)
    }

    @Test func limitsInput() {
        #expect(Calculator.append(".", to: "") == "0.")
        #expect(Calculator.append(".", to: "1.5") == "1.5")
        #expect(Calculator.append("9", to: "1.55") == "1.55")
        #expect(Calculator.append("+", to: "") == "")
        #expect(Calculator.append("−", to: "4+") == "4−")
        #expect(Calculator.append("5", to: "0") == "5")
    }

    @Test func balanceKeepsSatoshis() {
        #expect(TransactionEditor.plain(0.12345678) == "0.123457")
        #expect(TransactionEditor.plain(0.12345678, digits: 8) == "0.12345678")
        #expect(Calculator.append("9", to: "0.1234567", decimals: 8) == "0.12345679")
        #expect(Calculator.append("9", to: "0.12345678", decimals: 8) == "0.12345678")
        #expect(Calculator.value("0.12345678") == 0.12345678)
    }
}

// MARK: - ParserTests

@MainActor struct ParserTests {
    private let library: Library

    init() {
        let wallet = Wallet(name: "Main", currencyID: "usd", balance: 0, isDefault: true, iconID: nil)
        let rubles = Wallet(name: "Cash", currencyID: "rub", balance: 0, isDefault: false, iconID: nil, order: 1)
        self.library = Library(
            wallets: [wallet, rubles],
            categories: [xpenses.Category].default,
            transactions: [],
            currencies: [.usd, .rub],
            icons: [],
            rates: [:],
        )
    }

    @Test func parsesEnglishPhrases() {
        let coffee = QuickEntryParser.heuristic("coffee 4.5", library: library)
        #expect(coffee?.amount == 4.5)
        #expect(coffee?.type == .expense)
        #expect(category(coffee) == "Eating out")
        #expect(coffee?.comment == "Coffee")

        let taxi = QuickEntryParser.heuristic("Uber 12,40$", library: library)
        #expect(taxi?.amount == 12.4)
        #expect(category(taxi) == "Transport")

        let salary = QuickEntryParser.heuristic("salary 3 200", library: library)
        #expect(salary?.type == .income)
        #expect(salary?.amount == 3200)
        #expect(category(salary) == "Salary")
    }

    @Test func parsesRussianPhrases() {
        let groceries = QuickEntryParser.heuristic("продукты 1 250 руб", library: library)
        #expect(groceries?.amount == 1250)
        #expect(category(groceries) == "Groceries")
        #expect(library.wallet(groceries?.walletID)?.name == "Cash")

        let thousand = QuickEntryParser.heuristic("такси 2к", library: library)
        #expect(thousand?.amount == 2000)
        #expect(category(thousand) == "Transport")
    }

    @Test func keepsWordsThatOnlyContainCurrencyNames() {
        let cotton = QuickEntryParser.heuristic("cotton shirt 20", library: library)
        #expect(library.wallet(cotton?.walletID)?.name == "Main")
        #expect(category(cotton) == "Clothes")
    }

    @Test func categoryNameIsNotANote() {
        let food = QuickEntryParser.heuristic("40 groceries", library: library)
        #expect(category(food) == "Groceries")
        #expect(food?.comment == "")

        let lunch = QuickEntryParser.heuristic("eating out 12 lunch with friends", library: library)
        #expect(category(lunch) == "Eating out")
        #expect(lunch?.comment == "Lunch with friends")
    }

    @Test func picksSubcategoryByNameAndForm() {
        let food = xpenses.Category(name: "еда", icon: .forkKnife, color: .pink, type: .expense)
        let groceries = xpenses.Category(name: "продукты", icon: .forkKnife, color: .pink, type: .expense)
        let delivery = xpenses.Category(name: "доставка", icon: .forkKnife, color: .pink, type: .expense)
        let library = Library(
            wallets: library.wallets,
            categories: [food, groceries, delivery],
            transactions: [],
            currencies: [.usd],
            icons: [],
            rates: [:],
            parents: [groceries.id: food.id, delivery.id: food.id],
        )
        let plain = QuickEntryParser.heuristic("40 еда", library: library)
        #expect(plain?.categoryID == food.id)
        #expect(plain?.comment == "")

        let sub = QuickEntryParser.heuristic("40 продуктов", library: library)
        #expect(sub?.categoryID == groceries.id)
        #expect(sub?.comment == "")

        let both = QuickEntryParser.heuristic("еда доставку 25 из Spar", library: library)
        #expect(both?.categoryID == delivery.id)
        #expect(both?.comment == "Из spar")
        #expect(library.topID(both?.categoryID) == food.id)
    }

    private func category(_ draft: TransactionDraft?) -> String? {
        library.category(draft?.categoryID)?.name
    }
}

// MARK: - CategorySymbolTests

struct CategorySymbolTests {
    @Test func everyStoredIconIsOffered() {
        for icon in CategoryIcon.allCases {
            #expect(icon.symbol.rawValue == icon.rawValue)
            #expect(icon.symbol.stored == icon)
        }
    }

    @Test func everySymbolExists() {
        for symbol in CategorySymbol.allCases {
            #expect(UIImage(systemName: symbol.filledImage) != nil, "\(symbol.filledImage)")
        }
    }

    /// The saved symbol shows only while the record keeps its fallback: an older version that picks another icon
    /// changes only the record.
    @Test func recordWinsOverAStaleSymbol() {
        #expect(CategorySymbol.of(.forkKnife, saved: "coffee") == .coffee)
        #expect(CategorySymbol.of(.basket, saved: "coffee") == .basket)
        #expect(CategorySymbol.of(.forkKnife, saved: "fromAFutureVersion") == .forkKnife)
        #expect(CategorySymbol.of(.forkKnife, saved: nil) == .forkKnife)
    }

    @Test func importGuessesNewerSymbols() {
        #expect(CategoryGuess.symbol(for: "Кофе", type: .expense) == .coffee)
        #expect(CategoryGuess.symbol(for: "Taxi", type: .expense) == .carSide)
        #expect(CategoryGuess.symbol(for: "Bank fees", type: .expense) == .bank)
        #expect(CategoryGuess.symbol(for: "Credit card", type: .expense) == .creditcard)
        #expect(CategoryGuess.symbol(for: "Билеты в кино", type: .expense) == .film)
        #expect(CategoryGuess.symbol(for: "Барбершоп", type: .expense) == .scissors)
        #expect(CategoryGuess.symbol(for: "Что-то", type: .income) == .banknote)
    }
}

// MARK: - SubcategoryTests

struct SubcategoryTests {
    @Test func takesTheNameOutOfANote() {
        #expect(Subcategories.remainder(of: "продукты", naming: "Продукты") == "")
        #expect(Subcategories.remainder(of: "продукты · Spar", naming: "продукты") == "Spar")
        #expect(Subcategories.remainder(of: "продукты на неделю", naming: "продукты") == nil)
        #expect(Subcategories.remainder(of: "доставка", naming: "продукты") == nil)
    }
}

// MARK: - LedgerTests

@MainActor struct LedgerTests {
    private let context: ModelContext
    private let card: Wallet
    private let cash: Wallet

    init() throws {
        let container = try ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        )
        self.context = ModelContext(container)
        self.card = Wallet(name: "Card", currencyID: "usd", balance: 100, isDefault: true, iconID: nil)
        self.cash = Wallet(name: "Cash", currencyID: "usd", balance: 10, isDefault: false, iconID: nil, order: 1)
        context.insert(card)
        context.insert(cash)
        try context.save()
    }

    @Test func expenseMovesMoneyAndDeleteReturnsIt() throws {
        let transaction = try #require(Ledger.add(
            TransactionDraft(type: .expense, amount: 30, walletID: card.id),
            context: context,
        ))
        #expect(card.balance == 70)
        Ledger.delete([transaction], context: context)
        #expect(card.balance == 100)
    }

    @Test func editRevertsTheOldEffect() throws {
        let transaction = try #require(Ledger.add(
            TransactionDraft(type: .expense, amount: 30, walletID: card.id),
            context: context,
        ))
        Ledger.update(
            transaction,
            with: TransactionDraft(type: .income, amount: 5, walletID: cash.id),
            context: context,
        )
        #expect(card.balance == 100)
        #expect(cash.balance == 15)
    }

    @Test func transferMovesBetweenWallets() throws {
        let draft = TransactionDraft(
            type: .transfer,
            amount: 40,
            transferAmount: 40,
            walletID: card.id,
            transferWalletID: cash.id,
        )
        let transaction = try #require(Ledger.add(draft, context: context))
        #expect(card.balance == 60)
        #expect(cash.balance == 50)
        Ledger.delete([transaction], context: context)
        #expect(card.balance == 100)
        #expect(cash.balance == 10)
    }

    @Test func examplesNeverMoveMoney() throws {
        let example = WalletTransaction(
            timestamp: .now, comment: "", categoryID: nil, walletID: card.id, transferWalletID: nil,
            amount: 50, transferAmount: 0, type: .expense, example: true,
        )
        context.insert(example)
        try context.save()
        Ledger.delete([example], context: context)
        #expect(card.balance == 100)
    }
}

// MARK: - MoneyTests

struct MoneyTests {
    @Test func formatsCryptoWithCode() {
        #expect(Money.format(0.25, code: "BTC").hasSuffix("BTC"))
        #expect(Money.format(0.12345678, code: "BTC").contains("0.12345678"))
        #expect(Money.format(1250, code: "usdt", symbol: nil).contains("USDT"))
    }

    @Test func dropsZeroFraction() {
        #expect(!Money.format(25, code: "USD").contains("."))
        #expect(Money.format(24.99, code: "USD").contains("24.99"))
    }

    @Test func usesTheCurrencySignWhereTheLocaleWritesTheCode() throws {
        // Under en_US, the format of the test host: RUB and GEL have no symbol of their own there.
        try #require(Locale.current.identifier.hasPrefix("en"))
        #expect(Money.usesNarrowSymbol("RUB"))
        #expect(Money.usesNarrowSymbol("GEL"))
        #expect(!Money.usesNarrowSymbol("CAD"))
        #expect(!Money.usesNarrowSymbol("USD"))
    }

    @Test func storePricesDropZeroFraction() throws {
        let dollars = Decimal.FormatStyle.Currency(code: "USD", locale: Locale(identifier: "en_US"))
        #expect(PaywallView.price(25, style: dollars) == "$25")
        #expect(PaywallView.price(0, style: dollars) == "$0")
        #expect(try PaywallView.price(#require(Decimal(string: "16.99")), style: dollars) == "$16.99")
        let rubles = Decimal.FormatStyle.Currency(code: "RUB", locale: Locale(identifier: "ru_RU"))
        #expect(PaywallView.price(3990, style: rubles) == "3\u{00A0}990\u{00A0}₽")
    }

    @Test func addsPlusOnlyWhenAsked() {
        #expect(Money.format(5, code: "USD", sign: true).hasPrefix("+"))
        #expect(!Money.format(5, code: "USD").hasPrefix("+"))
    }
}

// MARK: - DedupeTests

@MainActor struct DedupeTests {
    @Test func removesDefaultCopiesButKeepsUserData() throws {
        let container = try ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        )
        let context = ModelContext(container)
        let id = "00000000-0000-0000-0000-000000000000"
        let renamed = Wallet(id: id, name: "BoG", currencyID: "gel", balance: 300, isDefault: true, iconID: nil)
        let copy = Wallet(id: id, name: "Bank account", currencyID: "usd", balance: 0, isDefault: true, iconID: nil)
        context.insert(renamed)
        context.insert(copy)
        context.insert(DynamicCurrency.usd)
        context.insert(DynamicCurrency.usd)
        try context.save()

        Dedupe.run(context: context)

        let wallets = try context.fetch(FetchDescriptor<Wallet>())
        #expect(wallets.map(\.name) == ["BoG"])
        #expect(try context.fetchCount(FetchDescriptor<DynamicCurrency>()) == 1)
    }

    @Test func mergesUploadedCopiesAndAddsNewBuiltInIcons() throws {
        let container = try ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        )
        let context = ModelContext(container)
        let png = Data([1, 2, 3])
        let first = DynamicWalletIcon(name: "Lion", imageData: png)
        let second = DynamicWalletIcon(name: "Lion", imageData: png)
        let other = DynamicWalletIcon(name: "Cash", imageData: Data([4]))
        [first, second, other, .tinkoff].forEach(context.insert)
        let wallet = Wallet(name: "Solo", currencyID: "gel", balance: 0, isDefault: false, iconID: second.id)
        context.insert(wallet)
        try context.save()

        Dedupe.run(context: context)

        let icons = try context.fetch(FetchDescriptor<DynamicWalletIcon>())
        #expect(icons.filter { $0.imageData == png }.map(\.id) == [second.id])
        #expect(icons.contains { $0.id == other.id })
        #expect(Set(icons.map(\.id)).isSuperset(of: [DynamicWalletIcon].default.map(\.id)))
        #expect(wallet.iconID == second.id)
    }
}

// MARK: - OfferTests

struct OfferTests {
    @Test func crossedOutPriceEndsLikeRealPrices() throws {
        #expect(try Offer.original(of: #require(Decimal(string: "24.99"))) == #require(Decimal(string: "39.99")))
        #expect(Offer.original(of: 2490) == 3990)
        #expect(Offer.original(of: 249) == 399)
        #expect(Offer.original(of: 25) == 40)
    }
}

// MARK: - ExampleDataTests

@MainActor struct ExampleDataTests {
    @Test func amountsLookLikeLocalPrices() {
        #expect(ExampleData.money(4.5, k: 1) == 4.5)
        #expect(ExampleData.money(4.5, k: 0.9) == 4.05)
        #expect(ExampleData.money(4.5, k: 90) == 405)
        #expect(ExampleData.money(1450, k: 90) == 130_500)
        #expect(ExampleData.money(12.34, k: 15800) == 194_970)
    }
}

// MARK: - CSVImportTests

@MainActor struct CSVImportTests {
    static let zen = """
    \u{FEFF}date;categoryName;payee;comment;outcomeAccountName;outcome;outcomeCurrencyShortTitle;incomeAccountName;income;incomeCurrencyShortTitle;createdDate;changedDate;qrCode
    2026-11-08;"еда / ресторан";;;"Solo GEL";"49";GEL;"Solo GEL";"0";GEL;"2026-11-08 20:23:52";"2026-11-08 20:23:53";
    2026-11-07;"транспорт";"URENT";"на работу; утром";"Solo GEL";"5.5";GEL;"Solo GEL";"0";GEL;"2026-11-07 09:10:00";"";
    2026-11-01;"зп";;;"Solo USD";"0";USD;"Solo USD";"3000";USD;"2026-11-01 10:00:00";"";
    2026-10-31;;;;"Solo USD";"1000";USD;"Solo GEL";"2566";GEL;"2026-10-31 11:00:00";"";
    """

    @Test func readsZenMoney() throws {
        let file = try CSVImport.parse(Self.zen)
        #expect(file.rows.count == 4)
        #expect(file.rows[0].type == .expense)
        #expect(file.rows[0].category == "еда")
        #expect(file.rows[0].subcategory == "ресторан")
        #expect(file.rows[0].note == "")
        #expect(file.rows[1].note == "на работу; утром")
        #expect(file.rows[2].type == .income)
        #expect(file.rows[2].amount == 3000)
        #expect(file.rows[3].type == .transfer)
        #expect(file.rows[3].toWallet == "Solo GEL")
        #expect(file.rows[3].toAmount == 2566)
        #expect(file.wallets.map(\.name) == ["Solo GEL", "Solo USD"])
        #expect(file.wallets.map(\.currency) == ["gel", "usd"])
    }

    @Test func importsWithBalances() throws {
        let container = try ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        )
        let context = ModelContext(container)
        let summary = try CSVImport.parse(Self.zen).apply(replace: true, context: context)
        #expect(summary == CSVImport.Summary(transactions: 4, wallets: 2, categories: 4))
        let wallets = try context.fetch(FetchDescriptor<Wallet>())
        #expect(wallets.first { $0.name == "Solo GEL" }?.balance == 2566 - 49 - 5.5)
        #expect(wallets.first { $0.name == "Solo USD" }?.balance == 2000)
        #expect(try context.fetchCount(FetchDescriptor<WalletTransaction>()) == 4)
        #expect(try context.fetch(FetchDescriptor<xpenses.Category>())
            .first { $0.name == "транспорт" }?
            .icon == .carSide)
    }

    @Test func secondImportMovesNotesIntoSubcategories() throws {
        let container = try ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        )
        let context = ModelContext(container)
        try CSVImport.parse(Self.zen).apply(replace: true, context: context)
        // As the import before subcategories left it: the subcategory in the note, in the parent category.
        let food = try #require(try context.fetch(FetchDescriptor<xpenses.Category>()).first { $0.name == "еда" })
        let meal = try #require(try context.fetch(FetchDescriptor<WalletTransaction>()).first { $0.amount == 49 })
        meal.categoryID = food.id
        meal.comment = "ресторан"

        let summary = try CSVImport.parse(Self.zen).apply(replace: false, context: context)
        #expect(summary.transactions == 0)
        #expect(summary.updated == 1)
        #expect(try context.fetchCount(FetchDescriptor<WalletTransaction>()) == 4)
        #expect(meal.categoryID != food.id)
        #expect(meal.comment == "")

        // Update-only brings back nothing deleted since.
        let taxi = try #require(try context.fetch(FetchDescriptor<WalletTransaction>()).first { $0.amount == 5.5 })
        context.delete(taxi)
        let again = try CSVImport.parse(Self.zen).apply(replace: false, updateOnly: true, context: context)
        #expect(again.transactions == 0)
        #expect(try context.fetchCount(FetchDescriptor<WalletTransaction>()) == 3)
    }

    @Test func readsOwnExport() throws {
        let csv = """
        Date,Type,Amount,Currency,Category,Wallet,To wallet,To amount,Note
        2026-11-08T09:30:00Z,expense,4.5,USD,Coffee,Card,,,"latte, oat"
        2026-11-07,transfer,100,USD,,Card,Cash,100,
        """
        let file = try CSVImport.parse(csv)
        #expect(file.rows.count == 2)
        #expect(file.rows[0].note == "latte, oat")
        #expect(file.rows[1].type == .transfer)
        #expect(file.rows[1].toWallet == "Cash")
    }

    /// Balances typed into the wallet editor are not transactions; the wallet rows carry them, with the icons,
    /// the custom currency and the categories' colours.
    @Test func exportImportsBack() throws {
        func container() throws -> ModelContainer {
            try ModelContainer(
                for: Schema(Persistence.models),
                configurations: ModelConfiguration(
                    isStoredInMemoryOnly: true,
                    groupContainer: .none,
                    cloudKitDatabase: .none,
                ),
            )
        }
        let source = try ModelContext(container())
        let png = try #require(UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
            .image { context in
                UIColor.systemTeal.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
            }
            .pngData())
        let custom = DynamicWalletIcon(name: "Custom", imageData: png)
        let ozon = DynamicWalletIcon.ozon
        let points = DynamicCurrency("zzp", name: "Zoo points", currencyCode: "ZZP", symbol: "◎", abbreviation: nil)
        let rub = DynamicCurrency.rub
        let card = Wallet(
            name: "Озон-Банк",
            currencyID: "rub",
            balance: 13334,
            isDefault: false,
            iconID: ozon.id,
            order: 0,
        )
        let cash = Wallet(
            name: "Cash, home",
            currencyID: "rub",
            balance: 1000,
            isDefault: true,
            iconID: custom.id,
            order: 1,
        )
        let crypto = Wallet(name: "Phantom", currencyID: "zzp", balance: 2.5, isDefault: false, iconID: nil, order: 2)
        let food = Category(name: "ПиццаФабрика", icon: .forkKnife, color: Color(hex: 0xEF4444), type: .expense)
        let unused = Category(name: "Gifts", icon: .gift, color: Color(hex: 0x123456), type: .income)
        for model: any PersistentModel in [custom, ozon, points, rub, card, cash, crypto, food, unused] {
            source.insert(model)
        }
        source.insert(WalletTransaction(
            timestamp: .now,
            comment: "",
            categoryID: food.id,
            walletID: card.id,
            transferWalletID: nil,
            amount: 1010,
            transferAmount: 0,
            type: .expense,
        ))
        try source.save()

        let csv = CSVExport(
            library: Library.fetch(context: source),
            archived: [crypto.id],
            symbols: [food.id: CategorySymbol.coffee.rawValue],
        ).csv
        let file = try CSVImport.parse(csv)
        #expect(file.rows.count == 1)
        // A symbol beyond what the record stores travels in the file.
        #expect(file.categoryInfo.first { $0.name == "ПиццаФабрика" }?.icon == .coffee)

        let target = try ModelContext(container())
        let summary = file.apply(replace: true, context: target)
        #expect(summary.wallets == 3)
        #expect(summary.categories == 2)
        let wallets = try target.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.order)]))
        #expect(wallets.map(\.name) == ["Озон-Банк", "Cash, home", "Phantom"])
        #expect(wallets.map(\.balance) == [13334, 1000, 2.5])
        #expect(wallets.map(\.isDefault) == [false, true, false])
        #expect(wallets[0].iconID == "ozon")
        let icons = try target.fetch(FetchDescriptor<DynamicWalletIcon>())
        #expect(icons.first { $0.id == wallets[1].iconID }?.imageData == png)
        #expect(wallets[2].currencyID == "zzp")
        let currencies = try target.fetch(FetchDescriptor<DynamicCurrency>())
        #expect(currencies.map(\.id).sorted() == ["rub", "zzp"])
        #expect(currencies.first { $0.id == "zzp" }?.symbol == "◎")
        let categories = try target.fetch(FetchDescriptor<xpenses.Category>())
        let pizza = try #require(categories.first { $0.name == "ПиццаФабрика" })
        #expect(pizza.icon == CategorySymbol.coffee.stored)
        #expect(pizza.colorComponents.hex == 0xEF4444)
        #expect(categories.first { $0.name == "Gifts" }?.type == .income)

        // A second import adds nothing and leaves the balances alone.
        let again = try CSVImport.parse(csv).apply(replace: false, context: target)
        #expect(again.transactions == 0)
        #expect(again.wallets == 0)
        #expect(try target.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.order)])).map(\.balance)
            == [13334, 1000, 2.5])
    }

    /// Older exports have no wallet rows: balances still add up the transactions.
    @Test func oldExportStillAddsUpTransactions() throws {
        let csv = """
        Date,Type,Amount,Currency,Category,Wallet,To wallet,To amount,Note
        2026-11-08T09:30:00Z,expense,4.5,USD,Coffee,Card,,,
        2026-11-07T09:30:00Z,income,100,USD,Salary,Card,,,
        """
        let context = try ModelContext(ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        ))
        try CSVImport.parse(csv).apply(replace: true, context: context)
        #expect(try context.fetch(FetchDescriptor<Wallet>()).map(\.balance) == [95.5])
    }
}

// MARK: - ExampleSyncTests

@MainActor struct ExampleSyncTests {
    @Test func syncedDataReplacesExamples() throws {
        let container = try ModelContainer(
            for: Schema(Persistence.models),
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                groupContainer: .none,
                cloudKitDatabase: .none,
            ),
        )
        let context = ModelContext(container)
        ExampleData.insert(into: context, general: "usd")
        try context.save()
        UserDefaults.shared.set(true, forKey: "exampleCloudExpected")
        #expect(try context.fetchCount(FetchDescriptor<Wallet>()) == 3)

        // The examples alone are not synced data.
        ExampleData.cleanUpAfterSync(context: context)
        #expect(try context.fetchCount(FetchDescriptor<WalletTransaction>(predicate: #Predicate { $0.example })) > 0)

        // iCloud delivers a wallet with an older transaction.
        let synced = Wallet(name: "Tinkoff", currencyID: "rub", balance: 1000, isDefault: true, iconID: nil)
        context.insert(synced)
        context.insert(WalletTransaction(
            timestamp: .now.addingTimeInterval(-86400 * 400),
            comment: "",
            categoryID: nil,
            walletID: synced.id,
            transferWalletID: nil,
            amount: 10,
            transferAmount: 0,
            type: .expense,
        ))
        try context.save()
        ExampleData.cleanUpAfterSync(context: context)

        let fresh = ModelContext(container)
        #expect(try fresh.fetchCount(FetchDescriptor<WalletTransaction>(predicate: #Predicate { $0.example })) == 0)
        #expect(try fresh.fetch(FetchDescriptor<Wallet>()).map(\.name) == ["Tinkoff"])
        #expect(UserDefaults.shared.bool(forKey: "example") == false)
    }
}

// MARK: - DiagnosticsLogTests

struct DiagnosticsLogTests {
    @Test func keepsTheNewestHalfPastTheLimit() {
        let log = log(limit: 1000)
        for index in 0..<100 {
            log.record("line \(index)")
        }
        let text = log.contents()
        #expect(text.utf8.count <= 1000)
        #expect(text.hasSuffix("line 99\n"))
        #expect(!text.contains("line 0\n"))
        #expect(text.split(separator: "\n").allSatisfy { $0.contains(" line ") })
    }

    @Test func describesPartialFailureItems() {
        let quota = CKError(.quotaExceeded)
        let busy = CKError(.zoneBusy)
        let error = CKError(.partialFailure, userInfo: [
            CKPartialErrorsByItemIDKey: ["a": quota, "b": quota, "c": busy] as [AnyHashable: Error],
        ])
        let text = DiagnosticsLog.describe(error)
        #expect(text.hasPrefix("\(CKErrorDomain) \(CKError.Code.partialFailure.rawValue):"))
        #expect(text.contains("\(CKError.Code.quotaExceeded.rawValue)×2"))
        #expect(text.contains("\(CKError.Code.zoneBusy.rawValue)×1"))
        #expect(CloudSync.problem(error) == .storageFull)
    }

    private func log(limit: Int) -> DiagnosticsLog {
        DiagnosticsLog(url: URL.temporaryDirectory.appending(path: "\(UUID()).log"), limit: limit)
    }
}
