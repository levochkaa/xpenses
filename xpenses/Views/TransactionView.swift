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
    @State private var amountString = ""
    @State private var transferAmountString = ""
    @State private var type: TransactionType = .expense
    
    @State private var showSelectTransferWallet = false
    @State private var showSelectWallet = false
    @State private var showSelectCategory = false
    
    @FocusState private var focused: TransactionFocus?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    private var transactions: [WalletTransaction] { dataStore.transactions.sorted(by: { $0.timestamp > $1.timestamp }) }
    private var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    private var categories: [Category] { dataStore.categories.sorted(by: { $0.order < $1.order }) }
    private var currencies: [DynamicCurrency] { dataStore.currencies }
    private var icons: [DynamicWalletIcon] { dataStore.icons }
    
    private var amount: Double? { getAmount(from: amountString) }
    private var transferAmount: Double? { getAmount(from: transferAmountString) }
    private var currentAmountString: Binding<String> { focused == .transferAmount ? $transferAmountString : $amountString }
    private var transferCalculatorDisabled: Bool {  transferAmountString.last.map({ String($0) })?.isOperation ?? true }
    private var amountCalculatorDisabled: Bool { amountString.last.map({ String($0) })?.isOperation ?? true }
    private var currentCalculatorDisabled: Bool { focused == .transferAmount ? transferCalculatorDisabled : amountCalculatorDisabled }
    
    init(transaction: WalletTransaction?) {
        self.transaction = transaction
        if let transaction {
            self._timestamp = State(initialValue: transaction.timestamp)
            self._comment = State(initialValue: transaction.comment)
            self._amountString = State(initialValue: String(transaction.amount))
            self._transferAmountString = State(initialValue: String(transaction.transferAmount ?? 0))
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
                    
                    makeAmountView(value: $amountString, focus: .amount, wallet: wallet)
                    // Text(amount ?? 0, format: .number)
                    
                    makeWalletView(
                        name: "Wallet",
                        wallet: wallet,
                        showSelectWallet: $showSelectWallet
                    ) { wallet in
                        let currency = currencies.first(where: { $0.id == wallet.currencyID })
                        if let amount {
                            if let transactionAmount = transaction?.amount {
                                let amount = amount - transactionAmount
                                Text(wallet.display(type == .income ? amount : -amount, code: currency?.shortCode ?? "$"))
                            } else {
                                Text(wallet.display(type == .income ? amount : -amount, code: currency?.shortCode ?? "$"))
                            }
                        } else {
                            Text(wallet.display(code: currency?.shortCode ?? "$"))
                        }
                    }
                    
                    if type == .transfer {
                        makeWalletView(
                            name: "Transfer wallet",
                            wallet: transferWallet,
                            showSelectWallet: $showSelectTransferWallet
                        ) { wallet in
                            let currency = currencies.first(where: { $0.id == wallet.currencyID })
                            if let amount = transferAmount {
                                if let transactionAmount = transaction?.transferAmount {
                                    let amount = amount - transactionAmount
                                    Text(wallet.display(type == .expense ? -amount : amount, code: currency?.shortCode ?? "$"))
                                } else {
                                    Text(wallet.display(type == .expense ? -amount : amount, code: currency?.shortCode ?? "$"))
                                }
                            } else {
                                Text(wallet.display(code: currency?.shortCode ?? "$"))
                            }
                        }
                        .listRowSeparator(.hidden, edges: .bottom)
                        
                        makeAmountView(value: $transferAmountString, focus: .transferAmount, wallet: transferWallet)
                            .onChange(of: transferWallet) { oldTransferWallet, newTransferWallet in
                                guard newTransferWallet == wallet else { return }
                                wallet = oldTransferWallet
                                (transferAmountString, amountString) = (amountString, transferAmountString)
                            }
                            .onChange(of: wallet) { oldWallet, newWallet in
                                guard newWallet == transferWallet else { return }
                                transferWallet = oldWallet
                                (transferAmountString, amountString) = (amountString, transferAmountString)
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
                                Text((category?.name ?? "Category").localized)
                                Spacer()
                                if category == nil {
                                    Text("Select")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                    
                    DatePicker("Date", selection: $timestamp, displayedComponents: .date)
                    
                    TextField("Comment", text: $comment, axis: .vertical)
                        .multilineTextAlignment(.leading)
                        .focused($focused, equals: .comment)
                        .onSubmit {
                            comment += "\n"
                            focused = .comment
                        }
                } header: {
                    Text("Other")
                }
            }
            .listTopPadding()
            .multilineTextAlignment(.leading)
            .bold()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("\(transaction == nil ? "Add" : "Edit") transaction".localized)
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
            .safeAreaInset(edge: .bottom) {
                if let focused, focused != .comment {
                    let disabled = currentCalculatorDisabled
                    HStack(spacing: 10) {
                        keyboardButton(icon: "plus.circle") {
                            currentAmountString.wrappedValue += .plus
                        }
                        keyboardButton(icon: "minus.circle") {
                            currentAmountString.wrappedValue += .minus
                        }
                    }
                    .disabled(disabled)
                    .padding(.horizontal, 10)
                    .foregroundStyle(disabled ? Color.secondary : Color.primary)
                    .font(.title)
                    .padding(.bottom, 5)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: "xmark") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "checkmark", action: save)
                        .bold()
                        .disabled(
                            type == .transfer
                                ? transferAmount == nil || transferWallet == nil || transferCalculatorDisabled
                                    || amount == nil || wallet == nil || amountCalculatorDisabled
                                : amount == nil || wallet == nil || amountCalculatorDisabled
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
    
    func keyboardButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .clipShape(.rect(cornerRadius: 30))
        }
    }
    
    @ViewBuilder func makeAmountView(
        value: Binding<String>,
        focus: TransactionFocus,
        wallet: Wallet?
    ) -> some View {
        let walletCurrency = currencies.first { $0.id == wallet?.currencyID }
        HStack {
            Text(walletCurrency?.shortCode ?? "$")
            
            TextField("0", text: value)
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
        let icon = icons.first(where: { $0.id == wallet?.iconID })
        Button {
            showSelectWallet.wrappedValue = true
        } label: {
            HStack {
                if let icon {
                    WalletIconView(icon: icon)
                }
                Text((wallet?.name ?? name).localized)
                if wallet?.isDefault == true {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                }
                Spacer()
                if let wallet {
                    amount(wallet)
                } else {
                    Text("Select")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .foregroundStyle(.primary)
    }
    
    private func getAmount(from string: String) -> Double? {
        let string = string.replacingOccurrences(of: ",", with: ".")
        var numbers = string
            .components(separatedBy: [.plus, .minus])
            .compactMap { Double($0) }
            .reversed() as [Double]
        let operations = string.filter { String($0).isOperation }
        var result = numbers.popLast() ?? 0
        for operation in operations {
            switch operation {
                case .plus: result += numbers.popLast() ?? 0
                case .minus: result -= numbers.popLast() ?? 0
                default: break
            }
        }
        return result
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
            
            Task.background {
                await modelActor.edit(model: transaction) {
                    $0.timestamp = await timestamp
                    $0.comment = await comment
                    $0.categoryID = await category?.id
                    $0.walletID = wallet.id
                    $0.transferWalletID = await transferWallet?.id
                    $0.amount = amount
                    $0.transferAmount = await transferAmount
                    $0.type = await type
                }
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
            Task.background {
                await modelActor.add(model: transaction)
            }
        }
        dismiss()
    }
}

#Preview {
    TransactionView(transaction: nil)
        .modelContainer(for: models, inMemory: true)
}
