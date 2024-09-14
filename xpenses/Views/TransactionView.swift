// TransactionView.swift

import SwiftUI
import SwiftData

struct TransactionView: View {
    private let transaction: WalletTransaction?
    
    @State private var timestamp: Date = .now
    @State private var comment = ""
    @State private var category: Category?
    @State private var wallet: Wallet?
    @State private var transferWallet: Wallet?
    @State private var amount: Double?
    @State private var transferAmount: Double?
    @State private var type: TransactionType = .expense
    
    @State private var showSelectTransferWallet = false
    @State private var showSelectWallet = false
    @State private var showSelectCategory = false
    
    @FocusState private var focused: TransactionFocus?
    
    @Query(sort: \WalletTransaction.timestamp, order: .reverse) private var transactions: [WalletTransaction]
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    @Query(sort: \Category.order) private var categories: [Category]
    @Query private var currencies: [DynamicCurrency]
    @Query private var walletIcons: [DynamicWalletIcon]
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    init(transaction: WalletTransaction?) {
        self.transaction = transaction
        if let transaction {
            self._timestamp = State(initialValue: transaction.timestamp)
            self._comment = State(initialValue: transaction.comment)
            self._amount = State(initialValue: transaction.amount)
            self._transferAmount = State(initialValue: transaction.transferAmount)
            self._type = State(initialValue: transaction.type)
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if transaction == nil {
                        Picker(selection: $type) {
                            ForEach(TransactionType.allCases) { type in
                                Text(type.name)
                                    .tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                        .listRowSeparator(.hidden, edges: .bottom)
                        .onChange(of: type) {
                            withAnimation { category = nil }
                        }
                    }
                    
                    makeAmountView(value: $amount, focus: .amount, wallet: wallet)
                    
                    makeWalletView(
                        name: "wallet",
                        wallet: wallet,
                        showSelectWallet: $showSelectWallet
                    ) { wallet in
                        let currency = currencies.first(where: { $0.id == wallet.currencyID })
                        if let amount {
                            if let transactionAmount = transaction?.amount {
                                let amount = amount - transactionAmount
                                Text(wallet.display(type == .income ? amount : -amount, code: currency?.currencyCode ?? "USD"))
                            } else {
                                Text(wallet.display(type == .income ? amount : -amount, code: currency?.currencyCode ?? "USD"))
                            }
                        } else {
                            Text(wallet.display(code: currency?.currencyCode ?? "USD"))
                        }
                    }
                    
                    if type == .transfer {
                        makeWalletView(
                            name: "transfer wallet",
                            wallet: transferWallet,
                            showSelectWallet: $showSelectTransferWallet
                        ) { wallet in
                            let currency = currencies.first(where: { $0.id == wallet.currencyID })
                            if let amount = transferAmount {
                                if let transactionAmount = transaction?.transferAmount {
                                    let amount = amount - transactionAmount
                                    Text(wallet.display(type == .expense ? -amount : amount, code: currency?.currencyCode ?? "USD"))
                                } else {
                                    Text(wallet.display(type == .expense ? -amount : amount, code: currency?.currencyCode ?? "USD"))
                                }
                            } else {
                                Text(wallet.display(code: currency?.currencyCode ?? "USD"))
                            }
                        }
                        .listRowSeparator(.hidden, edges: .bottom)
                        
                        makeAmountView(value: $transferAmount, focus: .transferAmount, wallet: transferWallet)
                            .onChange(of: transferWallet) { oldTransferWallet, newTransferWallet in
                                guard newTransferWallet == wallet else { return }
                                wallet = oldTransferWallet
                                (transferAmount, amount) = (amount, transferAmount)
                            }
                            .onChange(of: wallet) { oldWallet, newWallet in
                                guard newWallet == transferWallet else { return }
                                transferWallet = oldWallet
                                (transferAmount, amount) = (amount, transferAmount)
                            }
                    }
                }
                
                Section {
                    if type != .transfer {
                        Button {
                            showSelectCategory = true
                        } label: {
                            HStack {
                                if let category {
                                    CategoryIconView(icon: category.icon, color: category.color)
                                }
                                Text(category?.name ?? "category")
                                Spacer()
                                if category == nil {
                                    Text("select")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                    
                    DatePicker("date", selection: $timestamp, displayedComponents: .date)
                    
                    TextField("comment", text: $comment, axis: .vertical)
                        .multilineTextAlignment(.leading)
                        .focused($focused, equals: .comment)
                        .onSubmit {
                            comment += "\n"
                            focused = .comment
                        }
                } header: {
                    Text("other")
                }
            }
            .listTopPadding()
            .multilineTextAlignment(.leading)
            .bold()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("\(transaction == nil ? "add" : "edit") transaction")
            .sheet(isPresented: $showSelectWallet) {
                SelectWalletView(wallet: $wallet)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showSelectTransferWallet) {
                SelectWalletView(wallet: $transferWallet)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showSelectCategory) {
                SelectCategoryView(category: $category, type: type)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("save", action: save)
                        .bold()
                        .disabled(
                            type == .transfer
                                ? transferAmount == nil || transferWallet == nil || amount == nil || wallet == nil
                                : amount == nil || wallet == nil
                        )
                }
            }
            .onAppear {
                if transaction == nil { focused = .amount }
                
                if let wallet = wallets.first(where: { $0.isDefault }) {
                    self.wallet = wallet
                } else if let walletID = transactions.first?.walletID, let wallet = wallets.first(where: { $0.id == walletID }) {
                    self.wallet = wallet
                } else {
                    self.wallet = wallets.first
                }
                
                if let transaction {
                    self.wallet = wallets.first { $0.id == transaction.walletID }
                    self.category = categories.first { $0.id == transaction.categoryID }
                    self.transferWallet = wallets.first { $0.id == transaction.transferWalletID }
                }
            }
        }
    }
    
    @ViewBuilder func makeAmountView(
        value: Binding<Double?>,
        focus: TransactionFocus,
        wallet: Wallet?
    ) -> some View {
        let walletCurrency = currencies.first { $0.id == wallet?.currencyID }
        HStack {
            Text(walletCurrency?.shortCode ?? "$")
            
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .focused($focused, equals: focus)
        }
        .font(.system(.title, design: .rounded, weight: .bold))
        .listRowSeparator(.hidden, edges: .bottom)
    }
    
    @ViewBuilder func makeWalletView<Amount: View>(
        name: String,
        wallet: Wallet?,
        showSelectWallet: Binding<Bool>,
        @ViewBuilder amount: (Wallet) -> Amount
    ) -> some View {
        let walletIcon = walletIcons.first(where: { $0.id == wallet?.iconID })
        Button {
            showSelectWallet.wrappedValue = true
        } label: {
            HStack {
                if let walletIcon {
                    WalletIconView(icon: walletIcon)
                }
                Text(wallet?.name ?? name)
                if wallet?.isDefault == true {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                }
                Spacer()
                if let wallet {
                    amount(wallet)
                } else {
                    Text("select")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .foregroundStyle(.primary)
    }
    
    func save() {
        guard let wallet, let amount else { return }
        if let transaction {
            let prevTrxWallet = wallets.first(where: { $0.id == transaction.walletID })
            if type == .transfer {
                prevTrxWallet?.balance += transaction.rawAmount
                wallet.balance -= WalletTransaction.rawAmount(type: type, amount: amount)
            } else {
                prevTrxWallet?.balance -= transaction.rawAmount
                wallet.balance += WalletTransaction.rawAmount(type: type, amount: amount)
            }
            
            if let transferAmount = transaction.transferAmount {
                let prevTrxTransferWallet = wallets.first(where: { $0.id == transaction.transferWalletID })
                prevTrxTransferWallet?.balance -= transferAmount
            }
            if let transferAmount {
                transferWallet?.balance += transferAmount
            }
            
            context.edit(model: transaction) {
                $0.timestamp = timestamp
                $0.comment = comment
                $0.categoryID = category?.id
                $0.walletID = wallet.id
                $0.transferWalletID = transferWallet?.id
                $0.amount = amount
                $0.transferAmount = transferAmount
                $0.type = type
            }
        } else {
            let transaction = WalletTransaction(
                timestamp: timestamp,
                comment: comment,
                categoryID: category?.id,
                walletID: wallet.id,
                transferWalletID: transferWallet?.id,
                amount: amount,
                transferAmount: transferAmount ?? 0,
                type: type
            )
            if let transferWallet, let transferAmount {
                wallet.balance -= transaction.amount
                transferWallet.balance += transferAmount
            } else {
                wallet.balance += transaction.rawAmount
            }
            context.add(model: transaction)
        }
        dismiss()
    }
}

#Preview {
    TransactionView(transaction: nil)
        .modelContainer(for: models, inMemory: true)
}
