// Router.swift

import Observation
import SwiftUI

// MARK: - AppTab

enum AppTab: Hashable {
    case overview, transactions, analytics, settings
}

// MARK: - EditorRequest

/// What the transaction editor opens with.
struct EditorRequest: Identifiable {
    let id = UUID()
    var transaction: WalletTransaction?
    var draft: TransactionDraft
}

// MARK: - Router

@MainActor @Observable final class Router {
    static let shared = Router()

    var tab = AppTab.overview
    var editor: EditorRequest?
    var paywall: Feature?

    private init() {}

    func add(_ type: TransactionType = .expense, draft: TransactionDraft? = nil) {
        var draft = draft ?? TransactionDraft(type: type)
        if draft.walletID == nil { draft.walletID = Library.fetch().defaultWallet?.id }
        editor = EditorRequest(transaction: nil, draft: draft)
    }

    func edit(_ transaction: WalletTransaction) {
        editor = EditorRequest(transaction: transaction, draft: TransactionDraft(transaction))
    }

    func open(_ link: DeepLink) {
        switch link {
        case .add(let kind):
            add(TransactionType(rawValue: kind.rawValue) ?? .expense)
        case .overview:
            editor = nil
            tab = .overview
        case .analytics:
            editor = nil
            tab = .analytics
        }
    }

    /// Shows the paywall unless the user is subscribed. Returns true when the feature is available.
    @discardableResult func require(_ feature: Feature) -> Bool {
        if Store.shared.isSubscribed { return true }
        paywall = feature
        return false
    }
}
