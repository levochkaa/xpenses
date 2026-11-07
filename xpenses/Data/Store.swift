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

    let ids = [
        "com.levochkaa.xpenses.plus.year",
        "com.levochkaa.xpenses.plus.month",
    ]

    private init() {}

    func start() {
        Task {
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await refresh()
            }
        }
        Task { await refresh() }
    }

    func refresh() async {
        var subscribed = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            if ids.contains(transaction.productID) { subscribed = true }
        }
        isSubscribed = subscribed || Persistence.isDemo || Self.debugPlus
        initialized = true
    }
}

// MARK: - Feature

/// Features behind xpenses+.
enum Feature: String, Identifiable, CaseIterable {
    case wallets
    case liveActivity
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
        case .liveActivity: "Live Activity"
        case .export: "Export to CSV"
        case .icons: "Custom icons"
        case .currencies: "Custom currencies"
        case .sync: "Support an indie developer"
        }
    }

    var subtitle: LocalizedStringResource {
        switch self {
        case .wallets: "Cards, cash, savings and crypto: as many as you need."
        case .liveActivity: "Today's spending on the Lock Screen and in the Dynamic Island."
        case .export: "Take your transactions to Numbers or Excel."
        case .icons: "Use your bank's logo for any wallet."
        case .currencies: "Add any coin or token you hold."
        case .sync: "No ads, no tracking, no accounts. Ever."
        }
    }

    var symbol: String {
        switch self {
        case .wallets: "creditcard.fill"
        case .liveActivity: "platter.filled.top.iphone"
        case .export: "square.and.arrow.up.fill"
        case .icons: "photo.fill"
        case .currencies: "bitcoinsign.circle.fill"
        case .sync: "heart.fill"
        }
    }

    var color: Color {
        switch self {
        case .wallets: .brand
        case .liveActivity: .brandPink
        case .export: .income
        case .icons: .brandOrange
        case .currencies: .brandPurple
        case .sync: .expense
        }
    }
}
