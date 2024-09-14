// WalletView.swift

import SwiftUI
import SwiftData

struct WalletView: View {
    private let wallet: Wallet?
    
    @State private var name = ""
    @State private var currency: DynamicCurrency = .usd
    @State private var balance: Double?
    @State private var isDefault = false
    @State private var walletIcon: DynamicWalletIcon?
    
    init(wallet: Wallet?) {
        self.wallet = wallet
        if let wallet {
            self._name = State(initialValue: wallet.name)
            self._balance = State(initialValue: wallet.balance)
            self._isDefault = State(initialValue: wallet.isDefault)
        }
    }
    
    @State private var showSelectIcon = false
    @State private var showSelectCurrency = false
    
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    @Query private var currencies: [DynamicCurrency]
    @Query private var walletIcons: [DynamicWalletIcon]
    
    @FocusState private var focused
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                row(name: "name") {
                    TextField("name", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($focused)
                        .onAppear {
                            if wallet == nil { focused = true }
                        }
                }
                
                Button {
                    showSelectCurrency = true
                } label: {
                    HStack {
                        Text("currency")
                        Spacer()
                        Text("\(currency.symbol ?? "") \(currency.currencyCode)")
                    }
                }
                .foregroundStyle(.primary)
                
                row(name: "balance") {
                    TextField("0", value: $balance, format: .number)
                        .keyboardType(.decimalPad)
                }
                
                Toggle("default", isOn: $isDefault)
                
                Button {
                    showSelectIcon = true
                } label: {
                    HStack {
                        Text("icon")
                        Spacer()
                        if let walletIcon {
                            WalletIconView(icon: walletIcon)
                        } else {
                            Text("select")
                                .foregroundStyle(Color.accentColor)
                                .fontWeight(.regular)
                        }
                    }
                }
                .foregroundStyle(.primary)
            }
            .listTopPadding()
            .multilineTextAlignment(.trailing)
            .bold()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("\(wallet == nil ? "add" : "edit") wallet")
            .sheet(isPresented: $showSelectIcon) {
                SelectWalletIconView(icon: $walletIcon)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showSelectCurrency) {
                SelectCurrencyView(currency: $currency)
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
                        .disabled(name.isEmpty)
                }
            }
        }
        .onAppear {
            if let currency = currencies.first(where: { $0.id == wallet?.currencyID }) {
                self.currency = currency
            }
            walletIcon = walletIcons.first(where: { $0.id == wallet?.iconID })
        }
    }
    
    func row(name: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack {
            Text(name)
            content()
        }
    }
    
    func save() {
        if isDefault {
            wallets.forEach { $0.isDefault = false }
        }
        
        if let wallet {
            context.edit(model: wallet) {
                $0.name = name
                $0.currencyID = currency.id
                $0.balance = balance ?? 0
                $0.isDefault = isDefault
                $0.iconID = walletIcon?.id
            }
        } else {
            context.add(
                model: Wallet(
                    name: name,
                    currencyID: currency.id,
                    balance: balance ?? 0,
                    isDefault: isDefault,
                    iconID: walletIcon?.id
                )
            )
        }
        dismiss()
    }
}

#Preview {
    WalletView(wallet: nil)
        .modelContainer(for: models, inMemory: true)
}
