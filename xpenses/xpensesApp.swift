// xpensesApp.swift

import SwiftUI
import SwiftData
import Observation

var screenSize: CGSize { UIScreen.main.bounds.size }
let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
let calendar: Calendar = .current
let models: [any PersistentModel.Type] = [
    Wallet.self,
    Category.self,
    WalletTransaction.self,
    DynamicCurrency.self,
    DynamicWalletIcon.self
]

@main
struct xpensesApp: App {
    @State private var dataStore: DataStore = .shared
    
    init() {
        Rates.shared.initialize()
        Store.shared.initialize()
        Task.main(priority: .high) { await ModelActor.shared.initialize() }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(dataStore)
        }
    }
}
