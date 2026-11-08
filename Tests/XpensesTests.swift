// XpensesTests.swift

import Foundation
import SwiftData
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

    private func category(_ draft: TransactionDraft?) -> String? {
        library.category(draft?.categoryID)?.name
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
        #expect(Money.format(1250, code: "usdt", symbol: nil).contains("USDT"))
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
