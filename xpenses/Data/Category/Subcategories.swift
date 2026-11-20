// Subcategories.swift

import Foundation
import Observation
import SwiftData

/// Which category is a subcategory of which. A subcategory is an ordinary category record, so transactions point
/// to it as they point to any category; the link to its parent lives in iCloud key-value storage, as `Budget` and
/// `WalletArchive` do, so the CloudKit schema stays as in 1.x. The App Group copy is for intents and widgets.
@MainActor @Observable final class Subcategories {
    static let shared = Subcategories()

    private nonisolated static let key = "categories.parents"

    /// Subcategory → parent, as last saved on this device, for code that runs outside the app's views.
    nonisolated static var stored: [UUID: UUID] {
        decode(UserDefaults.shared.dictionary(forKey: key))
    }

    /// Subcategory → parent.
    private(set) var parents: [UUID: UUID]

    private let cloud = NSUbiquitousKeyValueStore.default

    private init() {
        guard !Persistence.isDemo else {
            self.parents = DemoData.subcategories
            return
        }
        cloud.synchronize()
        self.parents = Self.decode(cloud.dictionary(forKey: Self.key) ?? UserDefaults.shared.dictionary(forKey: Self.key))
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main,
        ) { _ in
            MainActor.assumeIsolated {
                let store = Subcategories.shared
                let parents = Self.decode(store.cloud.dictionary(forKey: Self.key))
                guard parents != store.parents else { return }
                store.parents = parents
                UserDefaults.shared.set(Self.encode(parents), forKey: Self.key)
                AppSync.refresh()
            }
        }
    }

    private nonisolated static func decode(_ dictionary: [String: Any]?) -> [UUID: UUID] {
        var parents = [UUID: UUID]()
        for (child, parent) in dictionary ?? [:] {
            guard let child = UUID(uuidString: child), let parent = (parent as? String).flatMap(UUID.init) else {
                continue
            }
            parents[child] = parent
        }
        return parents
    }

    private nonisolated static func encode(_ parents: [UUID: UUID]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: parents.map { ($0.key.uuidString, $0.value.uuidString) })
    }

    /// Makes `child` a subcategory of `parent`, or a top-level category with `nil`.
    func set(_ child: UUID, parent: UUID?) {
        guard parents[child] != parent else { return }
        parents[child] = parent
        save()
    }

    private func save() {
        guard !Persistence.isDemo else { return }
        let encoded = Self.encode(parents)
        cloud.set(encoded, forKey: Self.key)
        cloud.synchronize()
        UserDefaults.shared.set(encoded, forKey: Self.key)
        AppSync.refresh()
    }

    // MARK: - Moving notes into subcategories

    /// The part of a note that names a subcategory: the whole note, or its first part before " · ", as the
    /// ZenMoney import wrote "groceries · Spar". Nil when the note does not start with `name`.
    nonisolated static func remainder(of comment: String, naming name: String) -> String? {
        let name = name.trimmingCharacters(in: .whitespaces).lowercased()
        guard !name.isEmpty else { return nil }
        let parts = comment.components(separatedBy: " · ")
        guard let first = parts.first, first.trimmingCharacters(in: .whitespaces).lowercased() == name else {
            return nil
        }
        return parts.dropFirst().joined(separator: " · ")
    }

    /// Moves the parent's transactions whose note starts with the subcategory's name into the subcategory, and
    /// takes the name out of the note. Balances don't change. Returns how many moved.
    @discardableResult static func adopt(_ subcategory: Category, parent: Category.ID, context: ModelContext) -> Int {
        let parentID: UUID? = parent
        let transactions = (try? context.fetch(FetchDescriptor<WalletTransaction>(
            predicate: #Predicate { $0.categoryID == parentID && $0.comment != "" },
        ))) ?? []
        var moved = 0
        for transaction in transactions {
            guard let rest = remainder(of: transaction.comment, naming: subcategory.name.localized) else { continue }
            transaction.categoryID = subcategory.id
            transaction.comment = rest
            moved += 1
        }
        return moved
    }
}
