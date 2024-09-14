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
        
        do {
            let currencies = try container.mainContext.fetch(FetchDescriptor<DynamicCurrency>())
            if !currencies.contains(where: { $0.id == DynamicCurrency.usd.id }) {
                container.mainContext.insert(DynamicCurrency.usd)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.rub.id }) {
                container.mainContext.insert(DynamicCurrency.rub)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.gel.id }) {
                container.mainContext.insert(DynamicCurrency.gel)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.kgs.id }) {
                container.mainContext.insert(DynamicCurrency.kgs)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.try.id }) {
                container.mainContext.insert(DynamicCurrency.try)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.eur.id }) {
                container.mainContext.insert(DynamicCurrency.eur)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.czk.id }) {
                container.mainContext.insert(DynamicCurrency.czk)
            }
        } catch {
            print("fetching DynamicCurrency's: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(sharedModelContainer)
    }
}
