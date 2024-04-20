// WalletsView.swift

import SwiftUI
import SwiftData

struct WalletsView: View {
    @State private var showAddWallet = false
    @State private var editWallet: Wallet?
    @State private var editMode: EditMode = .inactive
    @State private var query = ""
    
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    
    @Environment(\.modelContext) private var context
    
    var filteredWallets: [Wallet] {
        guard query.isEmpty else { return wallets }
        return wallets.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if wallets.isEmpty {
                    ScrollView {
                        ContentUnavailableView(
                            "no wallets available",
                            systemImage: "creditcard.viewfinder",
                            description: Text("create one with a plus button")
                        )
                        .frame(height: screenSize.height / 1.5)
                    }
                } else {
                    List {
                        ForEach(filteredWallets) { wallet in
                            item(wallet)
                        }
                        .onMove { from, to in
                            var tempWallets = wallets
                            tempWallets.move(fromOffsets: from, toOffset: to)
                            tempWallets
                                .enumerated()
                                .forEach { index, temp in
                                    guard let item = wallets.filter({ $0.id == temp.id }).first else { return }
                                    item.order = index
                                }
                        }
                    }
                    .padding(.top, topPaddingListConstant)
                    .environment(\.editMode, $editMode)
                }
            }
            .navigationTitle("wallets")
            .searchable(text: $query, prompt: Text("search wallets..."))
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
                    Button(editMode == .active ? "done" : "edit") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(wallets.isEmpty)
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
            editWallet = wallet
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
                Text(wallet.displayBalance)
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
            .tint(.red)
        }
    }
}

#Preview {
    WalletsView()
        .modelContainer(for: models, inMemory: true)
}
