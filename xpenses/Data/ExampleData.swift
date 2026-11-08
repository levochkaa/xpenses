// ExampleData.swift

import CloudKit
import SwiftData
import SwiftUI

// MARK: - ExampleData

/// What a new user starts with, as in Money Flow: three months of everyday life in a bank account and cash
/// in the main currency, with savings in another one. Days and amounts vary a little on every install.
///
/// Example transactions never move money. The wallets get example balances instead, and `remove` takes
/// them back, so the user's own transactions keep counting from zero.
///
/// A user who already has data in iCloud may finish onboarding before CloudKit delivers it, so the examples go
/// in anyway; when the real data arrives, `cleanUpAfterSync` removes them with their wallets.
@MainActor enum ExampleData {
    private enum Kind: Int {
        case salary, transport, home, groceries, eatingOut, clothes, entertainment, subscriptions

        var categoryID: Category.ID? { UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", rawValue)) }
    }

    private struct Item {
        let day: Int
        let hour: Int
        let kind: Kind
        let usd: Double
        let comment: String.LocalizationValue
        var cash = false
        /// A top-up of the savings from the bank account.
        var transfer = false
    }

    static let days = 90

    /// Example balance per wallet, so that removing the examples takes back only what they added. Its keys are
    /// the example wallets.
    private static let balancesKey = "exampleBalances"
    /// When the examples went in: a synced transaction is older.
    private static let sinceKey = "exampleSince"
    /// Whether this iCloud account had xpenses data when onboarding began, so more may still arrive.
    private static let cloudKey = "exampleCloudExpected"

    static func insert(into context: ModelContext, general: String) {
        var random = SystemRandomNumberGenerator()
        let k = DemoData.scale[general] ?? 1
        let savingsCurrency = general == "eur" ? "usd" : "eur"
        let savingsK = DemoData.scale[savingsCurrency] ?? 1

        let bank = Wallet(
            name: "Bank account",
            currencyID: general,
            balance: money(Double.random(in: 1900...3100, using: &random), k: k),
            isDefault: true,
            iconID: nil,
            order: 0,
        )
        let cash = Wallet(
            name: "Cash",
            currencyID: general,
            balance: money(Double(Int.random(in: 6...24, using: &random) * 10), k: k),
            isDefault: false,
            iconID: nil,
            order: 1,
        )
        let savings = Wallet(
            name: "Savings",
            currencyID: savingsCurrency,
            balance: money(Double(Int.random(in: 30...60, using: &random) * 100), k: savingsK),
            isDefault: false,
            iconID: nil,
            order: 2,
        )
        let wallets = [bank, cash, savings]
        wallets.forEach(context.insert)
        UserDefaults.shared.set(
            Dictionary(uniqueKeysWithValues: wallets.map { ($0.id.uuidString, $0.balance) }),
            forKey: balancesKey,
        )

        let now = Date.now
        let today = calendar.startOfDay(for: now)
        for item in items(using: &random) {
            guard let day = calendar.date(byAdding: .day, value: -item.day, to: today),
                  let date = calendar.date(
                      bySettingHour: item.hour,
                      minute: Int.random(in: 0...59, using: &random),
                      second: 0,
                      of: day,
                  ),
                  date < now
            else { continue }
            context.insert(WalletTransaction(
                timestamp: date,
                comment: item.transfer ? "" : String(localized: item.comment),
                categoryID: item.transfer ? nil : item.kind.categoryID,
                walletID: item.cash ? cash.id : bank.id,
                transferWalletID: item.transfer ? savings.id : nil,
                amount: money(item.usd, k: k),
                transferAmount: item.transfer ? money(item.usd, k: savingsK) : 0,
                type: item.transfer ? .transfer : item.kind == .salary ? .income : .expense,
                example: true,
            ))
        }

        UserDefaults.shared.set(Date.now.timeIntervalSince1970, forKey: sinceKey)
        UserDefaults.shared.set(true, forKey: "example")
    }

