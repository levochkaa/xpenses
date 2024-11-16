// MainView.swift

import SwiftUI

struct TransactionsView: View {
    @State private var showAddTransaction = false
    @State private var editTransaction: WalletTransaction?
    @State private var editMode: EditMode = .inactive
    @State private var selectedTransactionsIDs = Set<WalletTransaction.ID>()
    @State private var query = ""
    
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var rates: Rates = .shared
    private var currentRates: [String: Double] { rates.currentRates }
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    private var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    private var categories: [Category] { dataStore.categories.sorted(by: { $0.order < $1.order }) }
    private var currencies: [DynamicCurrency] { dataStore.currencies }
    private var icons: [DynamicWalletIcon] { dataStore.icons }
    private var transactions: [WalletTransaction] {
        let transactions = dataStore.transactions.sorted(by: { $0.timestamp > $1.timestamp })
        guard !query.isEmpty else { return transactions }
        let query = query.lowercased()
        return transactions
            .filter { trx in
                let wallet = wallets.first { $0.id == trx.walletID }
                let category = categories.first { $0.id == trx.categoryID }
                let currency = currencies.first(where: { $0.id == wallet?.currencyID })
                let icon = icons.first(where: { $0.id == wallet?.iconID })
                return trx.comment.lowercased().contains(query)
                || (wallet?.name ?? "No wallet").localized.lowercased().contains(query)
                || wallet?.filtered(query: query, currency: currency, icon: icon) ?? false
                || (category?.name ?? "No category").localized.lowercased().contains(query)
                || category?.filtered(query: query) ?? false
                || "\(trx.amount)".contains(query)
            }
    }
    private var dates: [(date: Date, transactions: [WalletTransaction])] {
        Dictionary(grouping: transactions, by: { $0.rawDate })
            .sorted(by: { $0.key > $1.key })
            .map { (date: $0, transactions: $1) }
    }
    
