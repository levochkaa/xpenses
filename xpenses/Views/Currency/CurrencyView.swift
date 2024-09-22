// CurrencyView.swift

import SwiftUI

struct CurrencyView: View {
    private let currency: DynamicCurrency?
    
    @State var name = ""
    @State var currencyCode = "USD"
    @State var symbol = ""
    @State var abbreviation = ""
    
    init(currency: DynamicCurrency?) {
        self.currency = currency
        if let currency {
            self._name = State(initialValue: currency.name)
            self._currencyCode = State(initialValue: currency.currencyCode)
            self._symbol = State(initialValue: currency.symbol ?? "")
            self._abbreviation = State(initialValue: currency.abbreviation ?? "")
        }
    }
    
    @State private var showSelectIcon = false
    @State private var showSelectCurrency = false
    
    @FocusState private var focused
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @Environment(\.dataStore) private var dataStore
    var wallets: [Wallet] { dataStore.wallets.sorted(by: { $0.order < $1.order }) }
    var currencies: [DynamicCurrency] { dataStore.currencies }
    
    var body: some View {
        NavigationStack {
            Form {
                row(name: "name") {
                    TextField("name", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($focused)
                        .onAppear {
                            if currency == nil { focused = true }
                        }
                }
                
                row(name: "currency code") {
                    TextField("currency code", text: $currencyCode)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                
                row(name: "symbol") {
                    TextField("symbol", text: $symbol)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                
                row(name: "abbreviation") {
                    TextField("abbreviation", text: $abbreviation)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
            }
            .listTopPadding()
            .multilineTextAlignment(.trailing)
            .bold()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("\(currency == nil ? "add" : "edit") currency")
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
                        .disabled(name.isEmpty || currencyCode.isEmpty)
                }
            }
        }
    }
    
    func row(name: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack {
            Text(name)
            content()
        }
    }
    
    func save() {
        let symbol = symbol.isEmpty ? nil : symbol
        let abbreviation = abbreviation.isEmpty ? nil : abbreviation
        if let currency {
            Task.background {
                await modelActor.edit(model: currency) {
                    $0.name = await name
                    $0.currencyCode = await currencyCode
                    $0.symbol = symbol
                    $0.abbreviation = abbreviation
                }
            }
        } else {
            Task.background {
                await modelActor.add(
                    model: DynamicCurrency(
                        name: name,
                        currencyCode: currencyCode,
                        symbol: symbol,
                        abbreviation: abbreviation
                    )
                )
            }
        }
        dismiss()
    }
}

#Preview {
    CurrencyView(currency: nil)
        .modelContainer(for: models, inMemory: true)
}
