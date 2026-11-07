// DeepLink.swift

import Foundation

/// `xpenses://` links used by widgets, the Live Activity and intents that open the app.
/// `xpenses://add?type=expense&amount=12.5&category=Groceries&wallet=Cash&note=Lunch` opens the
/// editor filled in; every parameter is optional.
enum DeepLink: Equatable {
    case add(TransactionKind, Prefill = Prefill())
    case overview
    case analytics

    enum TransactionKind: String {
        case expense, income, transfer
    }

    struct Prefill: Equatable {
        var amount: Double?
        var note: String?
        var category: String?
        var wallet: String?
    }

    var url: URL {
        switch self {
        case .add(let kind, _): URL(string: "xpenses://add?type=\(kind.rawValue)")!
        case .overview: URL(string: "xpenses://overview")!
        case .analytics: URL(string: "xpenses://analytics")!
        }
    }

    init?(url: URL) {
        guard url.scheme == "xpenses", let host = url.host() else { return nil }
        switch host {
        case "add":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            func value(_ name: String) -> String? {
                items.first(where: { $0.name == name })?.value.flatMap { $0.isEmpty ? nil : $0 }
            }
            let prefill = Prefill(
                amount: value("amount").flatMap { Double($0.replacing(",", with: ".")) },
                note: value("note"),
                category: value("category"),
                wallet: value("wallet"),
            )
            self = .add(value("type").flatMap(TransactionKind.init(rawValue:)) ?? .expense, prefill)
        case "overview": self = .overview
        case "analytics": self = .analytics
        default: return nil
        }
    }
}
