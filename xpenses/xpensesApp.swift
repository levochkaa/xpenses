// xpensesApp.swift

import SwiftUI
import SwiftData

var screenSize: CGSize { UIScreen.main.bounds.size }
let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
let calendar: Calendar = .current
let topPaddingListConstant: CGFloat = -26
let models: [any PersistentModel.Type] = [Wallet.self, Category.self, WalletTransaction.self, DynamicCurrency.self]

@main
struct xpensesApp: App {
    @State var sharedModelContainer: ModelContainer
    
    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(
                for: Schema(models),
                configurations: ModelConfiguration(
                    isStoredInMemoryOnly: false,
                    allowsSave: true,
                    groupContainer: .automatic,
                    cloudKitDatabase: .automatic
                )
            )
        } catch {
            fatalError("\(error)")
        }
        _sharedModelContainer = .init(initialValue: container)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(sharedModelContainer)
    }
}
