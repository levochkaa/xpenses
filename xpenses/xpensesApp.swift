// xpensesApp.swift

import SwiftUI
import SwiftData

let topPaddingListConstant: CGFloat = -26
let models: [any PersistentModel.Type] = [Wallet.self, Category.self, WalletTransaction.self]
let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
let calendar: Calendar = .current

@main
struct xpensesApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema(models)
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(sharedModelContainer)
    }
}
