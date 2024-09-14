// SelectWalletView.swift

import SwiftUI
import SwiftData

struct SelectWalletView: View {
    @Binding var wallet: Wallet?
    
    @State private var showAddWallet = false
    @State private var editWallet: Wallet?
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
            ZStack {
                if filteredWallets.isEmpty {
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
                } else {
                    List(filteredWallets) { wallet in
                        item(wallet)
                    }
                    .listTopPadding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("select wallet")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "search wallets...")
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
                    Button("cancel") {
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
        let walletIcon = walletIcons.first(where: { $0.id == wallet.iconID })
        Button {
            withAnimation { self.wallet = wallet }
            dismiss()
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
    SelectWalletView(wallet: .constant(nil))
        .modelContainer(for: models, inMemory: true)
}

