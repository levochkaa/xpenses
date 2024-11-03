// SelectWalletView.swift

import SwiftUI
import SwiftData

struct SelectWalletView: View {
    @Binding var wallet: Wallet?
    
    @State private var showAddWallet = false
    @State private var editWallet: Wallet?
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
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
            ZStack {
                if wallets.isEmpty {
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
                } else {
                    List(wallets) { wallet in
                        item(wallet)
                    }
                    .listTopPadding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("Select wallet")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search wallets...")
            .sheet(isPresented: $showAddWallet) {
                WalletView(wallet: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editWallet) { wallet in
                WalletView(wallet: wallet)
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
                        showAddWallet = true
                    }
                    .bold()
                }
            }
        }
    }
    
    @ViewBuilder func item(_ wallet: Wallet) -> some View {
        let currency = currencies.first(where: { $0.id == wallet.currencyID })
        let icon = icons.first(where: { $0.id == wallet.iconID })
        Button {
            withAnimation { self.wallet = wallet }
            dismiss()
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
    SelectWalletView(wallet: .constant(nil))
        .modelContainer(for: models, inMemory: true)
}

