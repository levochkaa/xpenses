// TodayActivityAttributes.swift

import ActivityKit
import Foundation

/// Live Activity with today's spending. The app updates it after every change.
struct TodayActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var spent: Double
        var income: Double
        var count: Int
        var lastTitle: String?
        var lastSymbol: String?
        var lastColorHex: Int?
        var lastAmount: Double?
        /// What is left of the monthly budget per remaining day, nil without a budget.
        var dailyAllowance: Double?
        var monthSpent: Double
        var monthBudget: Double?
    }

    var currencyCode: String
    var currencySymbol: String?

    func money(_ amount: Double, sign: Bool = false) -> String {
        Money.format(amount, code: currencyCode, symbol: currencySymbol, sign: sign)
    }
}
