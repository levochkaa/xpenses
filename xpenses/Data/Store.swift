// Store.swift

import Observation
import StoreKit
import SwiftUI

// MARK: - Store

/// xpenses+ subscription state.
@MainActor @Observable final class Store {
    static let shared = Store()

    /// `-plus` unlocks xpenses+ in Debug builds, to test paid features on a device.
    private static var debugPlus: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-plus")
        #else
        false
        #endif
    }

    private(set) var isSubscribed = Persistence.isDemo
    private(set) var initialized = false

    /// Products the paywall sells, cheapest commitment last.
    private(set) var products = [Plan: Product]()

    /// The lifetime purchase is owned.
    private(set) var ownsLifetime = false
    /// The subscription this person pays for, active now. Nil without one.
    private(set) var subscription: ActiveSubscription?

    /// Every product that unlocks xpenses+, including the 1.x subscriptions people still pay for.
    private let entitlementIDs = Set(Plan.legacy.keys).union(Plan.allCases.map(\.rawValue))

    /// The subscription still renews on top of a lifetime purchase: it charges again for what is already owned.
    var renewsOverLifetime: Bool {
        ownsLifetime && subscription?.willRenew == true
    }

    private init() {}

    func loadProducts() async {
        guard products.isEmpty,
              let loaded = try? await Product.products(for: Plan.allCases.map(\.rawValue)) else { return }
        products = Dictionary(uniqueKeysWithValues: loaded.compactMap { product in
            Plan(rawValue: product.id).map { ($0, product) }
        })
    }

    /// Buys a plan. Returns true when xpenses+ is unlocked.
    func purchase(_ plan: Plan) async throws -> Bool {
        guard let product = products[plan],
              case .success(let verification) = try await product.purchase(),
              case .verified(let transaction) = verification else { return false }
        await transaction.finish()
        await refresh()
        return isSubscribed
    }

    func restore() async {
        try? await AppStore.sync()
        await refresh()
    }

    func start() {
        Task {
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await refresh()
            }
        }
        // Turning renewal off or switching plans in the App Store sends no transaction.
        Task {
            for await _ in Product.SubscriptionInfo.Status.updates {
                await refresh()
            }
        }
        Task { await refresh() }
    }

    func refresh() async {
        var subscribed = false
        var lifetime = false
        var active: ActiveSubscription?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil,
                  entitlementIDs.contains(transaction.productID) else { continue }
            subscribed = true
            if transaction.productID == Plan.lifetime.rawValue {
                lifetime = true
            } else if transaction.productType == .autoRenewable {
                active = await ActiveSubscription(transaction)
            }
        }
        isSubscribed = subscribed || Persistence.isDemo || Self.debugPlus
        ownsLifetime = lifetime
        subscription = active
        initialized = true
    }
}

// MARK: - ActiveSubscription

/// A subscription in force, as Settings and the paywall describe it.
struct ActiveSubscription: Equatable {
    let productID: String
    /// The last payment: the one a refund request asks about.
    let transactionID: UInt64
    let expirationDate: Date?
    let willRenew: Bool
    /// The plan the next renewal moves to after a switch to a lower plan, nil when it stays the same.
    let renewsTo: String?

    var title: LocalizedStringResource {
        Plan.title(of: productID)
    }

    init(_ transaction: StoreKit.Transaction) async {
        self.productID = transaction.productID
        self.transactionID = transaction.id
        self.expirationDate = transaction.expirationDate
        var willRenew = true
        var renewsTo: String?
        if let status = await transaction.subscriptionStatus, case .verified(let renewal) = status.renewalInfo {
            willRenew = renewal.willAutoRenew
            if let next = renewal.autoRenewPreference, next != transaction.productID { renewsTo = next }
        }
        self.willRenew = willRenew
        self.renewsTo = renewsTo
    }
}

// MARK: - Plan

/// What the paywall sells since 2.0. The 1.x subscriptions stay valid but are no longer offered.
enum Plan: String, CaseIterable, Identifiable {
    case lifetime = "com.levochkaa.xpenses.plus.lifetime"
    case annual = "com.levochkaa.xpenses.plus.annual"
    case monthly = "com.levochkaa.xpenses.plus.monthly"

