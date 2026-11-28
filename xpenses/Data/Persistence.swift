// Persistence.swift

import SwiftData
import SwiftUI

let calendar = Calendar.current

// MARK: - DataModel

/// Marker for the stored models.
protocol DataModel: PersistentModel {}

// MARK: - Persistence

enum Persistence {
    static let models: [any PersistentModel.Type] = [
        Wallet.self,
        Category.self,
        WalletTransaction.self,
        DynamicCurrency.self,
        DynamicWalletIcon.self,
    ]

    /// `-demo` launches with made-up data in memory, for screenshots. The real store stays untouched.
    static let isDemo = ProcessInfo.processInfo.arguments.contains("-demo")
    static let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    /// The same configuration as 1.x: the store lives in the App Group and mirrors to `iCloud.xpenses`.
    /// Changing it would move the store and lose users' data.
    @MainActor static let container: ModelContainer = {
        let inMemory = isDemo || isPreview
        do {
            let container = try ModelContainer(
                for: Schema(models),
                configurations: ModelConfiguration(
                    isStoredInMemoryOnly: inMemory,
                    allowsSave: true,
                    groupContainer: inMemory ? .none : .automatic,
                    cloudKitDatabase: inMemory ? .none : .automatic,
                ),
            )
            container.mainContext.autosaveEnabled = true
            if inMemory { DemoData.insert(into: container.mainContext) }
            return container
        } catch {
            fatalError("ModelContainer: \(error)")
        }
    }()

    @MainActor static var context: ModelContext { container.mainContext }

    @MainActor static func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            print("save: \(error)")
            DiagnosticsLog.shared.record("Save failed: \(DiagnosticsLog.describe(error))")
        }
    }
}
