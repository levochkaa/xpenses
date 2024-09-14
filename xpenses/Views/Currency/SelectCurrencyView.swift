// SelectCurrencyView.swift

import SwiftUI
import SwiftData

struct SelectCurrencyView: View {
    @Binding var currency: DynamicCurrency
    
    @State private var query = ""
    @State private var showAddCurrency = false
    @State private var editCurrency: DynamicCurrency?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    
    @Query private var currencies: [DynamicCurrency]
    private var filteredCurrencies: [DynamicCurrency] {
        guard !query.isEmpty else { return currencies }
        return currencies.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            List(filteredCurrencies) { currency in
                item(currency)
            }
            .listTopPadding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("select currency")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "search currencies...")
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
                    Button("cancel") {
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
                Text(currency.name)
                Spacer()
                if let symbol = currency.symbol {
                    Text(symbol)
                }
                Text(currency.currencyCode)
            }
        }
        .foregroundStyle(.primary)
        .swipeActions(edge: .leading) {
            Button("edit", systemImage: "pencil") {
                editCurrency = currency
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: currency)
            }
        }
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editCurrency = currency
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: currency)
            }
        }
    }
}

#Preview {
    SelectCurrencyView(currency: .constant(.usd))
        .modelContainer(for: models, inMemory: true)
}
