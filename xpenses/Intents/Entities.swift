// Entities.swift

import AppIntents
import SwiftData
import SwiftUI

// MARK: - CategoryEntity

struct CategoryEntity: AppEntity, Identifiable {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Category"
    static let defaultQuery = CategoryEntityQuery()

    let id: UUID
    let name: String
    let symbol: String
    let isIncome: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: symbol))
    }

    /// "Eating out · Coffee" for a subcategory.
    @MainActor init(_ category: Category, library: Library) {
        self.id = category.id
        self.name = library.categoryName(category.id) ?? category.name.localized
        self.symbol = library.symbol(of: category).filledImage
        self.isIncome = category.type == .income
    }
}

// MARK: - CategoryEntityQuery

struct CategoryEntityQuery: EntityStringQuery {
    @MainActor func entities(for identifiers: [UUID]) -> [CategoryEntity] {
        let library = Library.fetch()
        return library.categories.filter { identifiers.contains($0.id) }.map { CategoryEntity($0, library: library) }
    }

    @MainActor func suggestedEntities() -> [CategoryEntity] {
        let library = Library.fetch()
        return library.categories.map { CategoryEntity($0, library: library) }
    }

    @MainActor func entities(matching string: String) -> [CategoryEntity] {
        let query = string.lowercased()
        let library = Library.fetch()
        return library.categories
            .filter { $0.name.localized.lowercased().contains(query) || $0.name.lowercased().contains(query) }
            .map { CategoryEntity($0, library: library) }
    }
}

// MARK: - WalletEntity

struct WalletEntity: AppEntity, Identifiable {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Wallet"
    static let defaultQuery = WalletEntityQuery()

    let id: UUID
    let name: String
    let currency: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(currency)", image: .init(systemName: "creditcard.fill"))
    }

    @MainActor init(_ wallet: Wallet, library: Library) {
        self.id = wallet.id
        self.name = wallet.name.localized
        self.currency = library.code(of: wallet)
    }
}

// MARK: - WalletEntityQuery

struct WalletEntityQuery: EntityStringQuery {
    @MainActor func entities(for identifiers: [UUID]) -> [WalletEntity] {
        let library = Library.fetch()
        return library.wallets.filter { identifiers.contains($0.id) }.map { WalletEntity($0, library: library) }
    }

    @MainActor func suggestedEntities() -> [WalletEntity] {
        let library = Library.fetch()
        return library.activeWallets.map { WalletEntity($0, library: library) }
    }

    @MainActor func entities(matching string: String) -> [WalletEntity] {
        let library = Library.fetch()
        let query = string.lowercased()
        return library.wallets
            .filter { $0.name.localized.lowercased().contains(query) }
            .map { WalletEntity($0, library: library) }
    }
}

// MARK: - SpendingPeriod

enum SpendingPeriod: String, AppEnum {
    case today, week, month

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Period"
    static let caseDisplayRepresentations: [SpendingPeriod: DisplayRepresentation] = [
        .today: "Today",
        .week: "This week",
        .month: "This month",
    ]

    var interval: DateInterval {
        switch self {
        case .today: .day()
        case .week: .week()
        case .month: .month()
        }
    }
}
