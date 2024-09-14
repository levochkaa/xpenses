// xpensesApp.swift

import SwiftUI
import SwiftData

var screenSize: CGSize { UIScreen.main.bounds.size }
let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
let calendar: Calendar = .current
let topPaddingListConstant: CGFloat = -26
let models: [any PersistentModel.Type] = [Wallet.self, Category.self, WalletTransaction.self, DynamicCurrency.self, DynamicWalletIcon.self]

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
        addDefaultCurrencies(container)
        addDefaultWalletIcons(container)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(sharedModelContainer)
    }
    
    func addDefaultCurrencies(_ container: ModelContainer) {
        var currencies: [DynamicCurrency] = []
        do {
            currencies = try container.mainContext.fetch(FetchDescriptor<DynamicCurrency>())
        } catch {
            print("fetching DynamicCurrency's: \(error)")
        }
        if !currencies.contains(where: { $0.id == DynamicCurrency.usd.id }) { container.mainContext.insert(DynamicCurrency.usd) }
        if !currencies.contains(where: { $0.id == DynamicCurrency.rub.id }) { container.mainContext.insert(DynamicCurrency.rub) }
        if !currencies.contains(where: { $0.id == DynamicCurrency.gel.id }) { container.mainContext.insert(DynamicCurrency.gel) }
        if !currencies.contains(where: { $0.id == DynamicCurrency.kgs.id }) { container.mainContext.insert(DynamicCurrency.kgs) }
        if !currencies.contains(where: { $0.id == DynamicCurrency.try.id }) { container.mainContext.insert(DynamicCurrency.try) }
        if !currencies.contains(where: { $0.id == DynamicCurrency.eur.id }) { container.mainContext.insert(DynamicCurrency.eur) }
        if !currencies.contains(where: { $0.id == DynamicCurrency.czk.id }) { container.mainContext.insert(DynamicCurrency.czk) }
    }
    
    func addDefaultWalletIcons(_ container: ModelContainer) {
        var walletIcons: [DynamicWalletIcon] = []
        
        do {
            walletIcons = try container.mainContext.fetch(FetchDescriptor<DynamicWalletIcon>())
        } catch {
            print("fetching DynamicWalletIcon's: \(error)")
        }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.tinkoff.id }) { container.mainContext.insert(DynamicWalletIcon.tinkoff) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.bakai.id }) { container.mainContext.insert(DynamicWalletIcon.bakai) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.binance.id }) { container.mainContext.insert(DynamicWalletIcon.binance) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.ozon.id }) { container.mainContext.insert(DynamicWalletIcon.ozon) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.qiwi.id }) { container.mainContext.insert(DynamicWalletIcon.qiwi) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.trust.id }) { container.mainContext.insert(DynamicWalletIcon.trust) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.cryptobot.id }) { container.mainContext.insert(DynamicWalletIcon.cryptobot) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.telegram.id }) { container.mainContext.insert(DynamicWalletIcon.telegram) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.ininal.id }) { container.mainContext.insert(DynamicWalletIcon.ininal) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.tonkeeper.id }) { container.mainContext.insert(DynamicWalletIcon.tonkeeper) }
        if !walletIcons.contains(where: { $0.id == DynamicWalletIcon.sberbank.id }) { container.mainContext.insert(DynamicWalletIcon.sberbank) }
    }
}