    /// Looks for the app's CloudKit zone in the user's private database, without waiting for the import. A zone
    /// means this account used xpenses before; when iCloud can't be asked, data may be on its way too.
    static func checkCloud() async {
        guard FileManager.default.ubiquityIdentityToken != nil else {
            UserDefaults.shared.set(false, forKey: cloudKey)
            return
        }
        let expected: Bool
        do {
            let zones = try await CKContainer(identifier: "iCloud.xpenses").privateCloudDatabase.allRecordZones()
            expected = zones.contains { $0.zoneID.zoneName == "com.apple.coredata.cloudkit.zone" }
        } catch {
            expected = true
        }
        UserDefaults.shared.set(expected, forKey: cloudKey)
    }

    /// Removes the examples, their wallets included, once the user's own data has come from iCloud: a wallet that
    /// is not an example one, or a transaction older than the examples. Wallets that hold the user's own
    /// transactions stay.
    static func cleanUpAfterSync(context: ModelContext) {
        let defaults = UserDefaults.shared
        guard defaults.bool(forKey: "example"), defaults.bool(forKey: cloudKey),
              let balances = defaults.dictionary(forKey: balancesKey) as? [String: Double]
        else { return }
        let since = Date(timeIntervalSince1970: defaults.double(forKey: sinceKey))
        let wallets = (try? context.fetch(FetchDescriptor<Wallet>())) ?? []
        let own = (try? context.fetch(FetchDescriptor<WalletTransaction>(predicate: #Predicate { !$0.example }))) ?? []
        let synced = wallets.contains { balances[$0.id.uuidString] == nil } || own.contains { $0.timestamp < since }
        guard synced else { return }
        let used = Set(own.flatMap { [$0.walletID] + ($0.transferWalletID.map { [$0] } ?? []) })
        let examples = Set(wallets.filter { balances[$0.id.uuidString] != nil && !used.contains($0.id) }.map(\.id))
        Ledger.removeExamples(context: context)
        defaults.set(false, forKey: cloudKey)
        guard !examples.isEmpty else { return }
        let other = ModelContext(context.container)
        try? other.delete(model: Wallet.self, where: #Predicate { examples.contains($0.id) })
        try? other.save()
        Ledger.commit(context)
    }

    /// Takes the example balances back from the wallets that still exist.
    static func removeBalances(context: ModelContext) {
        guard let balances = UserDefaults.shared.dictionary(forKey: balancesKey) as? [String: Double] else { return }
        let wallets = (try? context.fetch(FetchDescriptor<Wallet>())) ?? []
        for wallet in wallets {
            guard let balance = balances[wallet.id.uuidString] else { continue }
            wallet.balance = ((wallet.balance - balance) * 100).rounded() / 100
        }
        UserDefaults.shared.removeObject(forKey: balancesKey)
    }

    /// Dollars in the main currency, rounded as prices there are: whole units where a unit is small.
    static func money(_ usd: Double, k: Double) -> Double {
        let value = usd * k
        guard k >= 20 else { return (value * 100).rounded() / 100 }
        let step: Double = value >= 1000 ? 10 : 1
        return (value / step).rounded() * step
    }

    private static func items(using random: inout SystemRandomNumberGenerator) -> [Item] {
        func chance(_ probability: Double) -> Bool { Double.random(in: 0..<1, using: &random) < probability }
        func amount(_ range: ClosedRange<Double>) -> Double {
            (Double.random(in: range, using: &random) * 100).rounded() / 100
        }
        func hour(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &random) }

        var items = [Item]()
        for day in 0..<days {
            guard let date = calendar.date(byAdding: .day, value: -day, to: .now) else { continue }
            let weekday = calendar.component(.weekday, from: date)
            let weekend = weekday == 1 || weekday == 7
            switch calendar.component(.day, from: date) {
            case 1: items.append(Item(day: day, hour: 9, kind: .home, usd: 1450, comment: "Rent"))
            case 5: items.append(Item(day: day, hour: 10, kind: .salary, usd: 3200, comment: "Salary"))
            case 6: items.append(Item(day: day, hour: 11, kind: .home, usd: 300, comment: "", transfer: true))
            case 7: items.append(Item(day: day, hour: 8, kind: .subscriptions, usd: 11.99, comment: "Music"))
            case 12:
                items.append(Item(
                    day: day,
                    hour: 18,
                    kind: .home,
                    usd: amount(95...140),
                    comment: "Internet & utilities",
                ))
            case 16: items.append(Item(day: day, hour: 8, kind: .subscriptions, usd: 15.49, comment: "Streaming"))
            case 20 where chance(0.7):
                items.append(Item(day: day, hour: 15, kind: .salary, usd: amount(400...900), comment: "Freelance"))
            default: break
            }
            if chance(weekend ? 0.35 : 0.65) {
                let price = [3.9, 4.5, 4.8, 5.2].randomElement(using: &random) ?? 4.5
                items.append(Item(
                    day: day,
                    hour: hour(8...10),
                    kind: .eatingOut,
                    usd: price,
                    comment: "Coffee",
                    cash: chance(0.3),
                ))
            }
            if !weekend, chance(0.45) {
                let comment: String.LocalizationValue = chance(0.2) ? "Sushi" : "Lunch"
                items.append(Item(
                    day: day,
                    hour: hour(12...14),
                    kind: .eatingOut,
                    usd: amount(11...22),
                    comment: comment,
                ))
            }
            if chance(0.35) {
                items.append(Item(
                    day: day,
                    hour: hour(17...20),
                    kind: .groceries,
                    usd: amount(24...86),
                    comment: "Supermarket",
                ))
            }
            if chance(0.12) {
                items.append(Item(
                    day: day,
                    hour: hour(9...11),
                    kind: .groceries,
                    usd: amount(4...14),
                    comment: "Bakery",
                    cash: true,
                ))
            }
            if chance(0.4) {
                if chance(0.5) {
                    items.append(Item(
                        day: day,
                        hour: hour(8...23),
                        kind: .transport,
                        usd: amount(8...24),
                        comment: "Taxi",
                    ))
                } else {
                    items.append(Item(
                        day: day,
                        hour: hour(8...9),
                        kind: .transport,
                        usd: 2.9,
                        comment: "Metro",
                        cash: chance(0.5),
                    ))
                }
            }
            if chance(0.05) {
                items.append(Item(
                    day: day,
                    hour: hour(10...18),
                    kind: .transport,
                    usd: amount(38...55),
                    comment: "Fuel",
                ))
            }
            if weekend, chance(0.5) {
                let options: [(String.LocalizationValue, ClosedRange<Double>)] = [
                    ("Cinema", 12...26), ("Concert tickets", 35...80), ("Bowling", 14...30), ("Games", 15...60),
                ]
                let (comment, range) = options.randomElement(using: &random) ?? options[0]
                items.append(Item(
                    day: day,
                    hour: hour(15...21),
                    kind: .entertainment,
                    usd: amount(range),
                    comment: comment,
                ))
            }
            if weekend, chance(0.45) {
                let comment: String.LocalizationValue = chance(0.4) ? "Pizza night" : "Dinner with friends"
                items.append(Item(
                    day: day,
                    hour: hour(19...21),
                    kind: .eatingOut,
                    usd: amount(28...75),
                    comment: comment,
                ))
            }
            if chance(0.06) {
                let options: [(String.LocalizationValue, ClosedRange<Double>)] = [
                    ("T-shirt", 18...45), ("Sneakers", 70...140), ("Jacket", 90...180),
                ]
                let (comment, range) = options.randomElement(using: &random) ?? options[0]
                items.append(Item(day: day, hour: hour(12...19), kind: .clothes, usd: amount(range), comment: comment))
            }
        }
        return items
    }
}
