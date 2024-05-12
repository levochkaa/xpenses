// SelectWalletView.swift

import SwiftUI
import SwiftData

struct SelectWalletView: View {
    @Binding var wallet: Wallet?
    
    @State private var showAddWallet = false
    @State private var editWallet: Wallet?
    @State private var query = ""
    
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    var filteredWallets: [Wallet] {
        guard !query.isEmpty else { return wallets }
        return wallets.filter { $0.filtered(query: query.lowercased()) }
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
    
    func item(_ wallet: Wallet) -> some View {
        Button {
            withAnimation { self.wallet = wallet }
            dismiss()
        } label: {
            HStack {
                if let icon = wallet.icon {
                    WalletIconView(icon: icon)
                }
                Text(wallet.name)
                if wallet.isDefault {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                }
                Spacer()
                if self.wallet == wallet {
                    Image(systemName: "checkmark")
                }
            }
        }
        .foregroundStyle(.primary)
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editWallet = wallet
            }
            
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: wallet)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: wallet)
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button("edit", systemImage: "pencil") {
                editWallet = wallet
            }
            .tint(.orange)
        }
    }
}

#Preview {
    SelectWalletView(wallet: .constant(nil))
        .modelContainer(for: models, inMemory: true)
}

