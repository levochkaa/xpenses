// WalletsView.swift

import SwiftUI
import SwiftData

struct WalletsView: View {
    @State private var showAddWallet = false
    @State private var editWallet: Wallet?
    @State private var editMode: EditMode = .inactive
    @State private var selectedWalletsIDs = Set<Wallet.ID>()
    @State private var query = ""
    
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    @Query private var currencies: [DynamicCurrency]
    @Query private var walletIcons: [DynamicWalletIcon]
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    var filteredWallets: [Wallet] {
        guard !query.isEmpty else { return wallets }
        return wallets.filter { wallet in
            let currency = currencies.first(where: { $0.id == wallet.currencyID })
            let walletIcon = walletIcons.first(where: { $0.id == wallet.iconID })
            return wallet.filtered(query: query.lowercased(), currency: currency, icon: walletIcon)
        }
    }
    
    var body: some View {
        NavigationStack {
            If(wallets.isEmpty) {
                ScrollView {
                    ContentUnavailableView {
                        Label("no wallets available", systemImage: "creditcard.viewfinder")
                    } description: {
                        Text("create one with a plus button")
                    } actions: {
                        Button {
                            showAddWallet = true
                        } label: {
                            Label("add wallet", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(height: screenSize.height / 1.5)
                }
            } else: {
                List(selection: $selectedWalletsIDs) {
                    ForEach(filteredWallets) { wallet in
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
                    Button("deselect", systemImage: "circle") {
                        withAnimation {
                            editMode = .inactive
                        }
                    }
                    Button("delete", systemImage: "trash", role: .destructive) {
                        context.delete(
                            models: selectedWalletsIDs.compactMap { id in
                                wallets.first { $0.id == id }
                            }
                        )
                        withAnimation {
                            editMode = .inactive
                        }
                    }
                }
            }
            .navigationTitle("wallets")
            .searchable(text: $query, prompt: "search wallets...")
            .sheet(item: $editWallet) { wallet in
                WalletView(wallet: wallet)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showAddWallet) {
                WalletView(wallet: nil)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(editMode == .active ? "done" : "edit") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(wallets.isEmpty)
                    
                    if editMode == .active {
                        Button("delete", role: .destructive) {
                            context.delete(
                                models: selectedWalletsIDs.compactMap { id in
                                    wallets.first { $0.id == id }
                                }
                            )
                            withAnimation {
                                editMode = .inactive
                            }
                        }
                        .bold()
                        .tint(.red)
                        .disabled(selectedWalletsIDs.isEmpty)
                    } else {
                        Button(systemImage: "plus") {
                            showAddWallet = true
                        }
                        .bold()
                    }
                }
            }
        }
    }
    
    @ViewBuilder func item(_ wallet: Wallet) -> some View {
        let currency = currencies.first(where: { $0.id == wallet.currencyID })
        let walletIcon = walletIcons.first(where: { $0.id == wallet.iconID })
        Button {
            editWallet = wallet
        } label: {
            HStack {
                if let walletIcon {
                    WalletIconView(icon: walletIcon)
                }
                Text(wallet.name)
                if wallet.isDefault {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                }
                Spacer()
                Text(wallet.display(code: currency?.currencyCode ?? "USD"))
            }
        }
        .foregroundStyle(.primary)
        .swipeActions(edge: .leading) {
            Button("edit", systemImage: "pencil") {
                editWallet = wallet
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: wallet)
            }
        }
        .contextMenu {
            if selectedWalletsIDs.contains(wallet.id) {
                Button("deselect", systemImage: "circle") {
                    withAnimation {
                        _ = selectedWalletsIDs.remove(wallet.id)
                    }
                }
            } else {
                Button("select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = .active
                        selectedWalletsIDs.insert(wallet.id)
                    }
                }
            }
            Button("edit", systemImage: "pencil") {
                editWallet = wallet
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: wallet)
            }
        }
    }
}

#Preview {
    WalletsView()
        .modelContainer(for: models, inMemory: true)
}
