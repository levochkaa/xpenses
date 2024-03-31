// TransactionView.swift

import SwiftUI
import SwiftData

struct TransactionView: View {
    private let transaction: WalletTransaction?
    
    @State private var timestamp: Date = .now
    @State private var comment = ""
    @State private var category: Category?
    @State private var wallet: Wallet?
    @State private var amount: Double?
    @State private var type: TransactionType = .expense
    
    @State private var showSelectWallet = false
    @State private var showSelectCategory = false
    
    @FocusState private var focused: TransactionFocus?
    
    @Query(sort: \WalletTransaction.timestamp, order: .reverse) private var transactions: [WalletTransaction]
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    @Query private var categories: [Category]
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    init(transaction: WalletTransaction?) {
        self.transaction = transaction
        if let transaction {
            self._timestamp = State(initialValue: transaction.timestamp)
            self._comment = State(initialValue: transaction.comment)
            self._amount = State(initialValue: transaction.amount)
            self._type = State(initialValue: transaction.type)
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Picker(selection: $type) {
                    ForEach(TransactionType.allCases) { type in
                        Text(type.name)
                            .tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: type) {
                    withAnimation { category = nil }
                }
                
                HStack {
                    TextField("0", value: $amount, format: .number)
                        .keyboardType(.decimalPad)
                        .focused($focused, equals: .amount)
                        .onAppear {
                            if transaction == nil { focused = .amount }
                        }
                    
                    Text(wallet?.currency.shortCode ?? "$")
                }
                .font(.system(.title, design: .rounded, weight: .bold))
                .listRowSeparator(.hidden)
                
                Button {
                    showSelectWallet = true
                } label: {
                    HStack {
                        if let icon = wallet?.icon {
                            WalletIconView(icon: icon)
                        }
                        Text(wallet?.name ?? "wallet")
                        if wallet?.isDefault == true {
                            Image(systemName: "star.fill")
                                .foregroundStyle(.yellow)
                        }
                        Spacer()
                        if let wallet {
                            Text(wallet.displayBalance)
                        } else {
                            Text("select")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
                .foregroundStyle(.primary)
                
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
                
                DatePicker("date", selection: $timestamp, displayedComponents: .date)
                
                TextField("comment", text: $comment, axis: .vertical)
                    .multilineTextAlignment(.leading)
                    .focused($focused, equals: .comment)
                    .onSubmit {
                        comment += "\n"
                        focused = .comment
                    }
            }
            .padding(.top, topPaddingListConstant)
            .multilineTextAlignment(.trailing)
            .bold()
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showSelectWallet) {
                SelectWalletView(wallet: $wallet)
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
                
                ToolbarItem(placement: .principal) {
                    Text("\(transaction == nil ? "add" : "edit") transaction")
                        .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("save", action: save)
                        .bold()
                        .disabled(amount == nil || wallet == nil)
                }
            }
            .onAppear {
                if let wallet = wallets.first(where: { $0.isDefault }) {
                    self.wallet = wallet
                } else if let walletID = transactions.last?.walletID, 
                          let wallet = wallets.first(where: { $0.id == walletID }) {
                    self.wallet = wallet
                } else if let wallet = wallets.first {
                    self.wallet = wallet
                }
                if let transaction {
                    self.wallet = wallets.first { $0.id == transaction.walletID }
                    self.category = categories.first { $0.id == transaction.categoryID }
                }
            }
        }
    }
    
    func save() {
        guard let wallet, let amount else { return }
        if let transaction {
            context.edit(model: transaction) {
                $0.timestamp = timestamp
                $0.comment = comment
                $0.categoryID = category?.id
                $0.walletID = wallet.id
                $0.amount = amount
                $0.type = type
            }
        } else {
            let transaction = WalletTransaction(
                timestamp: timestamp,
                comment: comment,
                categoryID: category?.id,
                walletID: wallet.id,
                amount: amount,
                type: type
            )
            context.add(model: transaction)
            wallet.balance += transaction.rawAmount
        }
        dismiss()
    }
}

#Preview {
    TransactionView(transaction: nil)
        .modelContainer(for: models, inMemory: true)
}
