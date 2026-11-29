// WalletEditor.swift

import PhotosUI
import SwiftData
import SwiftUI

// MARK: - WalletEditor

struct WalletEditor: View {
    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused
    @State private var name: String
    @State private var currency: DynamicCurrency?
    @State private var balance: String
    @State private var isDefault: Bool
    @State private var isArchived: Bool
    @State private var iconID: DynamicWalletIcon.ID?
    @State private var selectCurrency = false
    @State private var confirmDelete = false
    @State private var editingBalance = false

    let wallet: Wallet?

    init(wallet: Wallet?) {
        self.wallet = wallet
        _name = State(initialValue: wallet?.name.localized ?? "")
        _balance = State(initialValue: wallet.map { TransactionEditor.plain($0.balance) } ?? "")
        _isDefault = State(initialValue: wallet?.isDefault ?? false)
        _isArchived = State(initialValue: wallet.map { WalletArchive.shared.contains($0.id) } ?? false)
        _iconID = State(initialValue: wallet?.iconID)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        WalletTile(wallet: wallet, size: 72)
                            .overlay {
                                if let image = library.icons
                                    .first(where: { $0.id == iconID })
                                    .flatMap(WalletIconImages.image)
                                {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 72, height: 72)
                                        .clipShape(.rect(cornerRadius: 22, style: .continuous))
                                }
                            }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section {
                    TextField("Name", text: $name)
                        .focused($nameFocused)
                        .font(.body.weight(.semibold))
                    Button { selectCurrency = true } label: {
                        HStack {
                            Text("Currency").foregroundStyle(.primary)
                            Spacer()
                            Text(currency.map { "\($0.name.localized) · \($0.currencyCode)" } ?? "")
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let wallet {
                        // A change goes through the balance editor, which can record it as a correction.
                        Button { editingBalance = true } label: {
                            HStack {
                                Text("Balance").foregroundStyle(.primary)
                                Spacer()
                                Text(library.money(wallet.balance, wallet: wallet))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        HStack {
                            Text("Balance")
                            TextField("0", text: $balance)
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                        }
                    }
                    Toggle("Default wallet", isOn: $isDefault)
                    if wallet != nil {
                        Toggle("Archived", isOn: $isArchived)
                    }
                }
                Section("Icon") {
                    WalletIconPicker(selection: $iconID)
                }
                if let wallet {
                    Section {
                        Button("Delete wallet", role: .destructive) { confirmDelete = true }
                            .confirmationDialog(
                                "Delete \(wallet.name.localized)?",
                                isPresented: $confirmDelete,
                                titleVisibility: .visible,
                            ) {
                                Button("Delete wallet", role: .destructive) {
                                    Ledger.delete(wallet: wallet)
                                    dismiss()
                                }
                            }
                    }
                }
            }
            .navigationTitle(wallet == nil ? "New wallet" : "Edit wallet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .buttonStyle(.glassProminent)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || currency == nil)
                }
            }
            .sheet(isPresented: $selectCurrency) {
                SelectCurrencyView(selection: $currency)
            }
            .sheet(isPresented: $editingBalance) {
                if let wallet { BalanceEditor(wallet: wallet) }
            }
            .onAppear {
                currency = library.currency(of: wallet) ?? library.currencies.first(where: \.isGeneral) ?? library
                    .currencies
                    .first(where: { $0.id == "usd" })
                if wallet == nil { nameFocused = true }
            }
        }
    }

    private func save() {
        guard let currency else { return }
        let value = Double(balance.replacing(",", with: ".").replacing(" ", with: "")) ?? 0
        if isDefault { library.wallets.forEach { $0.isDefault = false } }
        if let wallet {
            if wallet.name.localized != name { wallet.name = name }
            wallet.currencyID = currency.id
            wallet.isDefault = isDefault
            wallet.iconID = iconID
            WalletArchive.shared.set(wallet.id, archived: isArchived)
        } else {
            Persistence.context.insert(Wallet(
                name: name,
                currencyID: currency.id,
                balance: value,
                isDefault: isDefault || library.wallets.isEmpty,
                iconID: iconID,
                order: (library.wallets.map(\.order).max() ?? -1) + 1,
            ))
        }
        Ledger.commit()
        dismiss()
    }
}

// MARK: - WalletIconPicker

/// Built-in bank logos plus the user's own images (xpenses+).
struct WalletIconPicker: View {
    @Binding var selection: DynamicWalletIcon.ID?

    @Environment(\.library) private var library
    @State private var item: PhotosPickerItem?
    @State private var router = Router.shared

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 12) {
            Button { selection = nil } label: {
                SymbolTile(symbol: "creditcard.fill", color: .brand, size: 48)
                    .overlay { ring(selection == nil) }
            }
            .buttonStyle(.plain)
            ForEach(library.icons) { icon in
                Button { selection = icon.id } label: {
                    (WalletIconImages.image(icon).map(Image.init(uiImage:))
                        ?? Image(systemName: "exclamationmark.triangle"))
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(.rect(cornerRadius: 14, style: .continuous))
                        .overlay { ring(selection == icon.id) }
                }
                .buttonStyle(.plain)
                .contextMenu {
                    if icon.imageName == nil {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            if selection == icon.id { selection = nil }
                            Persistence.context.delete(icon)
                            Ledger.commit()
                        }
                        .tint(.red)
                    }
                }
            }
            if Store.shared.isSubscribed {
                PhotosPicker(selection: $item, matching: .images) { addTile }
                    .buttonStyle(.plain)
            } else {
                Button { router.paywall = .icons } label: { addTile }
                    .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
        .onChange(of: item) { _, item in
            guard let item else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data),
                      let png = image.preparingThumbnail(of: CGSize(width: 180, height: 180))?.pngData()
                else { return }
                let icon = DynamicWalletIcon(name: String(localized: "Custom"), imageData: png)
                Persistence.context.insert(icon)
                Ledger.commit()
                selection = icon.id
                self.item = nil
            }
        }
    }

    private var addTile: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5]))
            .foregroundStyle(.secondary)
            .frame(width: 48, height: 48)
            .overlay { Image(systemName: "photo.badge.plus").foregroundStyle(.secondary) }
    }

    private func ring(_ on: Bool) -> some View {
        RoundedRectangle(cornerRadius: 17, style: .continuous)
            .stroke(Color.brand, lineWidth: on ? 3 : 0)
            .padding(-4)
    }
}
