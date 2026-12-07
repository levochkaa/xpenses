// Router.swift

import Observation
import SwiftUI

// MARK: - AppTab

enum AppTab: String, Hashable {
    case overview, transactions, analytics, settings

    /// The tabs the app can open on, picked in Settings.
    static let starts: [AppTab] = [.overview, .transactions]
    static let startKey = "startTab"

    static var start: AppTab {
        UserDefaults.shared.string(forKey: startKey).flatMap(AppTab.init).flatMap { starts.contains($0) ? $0 : nil }
            ?? .overview
    }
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

    var tab = AppTab.start
    var editor: EditorRequest?
    var paywall: Feature?

    private init() {}

    func add(_ type: TransactionType = .expense, draft: TransactionDraft? = nil) {
        var draft = draft ?? TransactionDraft(type: type)
        if draft.walletID == nil { draft.walletID = Library.defaultWalletID() }
        editor = EditorRequest(transaction: nil, draft: draft)
    }

    func edit(_ transaction: WalletTransaction) {
        editor = EditorRequest(transaction: transaction, draft: TransactionDraft(transaction))
    }

    func open(_ link: DeepLink) {
        switch link {
        case .add(let kind, let prefill):
            let type = TransactionType(rawValue: kind.rawValue) ?? .expense
            let library = Library.fetch()
            var draft = TransactionDraft(type: type)
            if let amount = prefill.amount, amount > 0 { draft.amount = amount }
            if let note = prefill.note { draft.comment = note }
            if let name = prefill.category?.lowercased() {
                draft.categoryID = library.categories
                    .first {
                        $0.type.rawValue == type
                            .rawValue && ($0.name.lowercased() == name || $0.name.localized.lowercased() == name)
                    }?.id
            }
            if let name = prefill.wallet?.lowercased() {
                draft.walletID = library.wallets
                    .first { $0.name.lowercased() == name || $0.name.localized.lowercased() == name }?
                    .id
            }
            add(type, draft: draft)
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
