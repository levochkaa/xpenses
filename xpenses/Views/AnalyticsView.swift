// AnalyticsView.swift

import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @State private var month: Month = .from(calendar.component(.month, from: .now))
    @State private var year: Int = calendar.component(.year, from: .now)
    @State private var transactionType: TransactionType = .expense
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var rates: Rates = .shared
    private var currentRates: [String: Double] { rates.currentRates }
    private var transactions: [WalletTransaction] {
        dataStore.transactions
            .sorted(by: { $0.timestamp > $1.timestamp })
            .filter { $0.type != .transfer }
    }
    private var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    private var categories: [(Category, Double)] {
        dataStore.categories.map { category in
            let transactions = currentTransactions.filter { $0.categoryID == category.id }
            let sum = sum(transactions)
            return (category, sum)
        }.sorted(by: { $0.1 < $1.1 })
    }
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
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if years.count > 1 {
                        Picker(selection: $year) {
                            ForEach(years, id: \.self) { year in
                                Text(year, format: .number)
                                    .tag(year)
                            }
                        }
                        .pickerStyle(.segmented)
                        .listRowSeparator(.hidden, edges: .bottom)
                    }
                    
                    if months.count > 1 {
                        Picker(selection: $month) {
                            ForEach(months) { month in
                                Text(calendar.shortMonthSymbols[month.number - 1])
                                    .tag(month)
                            }
                        }
                        .pickerStyle(.segmented)
                        .listRowSeparator(.hidden, edges: .bottom)
                    }
                    
                    Picker(selection: $transactionType) {
                        ForEach(TransactionType.allCases.filter { $0 != .transfer }) { type in
                            Text(type.name)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden, edges: .bottom)
                } header: {
                    Text("Filters")
                }
                
                Section {
                    ForEach(categories, id: \.0) { category, sum in
                        categoryView(category, sum: sum)
                    }
                    categoryView()
                } header: {
                    HStack {
                        Text("Categories")
                        Spacer()
                        sumText(currentTransactions)
                    }
                }
            }
            .navigationTitle("Analytics")
        }
        .onAppear {
            if let transaction = transactions.first {
                month = .from(calendar.component(.month, from: transaction.timestamp))
                year = calendar.component(.year, from: transaction.timestamp)
            }
        }
    }
    
    @ViewBuilder func categoryView(_ category: Category? = nil, sum: Double? = nil) -> some View {
        let transactions = currentTransactions.filter { $0.categoryID == category?.id }
        if !transactions.isEmpty {
            HStack {
                if let category {
                    CategoryIconView(icon: category.icon, color: category.color)
                } else {
                    CategoryIconView(icon: .creditcard)
                }
                Text((category?.name ?? "No category").localized)
                Spacer()
                sumText(transactions, sum: sum)
            }
        }
    }
    
    @ViewBuilder func sumText(_ transactions: [WalletTransaction], sum: Double? = nil) -> some View {
        let sum = sum ?? self.sum(transactions)
        Text("\(sum > 0 ? "+" : "")\(NumberFormatter.transaction.string(from: sum, code: rates.generalCurrency.shortCode))")
    }
    
    func sum(_ transactions: [WalletTransaction]) -> Double {
        var sum = 0.0
        for transaction in transactions {
            let wallet = wallets.first { $0.id == transaction.walletID }
            let currency = currencies.first { $0.id == wallet?.currencyID }
            guard let currency, let rate = currentRates[currency.currencyCode.lowercased()] else { continue }
            sum += transaction.rawAmount / rate
        }
        return sum
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: models, inMemory: true)
}
