// SelectCurrencyView.swift

import SwiftUI
import SwiftData

struct SelectCurrencyView: View {
    @Binding var currency: DynamicCurrency
    
    @State private var query = ""
    @State private var showAddCurrency = false
    @State private var editCurrency: DynamicCurrency?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    private var currencies: [DynamicCurrency] {
        let currencies = dataStore.currencies.sorted(by: { $0.name.localized < $1.name.localized })
        guard !query.isEmpty else { return currencies }
        return currencies.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            List(currencies) { currency in
                item(currency)
            }
            .listTopPadding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("Select currency")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search currencies...")
            .sheet(isPresented: $showAddCurrency) {
                CurrencyView(currency: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editCurrency) { currency in
                CurrencyView(currency: currency)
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
                    Button(systemImage: "plus") {
                        showAddCurrency = true
                    }
                    .bold()
                }
            }
        }
    }
    
    func item(_ currency: DynamicCurrency) -> some View {
        Button {
            withAnimation { self.currency = currency }
            dismiss()
        } label: {
            HStack {
                Text(currency.name.localized)
                Spacer()
                Text("\(currency.symbol ?? "") \(currency.currencyCode)")
            }
        }
        .foregroundStyle(.primary)
        .swipeActions(edge: .leading) {
            Button(systemImage: "pencil") {
                editCurrency = currency
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button(systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: currency)
                }
            }
        }
        .contextMenu {
            Button("Edit", systemImage: "pencil") {
                editCurrency = currency
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: currency)
                }
            }
        }
    }
}

#Preview {
    SelectCurrencyView(currency: .constant(.usd))
        .modelContainer(for: models, inMemory: true)
}
