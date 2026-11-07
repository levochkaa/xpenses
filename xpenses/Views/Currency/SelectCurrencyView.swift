// SelectCurrencyView.swift

import SwiftData
import SwiftUI

// MARK: - SelectCurrencyView

struct SelectCurrencyView: View {
    @Binding var selection: DynamicCurrency?

    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var addCurrency = false
    @State private var router = Router.shared

    /// The region's currency and a few common ones first.
    private var popular: [DynamicCurrency] {
        let local = Locale.current.currency?.identifier.lowercased()
        let ids = [local, "usd", "eur", "usdt", "btc"].compactMap(\.self)
        var seen = Set<String>()
        return ids.compactMap { id in
            guard seen.insert(id).inserted else { return nil }
            return library.currencies.first(where: { $0.id == id })
        }
    }

    private var all: [DynamicCurrency] {
        let sorted = library.currencies.sorted { $0.name.localized < $1.name.localized }
        let query = query.lowercased()
        guard !query.isEmpty else { return sorted }
        return sorted.filter { $0.filtered(query: query) }
    }

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty, !popular.isEmpty {
                    Section("Popular") {
                        ForEach(popular) { row($0) }
                    }
                }
                Section(query.isEmpty ? "All currencies" : "Results") {
                    ForEach(all) { row($0) }
                }
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search 300+ currencies",
            )
            .navigationTitle("Currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add currency", systemImage: "plus") {
                        if router.require(.currencies) { addCurrency = true }
                    }
                }
            }
            .sheet(isPresented: $addCurrency) { CurrencyEditor() }
        }
    }

    private func row(_ currency: DynamicCurrency) -> some View {
        Button {
            selection = currency
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Text(currency.symbol ?? String(currency.currencyCode.prefix(1)))
                    .font(.headline)
                    .frame(width: 36, height: 36)
                    .background(Color.brand.opacity(0.12), in: .rect(cornerRadius: 10, style: .continuous))
                    .foregroundStyle(Color.brand)
                    .minimumScaleFactor(0.5)
                VStack(alignment: .leading, spacing: 1) {
                    Text(currency.name.localized).foregroundStyle(.primary)
                    Text(currency.currencyCode).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if currency.id == selection?.id {
                    Image(systemName: "checkmark").font(.body.weight(.semibold)).foregroundStyle(Color.brand)
                }
            }
        }
    }
}

// MARK: - CurrencyEditor

struct CurrencyEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var code = ""
    @State private var symbol = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("Code, e.g. SOL", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                TextField("Symbol (optional)", text: $symbol)
            }
            .navigationTitle("New currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark") {
                        let code = code.trimmingCharacters(in: .whitespaces).uppercased()
                        Persistence.context.insert(DynamicCurrency(
                            code.lowercased(),
                            name: name,
                            currencyCode: code,
                            symbol: symbol.isEmpty ? nil : symbol,
                            abbreviation: nil,
                        ))
                        Ledger.commit()
                        dismiss()
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(name.isEmpty || code.isEmpty)
                }
            }
        }
    }
}
