// DataStore.swift

import SwiftUI
import SwiftData
import Observation

protocol DataModel: PersistentModel {}

@MainActor @Observable final class DataStore {
    static let shared = DataStore()
    
    var initialized = false
    var example: Bool {
        get {
            access(keyPath: \.example)
            return UserDefaults.shared.bool(forKey: "example")
        }
        set {
            withMutation(keyPath: \.example) {
                UserDefaults.shared.set(newValue, forKey: "example")
            }
        }
    }
    
    var wallets = [Wallet]()
    var categories = [Category]()
    var transactions = [WalletTransaction]()
    var currencies = [DynamicCurrency]()
    var icons = [DynamicWalletIcon]()
    
    func add(model: any DataModel) {
        switch model {
            case is Wallet: wallets.append(model as! Wallet)
            case is Category: categories.append(model as! Category)
            case is WalletTransaction: transactions.append(model as! WalletTransaction)
            case is DynamicCurrency: currencies.append(model as! DynamicCurrency)
            case is DynamicWalletIcon: icons.append(model as! DynamicWalletIcon)
            default: fatalError("This type of data isn't supported")
        }
    }
    
    func delete(model: any DataModel) {
        switch model {
            case is Wallet: wallets.removeAll(where: { $0 == model as! Wallet })
            case is Category: categories.removeAll(where: { $0 == model as! Category })
            case is WalletTransaction: transactions.removeAll(where: { $0 == model as! WalletTransaction })
            case is DynamicCurrency: currencies.removeAll(where: { $0 == model as! DynamicCurrency })
            case is DynamicWalletIcon: icons.removeAll(where: { $0 == model as! DynamicWalletIcon })
            default: fatalError("This type of data isn't supported")
        }
    }
}
