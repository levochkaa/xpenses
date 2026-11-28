// CategorySymbols.swift

import Foundation
import Observation

/// Category → `CategorySymbol` for icons the record can't store, in iCloud key-value storage as `Subcategories`
/// keeps its links, so the CloudKit schema stays as in 1.x. Only symbols beyond `CategoryIcon` are saved. The App
/// Group copy is for intents and widgets.
@MainActor @Observable final class CategorySymbols {
    static let shared = CategorySymbols()

    private nonisolated static let key = "categories.symbols"

    /// As last saved on this device, for code that runs outside the app's views.
    nonisolated static var stored: [UUID: String] {
        decode(UserDefaults.shared.dictionary(forKey: key))
    }

    /// Category → `CategorySymbol` raw value.
    private(set) var symbols: [UUID: String]

    private let cloud = NSUbiquitousKeyValueStore.default

    private init() {
        guard !Persistence.isDemo else {
            self.symbols = [:]
            return
        }
        cloud.synchronize()
        self.symbols = Self
            .decode(cloud.dictionary(forKey: Self.key) ?? UserDefaults.shared.dictionary(forKey: Self.key))
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main,
        ) { _ in
            MainActor.assumeIsolated {
                let store = CategorySymbols.shared
                let symbols = Self.decode(store.cloud.dictionary(forKey: Self.key))
                guard symbols != store.symbols else { return }
                store.symbols = symbols
                UserDefaults.shared.set(Self.encode(symbols), forKey: Self.key)
                AppSync.refresh()
            }
        }
    }

    private nonisolated static func decode(_ dictionary: [String: Any]?) -> [UUID: String] {
        var symbols = [UUID: String]()
        for (id, symbol) in dictionary ?? [:] {
            guard let id = UUID(uuidString: id), let symbol = symbol as? String else { continue }
            symbols[id] = symbol
        }
        return symbols
    }

    private nonisolated static func encode(_ symbols: [UUID: String]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: symbols.map { ($0.key.uuidString, $0.value) })
    }

    /// Sets the category's record icon and keeps a symbol beyond it here.
    func set(_ symbol: CategorySymbol, for category: Category) {
        if category.icon != symbol.stored { category.icon = symbol.stored }
        set(symbol.rawValue == symbol.stored.rawValue ? nil : symbol.rawValue, for: category.id)
    }

    /// Saves several at once, as an import or a delete does.
    func update(_ symbols: [UUID: String], removing removed: [UUID] = []) {
        var changed = self.symbols.merging(symbols) { $1 }
        for id in removed {
            changed[id] = nil
        }
        guard changed != self.symbols else { return }
        self.symbols = changed
        save()
    }

    private func set(_ symbol: String?, for id: UUID) {
        guard symbols[id] != symbol else { return }
        symbols[id] = symbol
        save()
    }

    private func save() {
        guard !Persistence.isDemo else { return }
        let encoded = Self.encode(symbols)
        cloud.set(encoded, forKey: Self.key)
        cloud.synchronize()
        UserDefaults.shared.set(encoded, forKey: Self.key)
        AppSync.refresh()
    }
}
