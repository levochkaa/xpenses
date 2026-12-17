// DemoData.swift

import SwiftData
import SwiftUI

// MARK: - DemoData

/// Made-up data for `-demo` launches (App Store screenshots). Amounts are in US dollars and scaled
/// to the device region's currency, so localized screenshots show local money.
@MainActor enum DemoData {
    static let scale: [String: Double] = [
        "usd": 1, "eur": 0.9, "gbp": 0.8, "rub": 90, "uah": 41, "kzt": 480, "try": 34, "brl": 5.4, "mxn": 18,
        "inr": 84, "jpy": 150, "cny": 7.2, "krw": 1350, "pln": 4, "czk": 23, "chf": 0.9, "cad": 1.4, "aud": 1.5,
        "gel": 2.7, "kgs": 87, "ils": 3.7, "sek": 10.5, "nok": 10.8, "dkk": 6.8, "thb": 34, "vnd": 25000,
        "idr": 15800, "myr": 4.5, "huf": 360, "ron": 4.5, "sar": 3.75, "aed": 3.67, "twd": 32, "hkd": 7.8,
    ]

    private static let subcategoryNames: [LocalizedStringResource] = ["Coffee", "Restaurants", "Delivery"]

    static var general: DynamicCurrency {
        let code = (ProcessInfo.processInfo.argumentValue("-demoCurrency") ?? Locale.current.currency?
            .identifier ?? "USD").lowercased()
        return [DynamicCurrency].default.first(where: { $0.id == code }) ?? .usd
    }

    /// Coffee, restaurants and delivery under Eating out.
    static var subcategories: [UUID: UUID] {
        guard let parent = UUID(uuidString: "00000000-0000-0000-0000-000000000004") else { return [:] }
        var parents = [UUID: UUID]()
        for index in subcategoryNames.indices {
            if let id = UUID(uuidString: String(format: "00000000-0000-0000-0000-0000000001%02d", index)) {
                parents[id] = parent
            }
        }
        return parents
    }

    static func insert(into context: ModelContext) {
        let currencies = [DynamicCurrency].default
        let general = general
        for currency in currencies {
            currency.isGeneral = currency.id == general.id
            context.insert(currency)
        }
        for icon in [DynamicWalletIcon].default {
            context.insert(icon)
        }

        let categories = [Category].default
        categories.forEach(context.insert)
        let eatingOut = categories[4]
        let subcategories = subcategoryNames.enumerated().map { index, name in
            Category(
                id: String(format: "00000000-0000-0000-0000-0000000001%02d", index),
                name: String(localized: name),
                icon: eatingOut.icon,
                color: eatingOut.color,
                type: eatingOut.type,
                order: index,
            )
        }
        // Short labels keep the demo category grid, Duo chips and transaction subtitles legible.
        if Bundle.main.preferredLocalizations.first == "ru" {
            eatingOut.name = "Кафе"
            categories[6].name = "Досуг"
            subcategories[1].name = String(localized: "Lunch")
        }
        subcategories.forEach(context.insert)
        let k = scale[general.id] ?? 1

        let main = Wallet(
            name: String(localized: "Main card"),
            currencyID: general.id,
            balance: 4820.4 * k,
            isDefault: true,
            iconID: nil,
            order: 0,
        )
        let cash = Wallet(
            name: String(localized: "Cash"),
            currencyID: general.id,
            balance: 320 * k,
            isDefault: false,
            iconID: nil,
            order: 1,
        )
        let savings = Wallet(
            name: String(localized: "Savings"),
            currencyID: "eur",
            balance: 12500,
            isDefault: false,
            iconID: nil,
            order: 2,
        )
        let crypto = Wallet(
            name: String(localized: "Crypto"),
            currencyID: "usdt",
            balance: 1250,
            isDefault: false,
            iconID: "binance",
            order: 3,
        )
        let wallets = [main, cash, savings, crypto]
        wallets.forEach(context.insert)

        func category(_ index: Int) -> Category.ID { categories[index].id }
        // (days ago, hour, category index, amount in USD, comment, wallet)
        let items: [(Int, Int, Int, Double, LocalizedStringResource, Wallet)] = [
            (0, 9, 4, 4.5, "Coffee", main),
            (0, 13, 3, 32.1, "Farmers market", main),
            (0, 18, 1, 12.4, "Taxi", main),
            (1, 8, 4, 5.2, "Coffee", cash),
            (1, 19, 6, 24, "Cinema", main),
            (1, 20, 3, 46.8, "Supermarket", main),
            (2, 12, 4, 18.5, "Lunch", main),
            (2, 22, 7, 11.99, "Music", main),
            (3, 10, 0, 3200, "Salary", main),
            (3, 14, 5, 89, "Sneakers", main),
            (4, 9, 1, 2.9, "Metro", cash),
            (4, 19, 4, 64, "Dinner with friends", main),
            (5, 11, 3, 58.3, "Supermarket", main),
            (5, 16, 2, 120, "Internet & utilities", main),
            (6, 9, 4, 4.5, "Coffee", main),
            (6, 21, 6, 39.99, "Concert tickets", main),
            (7, 13, 3, 27.6, "Bakery", cash),
            (8, 8, 1, 45, "Fuel", main),
            (9, 12, 4, 22, "Sushi", main),
            (10, 18, 3, 71.2, "Supermarket", main),
            (11, 9, 7, 15.49, "Streaming", main),
            (12, 15, 5, 54, "T-shirt", main),
            (13, 10, 2, 1450, "Rent", main),
            (14, 19, 4, 36, "Pizza night", main),
            (15, 11, 3, 49.9, "Supermarket", main),
            (17, 14, 1, 18.7, "Taxi", main),
            (18, 20, 6, 15, "Bowling", cash),
            (20, 9, 4, 6.1, "Coffee", main),
            (21, 12, 3, 62.4, "Supermarket", main),
            (24, 10, 0, 650, "Freelance", main),
            (26, 18, 4, 41, "Dinner", main),
            (28, 13, 3, 55.5, "Supermarket", main),
            (31, 10, 2, 1450, "Rent", main),
            (33, 10, 0, 3200, "Salary", main),
            (35, 19, 6, 27, "Games", main),
            (38, 12, 3, 66.3, "Supermarket", main),
            (41, 14, 5, 120, "Jacket", main),
        ]
        let coffee = String(localized: "Coffee")
        for (days, hour, index, usd, comment, wallet) in items {
            let date = calendar.date(
                bySettingHour: hour, minute: (days * 7) % 60, second: 0,
                of: calendar.date(byAdding: .day, value: -days, to: .now) ?? .now,
            ) ?? .now
            guard date <= .now || days > 0 else { continue }
            let isUSDT = wallet.currencyID == "usdt"
            let amount = isUSDT ? usd : (usd * k * 100).rounded() / 100
            context.insert(WalletTransaction(
                timestamp: min(date, .now),
                comment: String(localized: comment),
                categoryID: index == 4 && String(localized: comment) == coffee ? subcategories[0].id : category(index),
                walletID: wallet.id,
                transferWalletID: nil,
                amount: amount,
                transferAmount: 0,
                type: index == 0 ? .income : .expense,
            ))
        }
        context.insert(WalletTransaction(
            timestamp: calendar.date(byAdding: .day, value: -2, to: .now) ?? .now,
            comment: "",
            categoryID: nil,
            walletID: main.id,
            transferWalletID: crypto.id,
            amount: 200 * k,
            transferAmount: 200,
            type: .transfer,
        ))
        if let count = ProcessInfo.processInfo.argumentValue("-demoHistory").flatMap(Int.init), count > 0 {
            insertHistory(count, categories: categories + subcategories, wallets: [main, cash], scale: k, into: context)
        }
        try? context.save()
    }

