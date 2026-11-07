// SpendingSnapshot.swift

import Foundation

/// Totals the app writes to the App Group after every change. Widgets and the Live Activity read it,
/// so they need neither the database nor exchange rates.
struct SpendingSnapshot: Codable, Hashable {
    struct Item: Codable, Hashable, Identifiable {
        var id: String
        var title: String
        var symbol: String
        var colorHex: Int
        var amount: Double
        var date: Date
    }

    struct CategoryTotal: Codable, Hashable, Identifiable {
        var name: String
        var symbol: String
        var colorHex: Int
        var amount: Double

        var id: String { name }
    }

    static let appGroup = "group.com.levochkaa.xpenses.shared"
    static let placeholder = SpendingSnapshot(
        currencyCode: "USD",
        currencySymbol: "$",
        day: .now,
        todaySpent: 42.8,
        todayIncome: 0,
        todayCount: 3,
        monthSpent: 1284.5,
        monthIncome: 3200,
        monthBudget: 2000,
        totalBalance: 8420.35,
        topCategories: [
            .init(name: "Groceries", symbol: "basket.fill", colorHex: 0xFF9F2E, amount: 412.3),
            .init(name: "Eating out", symbol: "fork.knife", colorHex: 0xFF4F9A, amount: 286),
            .init(name: "Transport", symbol: "car.side.fill", colorHex: 0x3B82F6, amount: 164.2),
        ],
        recent: [
            .init(id: "1", title: "Coffee", symbol: "fork.knife", colorHex: 0xFF4F9A, amount: -4.5, date: .now),
            .init(id: "2", title: "Groceries", symbol: "basket.fill", colorHex: 0xFF9F2E, amount: -32.1, date: .now),
            .init(id: "3", title: "Taxi", symbol: "car.side.fill", colorHex: 0x3B82F6, amount: -6.2, date: .now),
        ],
        week: [52, 18, 96, 34, 61, 12, 42.8],
    )

    private static let key = "spendingSnapshot"

    var currencyCode: String
    var currencySymbol: String?
    /// Start of the day the totals were computed for. After midnight `today*` values are stale.
    var day: Date
    var todaySpent: Double
    var todayIncome: Double
    var todayCount: Int
    var monthSpent: Double
    var monthIncome: Double
    var monthBudget: Double?
    var totalBalance: Double
    var topCategories: [CategoryTotal]
    var recent: [Item]
    /// Spending per day for the last 7 days, oldest first.
    var week: [Double]

    var isCurrentDay: Bool { Calendar.current.isDateInToday(day) }
    var spentToday: Double { isCurrentDay ? todaySpent : 0 }
    var budgetLeft: Double? { monthBudget.map { $0 - monthSpent } }
    var budgetProgress: Double? {
        guard let monthBudget, monthBudget > 0 else { return nil }
        return min(monthSpent / monthBudget, 1)
    }

    static func load() -> SpendingSnapshot? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SpendingSnapshot.self, from: data)
    }

    func money(_ amount: Double, sign: Bool = false, compact: Bool = false) -> String {
        Money.format(amount, code: currencyCode, symbol: currencySymbol, sign: sign, compact: compact)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.appGroup)?.set(data, forKey: Self.key)
    }
}
