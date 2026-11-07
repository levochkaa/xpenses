// DeepLink.swift

import Foundation

/// `xpenses://` links used by widgets, the Live Activity and intents that open the app.
enum DeepLink: Equatable {
    case add(TransactionKind)
    case overview
    case analytics

    enum TransactionKind: String {
        case expense, income, transfer
    }

    var url: URL {
        switch self {
        case .add(let kind): URL(string: "xpenses://add?type=\(kind.rawValue)")!
        case .overview: URL(string: "xpenses://overview")!
        case .analytics: URL(string: "xpenses://analytics")!
        }
    }

    init?(url: URL) {
        guard url.scheme == "xpenses", let host = url.host() else { return nil }
        switch host {
        case "add":
            let type = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?
                .first(where: { $0.name == "type" })?
                .value
            self = .add(type.flatMap(TransactionKind.init(rawValue:)) ?? .expense)
        case "overview": self = .overview
        case "analytics": self = .analytics
        default: return nil
        }
    }
}
