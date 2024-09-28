// SumView.swift

import SwiftUI

struct SumView: View {
    @Environment(\.dataStore) private var dataStore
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
        return sums
    }
    
    var body: some View {
        List(Array(sums).sorted(by: { $0.0.name < $1.0.name }), id: \.0) { currency, amount in
            if amount != 0 {
                HStack {
                    Text("\(currency.name) \(currency.currencyCode)")
                    Spacer()
                    Text(NumberFormatter.transaction.string(from: amount, code: currency.shortCode))
                }
            }
        }
        .frame(height: height)
        .presentationDetents([.height(height)])
    }
}