    /// The 1.x subscriptions, still renewing for people who bought them, and the plan each matches by period.
    static let legacy: [String: Plan] = [
        "com.levochkaa.xpenses.plus.year": .annual,
        "com.levochkaa.xpenses.plus.month": .monthly,
    ]

    /// Subscriptions from the highest level in the App Store Connect group to the lowest. A switch up starts at
    /// once and Apple refunds the unused part; a switch down starts at the next renewal.
    private static let levels = [
        "com.levochkaa.xpenses.plus.year",
        "com.levochkaa.xpenses.plus.month",
        Plan.annual.rawValue,
        Plan.monthly.rawValue,
    ]

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .lifetime: "Lifetime"
        case .annual: "Annual"
        case .monthly: "Monthly"
        }
    }

    static func title(of productID: String) -> LocalizedStringResource {
        (Plan(rawValue: productID) ?? legacy[productID])?.title ?? "xpenses+"
    }

    /// Whether moving from the subscription `productID` to this plan takes effect at once.
    func isUpgrade(from productID: String) -> Bool {
        guard let from = Self.levels.firstIndex(of: productID), let to = Self.levels.firstIndex(of: rawValue) else {
            return true
        }
        return to < from
    }
}

// MARK: - Offer

/// A personal lifetime discount: 24 hours from the first time this person sees the paywall.
enum Offer {
    static let duration: TimeInterval = 24 * 60 * 60
    /// The lifetime price is shown as this share of the crossed-out price (24.99 of 39.99).
    static let share = 0.625

    private static let key = "offerStartedAt"

    static var endsAt: Date? {
        let start = UserDefaults.shared.double(forKey: key)
        return start > 0 ? Date(timeIntervalSince1970: start + duration) : nil
    }

    /// Starts the clock on the first paywall view; later views keep the same deadline.
    static func start() {
        guard UserDefaults.shared.double(forKey: key) == 0 else { return }
        UserDefaults.shared.set(Date.now.timeIntervalSince1970, forKey: key)
    }

    static func isActive(at date: Date = .now) -> Bool {
        guard let endsAt else { return false }
        return date < endsAt
    }

    /// The crossed-out price, rounded the way prices end in that currency: 39.99, 3990, 399.
    static func original(of price: Decimal) -> Decimal {
        let amount = NSDecimalNumber(decimal: price).doubleValue
        let value = amount / share
        if amount != amount.rounded() {
            return Decimal(string: String(format: "%.2f", value.rounded(.up) - 0.01)) ?? price
        }
        let digits = Int(log10(max(value, 1))) + 1
        let step = pow(10, Double(max(digits - 2, 0)))
        let rounded = (value / step).rounded(.up) * step - (step >= 10 ? step / 10 : 0)
        return Decimal(string: String(format: "%.0f", rounded)) ?? price
    }
}

// MARK: - Feature

/// Features behind xpenses+.
enum Feature: String, Identifiable, CaseIterable {
    case wallets
    case export
    case icons
    case currencies
    case sync

    /// Free users keep this many wallets.
    static let freeWallets = 3

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .wallets: "Unlimited wallets"
        case .export: "Export to CSV"
        case .icons: "Custom icons"
        case .currencies: "Custom currencies"
        case .sync: "Support an indie developer"
        }
    }

    var subtitle: LocalizedStringResource {
        switch self {
        case .wallets: "Cards, cash, savings and crypto: as many as you need."
        case .export: "Take your transactions to Numbers or Excel."
        case .icons: "Use your bank's logo for any wallet."
        case .currencies: "Add any coin or token you hold."
        case .sync: "No ads, no tracking, no accounts. Ever."
        }
    }

    var symbol: String {
        switch self {
        case .wallets: "creditcard.fill"
        case .export: "square.and.arrow.up.fill"
        case .icons: "photo.fill"
        case .currencies: "bitcoinsign.circle.fill"
        case .sync: "heart.fill"
        }
    }

    var color: Color {
        switch self {
        case .wallets: .brand
        case .export: .income
        case .icons: .brandOrange
        case .currencies: .brandPurple
        case .sync: .expense
        }
    }
}
