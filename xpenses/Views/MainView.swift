// MainView.swift

import SwiftUI

struct MainView: View {
    @State private var showAnalyticsView = false
    @State private var showWalletsView = false
    @State private var showCategoriesView = false
    @State private var showAddTransaction = false
    @State private var showCurrenciesView = false
    @State private var showPaywallView = false
    @State private var showMailView = false
    @State private var editTransaction: WalletTransaction?
    @State private var editMode: EditMode = .inactive
    @State private var selectedTransactionsIDs = Set<WalletTransaction.ID>()
    @State private var query = ""
    @State private var isLoading = false
    
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var rates: Rates = .shared
    private var usdRates: [String: Double] { rates.usdRates }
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
                || (wallet?.name ?? "no wallet").lowercased().contains(query)
                || wallet?.filtered(query: query, currency: currency, icon: icon) ?? false
                || (category?.name ?? "no category").lowercased().contains(query)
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
                        Label("no transactions available", systemImage: "arrow.left.arrow.right.square")
                    } description: {
                        Text("create one with a plus button")
                    } actions: {
                        Button {
                            showAddTransaction = true
                        } label: {
                            Label("add transaction", systemImage: "plus")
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
                                    Text("tomorrow")
                                } else if calendar.isDateInToday(date) {
                                    Text("today")
                                } else if calendar.isDateInYesterday(date) {
                                    Text("yesterday")
                                } else {
                                    Text(date, style: .date)
                                }
                                
                                Spacer()
                                
                                let sum = sum(transactions)
                                Text("\(sum > 0 ? "+" : "")\(NumberFormatter.transaction.string(from: sum, code: "$"))")
                            }
                        }
                    }
                }
                .environment(\.editMode, $editMode)
                .contextMenu(forSelectionType: WalletTransaction.ID.self) { _ in
                    Button("deselect", systemImage: "circle") {
                        withAnimation {
                            editMode = .inactive
                        }
                    }
                    Button("delete", systemImage: "trash", role: .destructive) {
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
            .navigationTitle(isSubscribed ? "xpenses+" : "xpenses")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $query, prompt: "search transactions...")
            .sheet(isPresented: $showPaywallView) {
                PaywallView()
                    .presentationCornerRadius(30)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                guard !isSubscribed else { return }
                showPaywallView = true
            }
            .navigationDestination(item: $editTransaction) { transaction in
                TransactionView(transaction: transaction)
                    .presentationCornerRadius(30)
            }
            .navigationDestination(isPresented: $showAddTransaction) {
                TransactionView(transaction: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showCurrenciesView) {
                CurrenciesView()
            }
            .sheet(isPresented: $showMailView) {
                mailView
            }
            .navigationDestination(isPresented: $showAnalyticsView) {
                AnalyticsView()
            }
            .navigationDestination(isPresented: $showWalletsView) {
                WalletsView()
            }
            .navigationDestination(isPresented: $showCategoriesView) {
                CategoriesView()
            }
            .overlay(alignment: .bottomTrailing) {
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
                .padding()
            }
            .safeAreaInset(edge: .bottom) {
                if dataStore.example {
                    Button("remove example transactions") {
                        isLoading = true
                        Task.main(priority: .high) {
                            await modelActor.removeExampleTransactions()
                            isLoading = false
                            dataStore.example = false
                        }
                    }
                    .disabled(isLoading)
                    .animation(.default, value: isLoading)
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                    .background(.bar)
                } else if !isSubscribed {
                    Button("subscribe to xpenses+") {
                        showPaywallView = true
                    }
                    .bold()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                    .background(.bar)
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button(systemImage: editMode == .active ? "checkmark" : "pencil") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(transactions.isEmpty)
                    
                    if editMode != .active {
                        if !wallets.isEmpty {
                            Button(systemImage: "dollarsign") {
                                showCurrenciesView = true
                            }
                            .bold()
                        }
                        
                        Button(systemImage: "envelope") {
                            if MailView.canSendMail {
                                showMailView = true
                            } else {
                                mailView.sendMailByURL()
                            }
                        }
                        .bold()
                    }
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
                        if !transactions.isEmpty {
                            Button(systemImage: "chart.xyaxis.line") {
                                if isSubscribed {
                                    showAnalyticsView = true
                                } else {
                                    showPaywallView = true
                                }
                            }
                            .bold()
                        }
                        Button(systemImage: "bookmark") {
                            showCategoriesView = true
                        }
                        .bold()
                        Button(systemImage: "creditcard") {
                            showWalletsView = true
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
                showPaywallView = true
            }
        } label: {
            if transaction.type == .transfer {
                HStack(alignment: .top) {
                    CategoryIconView(systemImage: "arrow.triangle.swap")
                    
                    VStack(alignment: .leading) {
                        Text(transferWallet?.name ?? "no wallet")
                        Text(wallet?.name ?? "no wallet")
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
                            Text(category?.name ?? "no category")
                                .bold()
                            Spacer()
                            Text(transaction.displayAmount(code: walletCurrency?.shortCode ?? "$"))
                                .foregroundStyle(transaction.type == .income ? .green : .primary)
                        }
                        VStack(alignment: .leading) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Image(systemName: "creditcard")
                                    .frame(width: 22)
                                Text(wallet?.name ?? "no wallet")
                                Spacer()
                                if let walletCurrency,
                                   walletCurrency.shortCode != "$",
                                   let rate = usdRates[walletCurrency.currencyCode.lowercased()] {
                                    Text(transaction.displayAmountUSD(rate: rate))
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
                    showPaywallView = true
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
                Button("deselect", systemImage: "circle") {
                    withAnimation {
                        _ = selectedTransactionsIDs.remove(transaction.id)
                    }
                }
            } else {
                Button("select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = .active
                        selectedTransactionsIDs.insert(transaction.id)
                    }
                }
            }
            Button("edit", systemImage: "pencil") {
                if isSubscribed {
                    editTransaction = transaction
                } else {
                    showPaywallView = true
                }
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: transaction)
                }
            }
        }
    }
    
    var mailView: MailView {
        MailView(
            subject: "xpenses: suggestion/issue",
            toRecipients: ["levochkaaa@icloud.com"],
            body: ""
        )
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
            if transaction.type == .transfer {
                let transferWallet = wallets.first { $0.id == transaction.transferWalletID }
                let transferWalletCurrency = currencies.first { $0.id == transferWallet?.currencyID }
                if let transferWalletCurrency,
                   let transferRate = usdRates[transferWalletCurrency.currencyCode.lowercased()],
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

#Preview {
    MainView()
        .modelContainer(for: models, inMemory: true)
}
