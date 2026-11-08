// WalletArchive.swift

import Foundation
import Observation

/// Wallets the user archived: hidden from the overview and the wallet pickers, folded away in the wallet list,
/// with their transactions kept. Kept in iCloud key-value storage, as `Budget` is, so the CloudKit schema stays as
/// in 1.x. The App Group copy is for intents and widgets.
@MainActor @Observable final class WalletArchive {
    static let shared = WalletArchive()

    private nonisolated static let key = "wallets.archived"

    /// The archived wallets as last saved on this device, for code that runs outside the app's views.
    nonisolated static var stored: Set<UUID> {
        decode(UserDefaults.shared.stringArray(forKey: key))
    }

    private(set) var ids: Set<UUID>

    private let cloud = NSUbiquitousKeyValueStore.default

    private init() {
        guard !Persistence.isDemo else {
            self.ids = []
            return
        }
        cloud.synchronize()
        self.ids = Self
            .decode(cloud.array(forKey: Self.key) as? [String] ?? UserDefaults.shared.stringArray(forKey: Self.key))
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main,
        ) { _ in
            MainActor.assumeIsolated {
                let archive = WalletArchive.shared
                let ids = Self.decode(archive.cloud.array(forKey: Self.key) as? [String])
                guard ids != archive.ids else { return }
                archive.ids = ids
                UserDefaults.shared.set(ids.map(\.uuidString), forKey: Self.key)
                AppSync.refresh()
            }
        }
    }

    private nonisolated static func decode(_ strings: [String]?) -> Set<UUID> {
        Set((strings ?? []).compactMap(UUID.init(uuidString:)))
    }

    func contains(_ id: UUID) -> Bool { ids.contains(id) }

    func set(_ id: UUID, archived: Bool) {
        guard archived != ids.contains(id) else { return }
        if archived { ids.insert(id) } else { ids.remove(id) }
        guard !Persistence.isDemo else { return }
        let strings = ids.map(\.uuidString).sorted()
        cloud.set(strings, forKey: Self.key)
        cloud.synchronize()
        UserDefaults.shared.set(strings, forKey: Self.key)
        AppSync.refresh()
    }
}