    var body: some View {
        NavigationStack {
            If(transactions.isEmpty) {
                ScrollView {
                    ContentUnavailableView {
                        Label("No transactions available", systemImage: "arrow.left.arrow.right.square")
                    } description: {
                        Text("Create one with a plus button")
                    } actions: {
                        Button {
                            showAddTransaction = true
                        } label: {
                            Label("Add transaction", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(height: screenSize.height / 1.5)
                }
            } else: {
                List(selection: $selectedTransactionsIDs) {
                    ForEach(dates, id: \.date) { date, transactions in
                        Section {
                            ForEach(transactions) { transaction in
                                item(transaction)
                            }
                        } header: {
                            HStack {
                                if calendar.isDateInTomorrow(date) {
                                    Text("Tomorrow")
                                } else if calendar.isDateInToday(date) {
                                    Text("Today")
                                } else if calendar.isDateInYesterday(date) {
                                    Text("Yesterday")
                                } else {
                                    Text(date, style: .date)
                                }
                                
                                Spacer()
                                
                                let sum = sum(transactions)
                                Text("\(sum > 0 ? "+" : "")\(NumberFormatter.transaction.string(from: sum, code: rates.generalCurrency.shortCode))")
                            }
                        }
                    }
                }
                .environment(\.editMode, $editMode)
                .contextMenu(forSelectionType: WalletTransaction.ID.self) { _ in
                    Button("Deselect", systemImage: "circle") {
                        withAnimation {
                            editMode = .inactive
                        }
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        Task.background {
                            let transactions = await transactions
                            await modelActor.delete(
                                models: selectedTransactionsIDs.compactMap { id in
                                    transactions.first { $0.id == id }
                                }
                            )
                            await main {
                                withAnimation {
                                    editMode = .inactive
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Transactions")
            .navigationBarTitleDisplayMode(.large)
            .background { SearchingTracker() }
            .searchable(text: $query, prompt: "Search transactions...")
            .sheet(item: $editTransaction) { transaction in
                TransactionView(transaction: transaction)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showAddTransaction) {
                TransactionView(transaction: nil)
                    .presentationCornerRadius(30)
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 0) {
                    SafeAreaInsetView()
                    Spacer(minLength: 0)
                    plusButton
                        .padding(dataStore.example || !isSubscribed ? .trailing : .horizontal)
                        .padding(.bottom, dataStore.example || !isSubscribed ? 6 : 10)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: editMode == .active ? "checkmark" : "pencil") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(transactions.isEmpty)
                }
                
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if editMode == .active {
                        Button(systemImage: "trash", role: .destructive) {
                            Task.background {
                                let transactions = await transactions
                                await modelActor.delete(
                                    models: selectedTransactionsIDs.compactMap { id in
                                        transactions.first { $0.id == id }
                                    }
                                )
                                await main {
                                    withAnimation {
                                        editMode = .inactive
                                    }
                                }
                            }
                        }
                        .bold()
                        .tint(.red)
                        .disabled(selectedTransactionsIDs.isEmpty)
                    } else {
                        Button(systemImage: "plus") {
                            showAddTransaction = true
                        }
                        .bold()
                    }
                }
            }
        }
    }
    
    @ViewBuilder func item(_ transaction: WalletTransaction) -> some View {
        let category = categories.first { $0.id == transaction.categoryID }
        let wallet = wallets.first { $0.id == transaction.walletID }
        let walletCurrency = currencies.first { $0.id == wallet?.currencyID }
        let transferWallet = wallets.first { $0.id == transaction.transferWalletID }
        let transferWalletCurrency = currencies.first { $0.id == transferWallet?.currencyID }
        Button {
            if isSubscribed {
                editTransaction = transaction
            } else {
                Navigation.shared.present(.paywall(feature: .edit))
            }
        } label: {
            if transaction.type == .transfer {
                HStack(alignment: .top) {
                    CategoryIconView(systemImage: "arrow.triangle.swap")
                    
                    VStack(alignment: .leading) {
                        Text((transferWallet?.name ?? "No wallet").localized)
                        Text((wallet?.name ?? "No wallet").localized)
                            .foregroundStyle(.gray)
                        if !transaction.comment.isEmpty {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Image(systemName: "pencil.line")
                                    .frame(width: 22)
                                Text(transaction.comment)
                            }
                            .foregroundStyle(.gray)
                        }
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        if transaction.transferAmount == transaction.amount {
                            Text(NumberFormatter.transaction.string(
                                from: transaction.transferAmount ?? 0,
                                code: transferWalletCurrency?.shortCode ?? "$"
                            ))
                        } else {
                            Text(transaction.displayTransferAmount(code: transferWalletCurrency?.shortCode ?? "$"))
                            Text(transaction.displayAmount(code: walletCurrency?.shortCode ?? "$"))
                                .foregroundStyle(.gray)
                        }
                    }
                }
            } else {
                HStack(alignment: .top) {
                    if let category {
                        CategoryIconView(icon: category.icon, color: category.color)
                    } else {
                        CategoryIconView(icon: .creditcard)
                    }
                    VStack(alignment: .leading) {
                        HStack(alignment: .top) {
                            Text((category?.name ?? "No category").localized)
                                .bold()
                            Spacer()
                            Text(transaction.displayAmount(code: walletCurrency?.shortCode ?? "$"))
                                .foregroundStyle(transaction.type == .income ? .green : .primary)
                        }
                        VStack(alignment: .leading) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Image(systemName: "creditcard")
                                    .frame(width: 22)
                                Text((wallet?.name ?? "No wallet").localized)
                                Spacer()
                                if let walletCurrency,
                                   walletCurrency.currencyCode.lowercased() != rates.generalCurrencyCode,
                                   let rate = currentRates[walletCurrency.currencyCode.lowercased()] {
                                    Text(transaction.displayAmount(code: rates.generalCurrency.shortCode, rate: rate))
                                }
                            }
                            if !transaction.comment.isEmpty {
                                HStack(alignment: .firstTextBaseline, spacing: 3) {
                                    Image(systemName: "pencil.line")
                                        .frame(width: 22)
                                    Text(transaction.comment)
                                }
                            }
                        }
                        .foregroundStyle(.gray)
                    }
                }
            }
        }
        .foregroundStyle(.primary)
        .swipeActions(edge: .leading) {
            Button(systemImage: "pencil") {
                if isSubscribed {
                    editTransaction = transaction
                } else {
                    Navigation.shared.present(.paywall(feature: .edit))
                }
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button(systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: transaction)
                }
            }
        }
        .contextMenu {
            if selectedTransactionsIDs.contains(transaction.id) {
                Button("Deselect", systemImage: "circle") {
                    withAnimation {
                        _ = selectedTransactionsIDs.remove(transaction.id)
                    }
                }
            } else {
                Button("Select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = .active
                        selectedTransactionsIDs.insert(transaction.id)
                    }
                }
            }
            Button("Edit", systemImage: "pencil") {
                if isSubscribed {
                    editTransaction = transaction
                } else {
                    Navigation.shared.present(.paywall(feature: .edit))
                }
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: transaction)
                }
            }
        }
    }
    
    var plusButton: some View {
        Button {
            showAddTransaction = true
        } label: {
            Circle()
                .frame(width: 58, height: 58)
                .overlay {
                    Image(systemName: "plus")
                        .bold()
                        .font(.title)
                        .foregroundStyle(.white)
                }
        }
    }
    
    @ViewBuilder func sumText(_ transactions: [WalletTransaction]) -> some View {
        let sum = sum(transactions)
        Text("\(sum > 0 ? "+" : "")\(NumberFormatter.transaction.string(from: sum, code: rates.generalCurrency.shortCode))")
    }
    
    func sum(_ transactions: [WalletTransaction]) -> Double {
        var sum = 0.0
        for transaction in transactions {
            let wallet = wallets.first { $0.id == transaction.walletID }
            let currency = currencies.first { $0.id == wallet?.currencyID }
            guard let currency, let rate = currentRates[currency.currencyCode.lowercased()] else { continue }
            if transaction.type == .transfer {
                let transferWallet = wallets.first { $0.id == transaction.transferWalletID }
                let transferWalletCurrency = currencies.first { $0.id == transferWallet?.currencyID }
                if let transferWalletCurrency,
                   let transferRate = currentRates[transferWalletCurrency.currencyCode.lowercased()],
                   let transferAmount = transaction.transferAmount {
                    sum -= transaction.amount / rate
                    sum += transferAmount / transferRate
                }
            } else {
                sum += transaction.rawAmount / rate
            }
        }
        return sum
    }
}

struct SearchingTracker: View {
    @Environment(\.isSearching) private var isSearching
    @Environment(\.dismissSearch) private var dismissSearch
    
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
    var body: some View {
        EmptyView().onChange(of: isSearching) { _, isSearching in
            guard isSearching, !isSubscribed else { return }
            dismissSearch()
            Navigation.shared.present(.paywall(feature: .search))
        }
    }
}

#Preview {
    MainView()
        .modelContainer(for: models, inMemory: true)
}