    /// `-demoHistory 5000`: that many more transactions, about five a day back from yesterday, to find what slows
    /// down with a long history. The same seed gives the same history on every launch.
    private static func insertHistory(
        _ count: Int,
        categories: [Category],
        wallets: [Wallet],
        scale k: Double,
        into context: ModelContext,
    ) {
        let expenses = categories.filter { $0.type == .expense }
        let incomes = categories.filter { $0.type == .income }
        let notes = ["", "", "", "Coffee", "Lunch", "Supermarket", "Taxi", "Dinner", "Pharmacy", "Gift", "Books"]
        var random = SeededRandom(seed: 42)
        let start = calendar.startOfDay(for: .now)
        for index in 0..<count {
            let days = 1 + index / 5
            let isIncome = index % 40 == 0
            let category = isIncome ? incomes.randomElement(using: &random) : expenses.randomElement(using: &random)
            let usd = isIncome
                ? Double.random(in: 300...3200, using: &random)
                : Double.random(in: 2...120, using: &random)
            let seconds = Double.random(in: 7 * 3600...23 * 3600, using: &random)
            context.insert(WalletTransaction(
                timestamp: start.addingTimeInterval(-Double(days) * 86400 + seconds),
                comment: isIncome ? "Salary" : notes.randomElement(using: &random) ?? "",
                categoryID: category?.id,
                walletID: (wallets.randomElement(using: &random) ?? wallets[0]).id,
                transferWalletID: nil,
                amount: (usd * k * 100).rounded() / 100,
                transferAmount: 0,
                type: isIncome ? .income : .expense,
            ))
        }
    }
}

// MARK: - SeededRandom

/// SplitMix64, so `-demoHistory` builds the same history on every launch.
private struct SeededRandom: RandomNumberGenerator {
    var seed: UInt64

    mutating func next() -> UInt64 {
        seed &+= 0x9E37_79B9_7F4A_7C15
        var z = seed
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

extension ProcessInfo {
    func argumentValue(_ name: String) -> String? {
        guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
