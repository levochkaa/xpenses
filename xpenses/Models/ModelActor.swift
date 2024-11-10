// ModelActor.swift

import SwiftUI
import SwiftData

// @ModelActor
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
        } catch {
            fatalError("\(error)")
        }
    }
    
    func initialize() async {
        do {
            let wallets = try context.fetch(FetchDescriptor<Wallet>())
            let categories = try context.fetch(FetchDescriptor<Category>())
            let transactions = try context.fetch(FetchDescriptor<WalletTransaction>())
            let currencies = try context.fetch(FetchDescriptor<DynamicCurrency>())
            let icons = try context.fetch(FetchDescriptor<DynamicWalletIcon>())
            
            await Rates.shared.initialize(using: currencies.first(where: { $0.isGeneral }) ?? .usd)
            
            await main {
                let dataStore: DataStore = .shared
                dataStore.wallets = wallets
                dataStore.categories = categories
                dataStore.transactions = transactions
                dataStore.currencies = currencies
                dataStore.icons = icons
            }
        } catch {
            print("error fetching data: \(error)")
        }
        await main {
            DataStore.shared.initialized = true
        }
    }
    
    func addDefaultData() async {
        for currency in [DynamicCurrency].default {
            await add(model: currency, save: false)
        }
        
        for icon in [DynamicWalletIcon].default {
            await add(model: icon, save: false)
        }
        
        for category in [Category].default {
            await add(model: category, save: false)
        }
        
        for wallet in [Wallet].default {
            await add(model: wallet, save: false)
        }
        
        saveIfNeeded()
    }
    
    func addExampleTransactions() async {
        for transaction in [WalletTransaction].example {
            await add(model: transaction, save: false)
        }
        
        saveIfNeeded()
    }
    
    func removeExampleTransactions() async {
        let dataStore: DataStore = await .shared
        await delete(models: dataStore.transactions.filter(\.example), save: false)
        saveIfNeeded()
    }
    
    func add(model: any DataModel, save: Bool = true) async {
        context.insert(model)
        if save { saveIfNeeded() }
        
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
    
    func delete(models: [any DataModel], save: Bool = true) async {
        for model in models {
            await delete(model: model, save: false)
        }
        if save { saveIfNeeded() }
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
