// ModelActor.swift

import SwiftUI
import SwiftData

actor ModelActor {
    static let shared = ModelActor()
    
    let container: ModelContainer
    let executor: DefaultSerialModelExecutor
    let context: ModelContext
    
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
            self.container = container
            
            let context = ModelContext(container)
            context.autosaveEnabled = true
            self.context = context
            
            self.executor = DefaultSerialModelExecutor(modelContext: context)
            
            let wallets = try context.fetch(FetchDescriptor<Wallet>())
            let categories = try context.fetch(FetchDescriptor<Category>())
            let transactions = try context.fetch(FetchDescriptor<WalletTransaction>())
            
            var currencies = try context.fetch(FetchDescriptor<DynamicCurrency>())
            func add(_ model: DynamicCurrency) {
                context.insert(model)
                currencies.append(model)
            }
            if !currencies.contains(where: { $0.id == DynamicCurrency.usd.id }) { add(DynamicCurrency.usd) }
            if !currencies.contains(where: { $0.id == DynamicCurrency.rub.id }) { add(DynamicCurrency.rub) }
            if !currencies.contains(where: { $0.id == DynamicCurrency.gel.id }) { add(DynamicCurrency.gel) }
            if !currencies.contains(where: { $0.id == DynamicCurrency.kgs.id }) { add(DynamicCurrency.kgs) }
            if !currencies.contains(where: { $0.id == DynamicCurrency.try.id }) { add(DynamicCurrency.try) }
            if !currencies.contains(where: { $0.id == DynamicCurrency.eur.id }) { add(DynamicCurrency.eur) }
            if !currencies.contains(where: { $0.id == DynamicCurrency.czk.id }) { add(DynamicCurrency.czk) }
            
            var icons = try context.fetch(FetchDescriptor<DynamicWalletIcon>())
            func add(_ model: DynamicWalletIcon) {
                context.insert(model)
                icons.append(model)
            }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.tinkoff.id }) { add(DynamicWalletIcon.tinkoff) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.bakai.id }) { add(DynamicWalletIcon.bakai) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.binance.id }) { add(DynamicWalletIcon.binance) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.ozon.id }) { add(DynamicWalletIcon.ozon) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.qiwi.id }) { add(DynamicWalletIcon.qiwi) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.trust.id }) { add(DynamicWalletIcon.trust) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.cryptobot.id }) { add(DynamicWalletIcon.cryptobot) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.telegram.id }) { add(DynamicWalletIcon.telegram) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.ininal.id }) { add(DynamicWalletIcon.ininal) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.tonkeeper.id }) { add(DynamicWalletIcon.tonkeeper) }
            if !icons.contains(where: { $0.id == DynamicWalletIcon.sberbank.id }) { add(DynamicWalletIcon.sberbank) }
            
            Task.main { [currencies, icons] in
                let dataStore: DataStore = .shared
                dataStore.wallets = wallets
                dataStore.categories = categories
                dataStore.transactions = transactions
                dataStore.currencies = currencies
                dataStore.icons = icons
            }
        } catch {
            fatalError("\(error)")
        }
    }
    
    func add(model: any DataModel) async {
        context.insert(model)
        saveIfNeeded()
        
        await main {
            withAnimation {
                DataStore.shared.add(model: model)
            }
        }
    }
    
    func edit<Model: DataModel>(model: Model, _ block: (Model) async -> Void) async {
        await block(model)
        saveIfNeeded()
    }
    
    func delete(model: any DataModel, save: Bool = true) async {
        context.delete(model)
        if save { saveIfNeeded() }
        
        await main {
            withAnimation {
                DataStore.shared.delete(model: model)
            }
        }
    }
    
    func delete(models: [any DataModel]) async {
        for model in models {
            await delete(model: model, save: false)
        }
        saveIfNeeded()
    }
    
    func saveIfNeeded() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            print("saving: \(error)")
        }
    }
}
