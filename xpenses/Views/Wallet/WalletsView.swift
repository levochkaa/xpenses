// WalletsView.swift

import SwiftUI
import SwiftData

struct WalletsView: View {
    @State private var showAddWallet = false
    @State private var showCurrenciesView = false
    @State private var editWallet: Wallet?
    @State private var editMode: EditMode = .inactive
    @State private var selectedWalletsIDs = Set<Wallet.ID>()
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    private var wallets: [Wallet] {
        let wallets = dataStore.wallets.sorted(by: { $0.order < $1.order })
        guard !query.isEmpty else { return wallets }
        return wallets.filter { wallet in
            let currency = currencies.first(where: { $0.id == wallet.currencyID })
            let icon = icons.first(where: { $0.id == wallet.iconID })
            return wallet.filtered(query: query.lowercased(), currency: currency, icon: icon)
        }
    }
    private var currencies: [DynamicCurrency] { dataStore.currencies }
    private var icons: [DynamicWalletIcon] { dataStore.icons }
    
    var body: some View {
        NavigationStack {
            If(wallets.isEmpty) {
                ScrollView {
                    ContentUnavailableView {
                        Label("No wallets available", systemImage: "creditcard.viewfinder")
                    } description: {
                        Text("Create one with a plus button")
                    } actions: {
                        Button {
                            showAddWallet = true
                        } label: {
                            Label("Add wallet", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(height: screenSize.height / 1.5)
                }
            } else: {
                List(selection: $selectedWalletsIDs) {
                    ForEach(wallets) { wallet in
                        item(wallet)
                    }
                    .onMove { from, to in
                        var tempWallets = wallets
                        tempWallets.move(fromOffsets: from, toOffset: to)
                        tempWallets
                            .enumerated()
                            .forEach { index, temp in
                                wallets.first(where: { $0.id == temp.id })?.order = index
                            }
                    }
                }
                .environment(\.editMode, $editMode)
                .contextMenu(forSelectionType: Wallet.ID.self) { _ in
                    Button("Deselect", systemImage: "circle") {
                        withAnimation {
                            editMode = .inactive
                        }
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        Task.background {
                            let wallets = await wallets
                            await modelActor.delete(
                                models: selectedWalletsIDs.compactMap { id in
                                    wallets.first { $0.id == id }
                                }
                            )
                            await main {
                                withAnimation {
                                    editMode = .inactive
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Wallets")
            .searchable(text: $query, prompt: "Search wallets...")
            .sheet(item: $editWallet) { wallet in
                WalletView(wallet: wallet)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showAddWallet) {
                WalletView(wallet: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showCurrenciesView) {
                CurrenciesView()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: editMode == .active ? "checkmark" : "pencil") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(wallets.isEmpty)
                }
                
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if editMode == .active {
                        Button(systemImage: "trash", role: .destructive) {
                            Task.background {
                                let wallets = await wallets
                                await modelActor.delete(
                                    models: selectedWalletsIDs.compactMap { id in
                                        wallets.first { $0.id == id }
                                    }
                                )
                                await main {
                                    withAnimation {
                                        editMode = .inactive
                                    }
                                }
                            }
                        }
                        .bold()
                        .tint(.red)
                        .disabled(selectedWalletsIDs.isEmpty)
                    } else {
                        if !wallets.isEmpty {
                            Button(systemImage: "chart.pie") {
                                showCurrenciesView = true
                            }
                            .bold()
                        }
                        Button(systemImage: "plus") {
                            if wallets.count < 3 || isSubscribed {
                                showAddWallet = true
                            } else {
                                Navigation.shared.present(.paywall(feature: .limits))
                            }
                        }
                        .bold()
                    }
                }
            }
        }
    }
    
    @ViewBuilder func item(_ wallet: Wallet) -> some View {
        let currency = currencies.first(where: { $0.id == wallet.currencyID })
        let icon = icons.first(where: { $0.id == wallet.iconID })
        Button {
            editWallet = wallet
        } label: {
            HStack {
                if let icon {
                    WalletIconView(icon: icon)
                }
                Text(wallet.name.localized)
                if wallet.isDefault {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                }
                Spacer()
                Text(wallet.display(code: currency?.shortCode ?? "$"))
            }
        }
        .foregroundStyle(.primary)
        .swipeActions(edge: .leading) {
            Button(systemImage: "pencil") {
                editWallet = wallet
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button(systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: wallet)
                }
            }
        }
        .contextMenu {
            if selectedWalletsIDs.contains(wallet.id) {
                Button("Deselect", systemImage: "circle") {
                    withAnimation {
                        _ = selectedWalletsIDs.remove(wallet.id)
                    }
                }
            } else {
                Button("Select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = .active
                        selectedWalletsIDs.insert(wallet.id)
                    }
                }
            }
            Button("Edit", systemImage: "pencil") {
                editWallet = wallet
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: wallet)
                }
            }
        }
    }
}

#Preview {
    WalletsView()
        .modelContainer(for: models, inMemory: true)
}
