// WalletsView.swift

import SwiftData
import SwiftUI

struct WalletsView: View {
    @Environment(\.library) private var library
    @State private var router = Router.shared
    @State private var editWallet: Wallet?
    @State private var addWallet = false
    @State private var deleteWallet: Wallet?
    @State private var showsArchived = false

    private var archived: [Wallet] { library.wallets.filter { library.archived.contains($0.id) } }

    /// Balances summed per currency.
    private var byCurrency: [(DynamicCurrency?, Double)] {
        var sums = [String: Double]()
        for wallet in library.wallets {
            sums[wallet.currencyID, default: 0] += wallet.balance
        }
        return sums
            .map { id, amount in (library.currencies.first(where: { $0.id == id }), amount) }
            .filter { $0.1 != 0 }
            .sorted { ($0.0?.currencyCode ?? "") < ($1.0?.currencyCode ?? "") }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total balance")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                    Text(library.money(library.totalBalance))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                    if byCurrency.count > 1 {
                        HStack(spacing: 8) {
                            ForEach(byCurrency, id: \.0?.id) { currency, amount in
                                Text(Money.format(
                                    amount,
                                    code: currency?.currencyCode ?? "",
                                    symbol: currency?.symbol,
                                    compact: true,
                                ))
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.white.opacity(0.18), in: .capsule)
                                .foregroundStyle(.white)
                            }
                        }
                        .padding(.top, 6)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.brandFill, in: .rect(cornerRadius: 26, style: .continuous))
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(library.activeWallets) { wallet in
                    row(wallet)
                }
                .onMove { from, to in
                    var wallets = library.activeWallets
                    wallets.move(fromOffsets: from, toOffset: to)
                    // Archived wallets keep their places after the active ones.
                    for (index, wallet) in (wallets + archived).enumerated() {
                        wallet.order = index
                    }
                    Ledger.commit()
                }
            } footer: {
                if !Store.shared.isSubscribed, archived.isEmpty {
                    Text("Free plan: up to \(Feature.freeWallets) wallets.")
                }
            }

            if !archived.isEmpty {
                if showsArchived {
                    Section("Archived") {
                        ForEach(archived) { wallet in
                            row(wallet)
                        }
                    }
                }
                Section {
                    Button {
                        withAnimation { showsArchived.toggle() }
                    } label: {
                        Label(
                            showsArchived
                                ? String(localized: "Hide archived")
                                : String(localized: "Show archived (\(archived.count))"),
                            systemImage: showsArchived ? "chevron.up" : "archivebox",
                        )
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.brand)
                        .frame(maxWidth: .infinity)
                    }
                    .listRowBackground(Color.clear)
                } footer: {
                    if !Store.shared.isSubscribed {
                        Text("Free plan: up to \(Feature.freeWallets) wallets.")
                    }
                }
            }
        }
        .navigationTitle("Wallets")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Add wallet", systemImage: "plus") {
                    if library.wallets.count < Feature.freeWallets || router.require(.wallets) { addWallet = true }
                }
            }
        }
        .sheet(item: $editWallet) { WalletEditor(wallet: $0) }
        .sheet(isPresented: $addWallet) { WalletEditor(wallet: nil) }
        .confirmationDialog(
            "Delete \(deleteWallet?.name.localized ?? "")?",
            isPresented: .init(get: { deleteWallet != nil }, set: { if !$0 { deleteWallet = nil } }),
            titleVisibility: .visible,
        ) {
            Button("Delete wallet", role: .destructive) {
                if let deleteWallet { Ledger.delete(wallet: deleteWallet) }
                deleteWallet = nil
            }
        } message: {
            Text("Its transactions stay in the history without a wallet.")
        }
    }

    private func row(_ wallet: Wallet) -> some View {
        let isArchived = library.archived.contains(wallet.id)
        return Button { editWallet = wallet } label: {
            HStack(spacing: 12) {
                WalletTile(wallet: wallet, size: 40)
                    .opacity(isArchived ? 0.5 : 1)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(wallet.name.localized).font(.body.weight(.semibold))
                        if wallet.isDefault, !isArchived {
                            Image(systemName: "star.fill").font(.caption).foregroundStyle(.yellow)
                        }
                    }
                    Text(library.currency(of: wallet)?.name.localized ?? wallet.currencyID.uppercased())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(library.money(wallet.balance, wallet: wallet))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(isArchived ? .secondary : .primary)
        }
        .buttonStyle(.plain)
        .swipeActions {
            Button("Delete", systemImage: "trash", role: .destructive) { deleteWallet = wallet }
        }
        .swipeActions(edge: .leading) {
            Button(
                isArchived ? "Unarchive" : "Archive",
                systemImage: isArchived ? "tray.and.arrow.up" : "archivebox",
            ) {
                withAnimation { WalletArchive.shared.set(wallet.id, archived: !isArchived) }
            }
            .tint(.gray)
        }
    }
}
