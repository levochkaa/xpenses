// AnalyticsView.swift

import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @State private var month: Month
    @State private var year: Int
    @State private var transactionType: TransactionType = .expense
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @Environment(\.dataStore) private var dataStore
    @Environment(\.usdRates) private var usdRates
    private var transactions: [WalletTransaction] {
        dataStore.transactions
            .sorted(by: { $0.timestamp > $1.timestamp })
            .filter { $0.type != .transfer }
    }
    private var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    private var categories: [Category] { dataStore.categories.sorted(by: { $0.order < $1.order }) }
    private var currencies: [DynamicCurrency] { dataStore.currencies }
    private var icons: [DynamicWalletIcon] { dataStore.icons }
    
    private var currentTransactions: [WalletTransaction] {
        transactions
            .filter { $0.month == month.number && $0.type == transactionType && $0.year == year }
    }
    
    private var months: [Month] {
        var months = Set<Int>()
        for transaction in transactions {
            if year == calendar.component(.year, from: transaction.timestamp) {
                months.insert(calendar.component(.month, from: transaction.timestamp))
            }
        }
        return Array(months).sorted().map { .from($0) }
    }
    
    private var years: [Int] {
        var years = Set<Int>()
        for transaction in transactions {
            years.insert(calendar.component(.year, from: transaction.timestamp))
        }
        return Array(years).sorted()
    }
    
    init() {
        if let transaction = DataStore.shared.transactions.last {
            _month = State(initialValue: .from(calendar.component(.month, from: transaction.timestamp)))
            _year = State(initialValue: calendar.component(.year, from: transaction.timestamp))
        } else {
            _month = State(initialValue: .from(calendar.component(.month, from: .now)))
            _year = State(initialValue: calendar.component(.year, from: .now))
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(selection: $year) {
                        ForEach(years, id: \.self) { year in
                            Text(year, format: .number)
                                .tag(year)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden, edges: .bottom)
                    
                    Picker(selection: $month) {
                        ForEach(months) { month in
                            Text(month.shortCode)
                                .tag(month)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden, edges: .bottom)
                    
                    Picker(selection: $transactionType) {
                        ForEach(TransactionType.allCases.filter { $0 != .transfer }) { type in
                            Text(type.name)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden, edges: .bottom)
                } header: {
                    Text("filters")
                }
                
                Section {
                    ForEach(categories) { category in
                        categoryView(category)
                    }
                    categoryView()
                } header: {
                    HStack {
                        Text("categories")
                        Spacer()
                        sumText(currentTransactions)
                    }
                }
            }
            .navigationTitle("analytics")
        }
    }
    
    @ViewBuilder func categoryView(_ category: Category? = nil) -> some View {
        let transactions = currentTransactions.filter { $0.categoryID == category?.id }
        if !transactions.isEmpty {
            HStack {
                if let category {
                    CategoryIconView(icon: category.icon, color: category.color)
                } else {
                    CategoryIconView(icon: .creditcard)
                }
                Text(category?.name ?? "no category")
                Spacer()
                sumText(transactions)
            }
        }
    }
    
    @ViewBuilder func sumText(_ transactions: [WalletTransaction]) -> some View {
        let sum = sum(transactions)
        Text("\(sum > 0 ? "+" : "")\(NumberFormatter.transaction.string(from: sum, code: "$"))")
    }
    
    func sum(_ transactions: [WalletTransaction]) -> Double {
        var sum = 0.0
        for transaction in transactions {
            let wallet = wallets.first { $0.id == transaction.walletID }
            let currency = currencies.first { $0.id == wallet?.currencyID }
            guard let currency, let rate = usdRates[currency.currencyCode.lowercased()] else { continue }
            sum += transaction.rawAmount / rate
        }
        return sum
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: models, inMemory: true)
}
