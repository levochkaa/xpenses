// SelectCurrencyView.swift

import SwiftUI

struct SelectCurrencyView: View {
    @Binding var currency: Currency
    
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    
    private let currencies: [Currency] = .allCases
    private var filteredCurrencies: [Currency] {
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
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
    
    func item(_ currency: Currency) -> some View {
        Button {
            withAnimation { self.currency = currency }
            dismiss()
        } label: {
            HStack {
                Text(currency.name)
                Spacer()
                Text(currency.shortCode)
            }
        }
        .foregroundStyle(.primary)
    }
}

#Preview {
    SelectCurrencyView(currency: .constant(.usd))
        .modelContainer(for: models, inMemory: true)
}
