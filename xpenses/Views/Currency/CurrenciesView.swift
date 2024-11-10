// CurrenciesView.swift

import SwiftUI

struct CurrenciesView: View {
    @State private var dataStore: DataStore = .shared
    @State private var rates: Rates = .shared
    private var currentRates: [String: Double] { rates.currentRates }
    private var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    private var categories: [Category] { dataStore.categories.sorted(by: { $0.order < $1.order }) }
    private var currencies: [DynamicCurrency] { dataStore.currencies }
    
    private var height: CGFloat { CGFloat(sums.count) * (20.33 + 20) + 100 }
    private var sums: [DynamicCurrency: Double] {
        var sums = [DynamicCurrency: Double]()
        for wallet in wallets {
            guard let currency = currencies.first(where: { $0.id == wallet.currencyID }) else { continue }
            if let amount = sums[currency] {
                sums[currency] = amount + wallet.balance
            } else {
                sums[currency] = wallet.balance
            }
        }
        return sums.filter { $1 != 0 }
    }
    
    var body: some View {
        List {
            Section {
                ForEach(Array(sums).sorted(by: { $0.0.name < $1.0.name }), id: \.0) { currency, amount in
                    HStack {
                        Text("\(currency.name.localized) \(currency.currencyCode)")
                        Spacer()
                        Text(NumberFormatter.transaction.string(from: amount, code: currency.shortCode))
                    }
                }
            } header: {
                HStack {
                    Text("Currencies")
                    Spacer()
                    Text(NumberFormatter.transaction.string(from: sum(wallets), code: rates.generalCurrency.shortCode))
                }
            }
        }
        .frame(height: height)
        .presentationDetents([.height(height)])
    }
    
    func sum(_ wallets: [Wallet]) -> Double {
        var sum = 0.0
        for wallet in wallets {
            let currency = currencies.first { $0.id == wallet.currencyID }
            guard let currency, let rate = currentRates[currency.currencyCode.lowercased()] else { continue }
            sum += wallet.balance / rate
        }
        return sum
    }
}
