// WalletView.swift

import SwiftUI
import SwiftData

struct WalletView: View {
    private let wallet: Wallet?
    
    @State private var name = ""
    @State private var currency: DynamicCurrency = .usd
    @State private var balance: Double?
    @State private var isDefault = false
    @State private var icon: DynamicWalletIcon?
    
    init(wallet: Wallet?) {
        self.wallet = wallet
        if let wallet {
            self._name = State(initialValue: wallet.name.localized)
            self._balance = State(initialValue: wallet.balance)
            self._isDefault = State(initialValue: wallet.isDefault)
        }
    }
    
    @State private var showSelectIcon = false
    @State private var showSelectCurrency = false
    
    @FocusState private var focused
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    private var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    private var currencies: [DynamicCurrency] { dataStore.currencies }
    private var icons: [DynamicWalletIcon] { dataStore.icons }
    
    var body: some View {
        NavigationStack {
            Form {
                row(name: "Name") {
                    TextField("Name", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($focused)
                        .onAppear {
                            if wallet == nil { focused = true }
                        }
                }
                
                Button {
                    if isSubscribed {
                        showSelectCurrency = true
                    } else {
                        Navigation.shared.present(.paywall(feature: .currencies))
                    }
                } label: {
                    HStack {
                        Text("Currency")
                        Spacer()
                        Text("\(currency.symbol ?? "") \(currency.currencyCode)")
                    }
                }
                .foregroundStyle(.primary)
                
                row(name: "Balance") {
                    TextField("0", value: $balance, format: .number)
                        .keyboardType(.decimalPad)
                }
                
                Toggle("Default", isOn: $isDefault)
                
                Button {
                    showSelectIcon = true
                } label: {
                    HStack {
                        Text("Icon")
                        Spacer()
                        if let icon {
                            WalletIconView(icon: icon)
                        } else {
                            Text("Select")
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
            .navigationTitle("\(wallet == nil ? "Add" : "Edit") wallet".localized)
            .sheet(isPresented: $showSelectIcon) {
                SelectWalletIconView(icon: $icon)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showSelectCurrency) {
                SelectCurrencyView(currency: $currency)
                    .presentationCornerRadius(30)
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
                        .disabled(name.isEmpty)
                }
            }
        }
        .onAppear {
            if let currency = currencies.first(where: { $0.id == wallet?.currencyID }) {
                self.currency = currency
            }
            icon = icons.first(where: { $0.id == wallet?.iconID })
        }
    }
    
    func row(name: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack {
            Text(name.localized)
            content()
        }
    }
    
    func save() {
        if isDefault {
            wallets.forEach { $0.isDefault = false }
        }
        
        if let wallet {
            Task.background {
                await modelActor.edit(model: wallet) {
                    $0.name = await name
                    $0.currencyID = await currency.id
                    $0.balance = await balance ?? 0
                    $0.isDefault = await isDefault
                    $0.iconID = await icon?.id
                }
            }
        } else {
            Task.background {
                await modelActor.add(
                    model: Wallet(
                        name: name,
                        currencyID: currency.id,
                        balance: balance ?? 0,
                        isDefault: isDefault,
                        iconID: icon?.id
                    )
                )
            }
        }
        dismiss()
    }
}

#Preview {
    WalletView(wallet: nil)
        .modelContainer(for: models, inMemory: true)
}
