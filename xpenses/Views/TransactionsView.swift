// TransactionsView.swift

import SwiftUI

// MARK: - TransactionsView

struct TransactionsView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all, expense, income, transfer

        var id: String { rawValue }
        var title: LocalizedStringResource {
            switch self {
            case .all: "All"
            case .expense: "Expenses"
            case .income: "Income"
            case .transfer: "Transfers"
            }
        }
    }

    @AppStorage("example", store: .shared) private var hasExamples = false
    @Environment(\.library) private var library
    @State private var router = Router.shared
    @State private var query = ""
    @State private var filter = Filter.all
    @State private var walletFilter: Wallet.ID?

    private var filtered: [WalletTransaction] {
        let query = query.lowercased().trimmingCharacters(in: .whitespaces)
        return library.transactions.filter { transaction in
            if filter != .all, transaction.type.rawValue != filter.rawValue { return false }
            if let walletFilter, transaction.walletID != walletFilter,
               transaction.transferWalletID != walletFilter { return false }
            guard !query.isEmpty else { return true }
            let wallet = library.wallet(transaction.walletID)
            return transaction.comment.lowercased().contains(query)
                || library.title(transaction).lowercased().contains(query)
                || (wallet?.name.localized.lowercased().contains(query) ?? false)
                || Editor.plain(transaction.amount).contains(query)
        }
    }

    private var days: [(Date, [WalletTransaction])] {
        Dictionary(grouping: filtered, by: { calendar.startOfDay(for: $0.timestamp) })
            .sorted { $0.key > $1.key }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.transactions.isEmpty {
                    ContentUnavailableView {
                        Label("No transactions yet", systemImage: "list.bullet.rectangle.portrait")
                    } description: {
                        Text("Add one with + or ask Siri: “Add expense in xpenses”.")
                    } actions: {
                        Button("Add transaction", systemImage: "plus") { router.add() }
                            .buttonStyle(.glassProminent)
                    }
                } else {
                    list
                }
            }
            .navigationTitle("Transactions")
            .searchable(text: $query, prompt: "Search transactions")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Type", selection: $filter) {
                            ForEach(Filter.allCases) { Text($0.title).tag($0) }
                        }
                        Picker("Wallet", selection: $walletFilter) {
                            Text("All wallets").tag(Wallet.ID?.none)
                            ForEach(library.wallets) { Text($0.name.localized).tag(Optional($0.id)) }
                        }
                    } label: {
                        Label(
                            "Filter",
                            systemImage: filter == .all && walletFilter == nil
                                ? "line.3.horizontal.decrease"
                                : "line.3.horizontal.decrease.circle.fill",
                        )
                    }
                }
            }
        }
    }

    private var list: some View {
        List {
            if hasExamples, query.isEmpty, !Persistence.isDemo {
                Section {
                    HStack(spacing: 12) {
                        SymbolTile(symbol: "wand.and.stars", color: .brandPurple, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("These are example transactions")
                                .font(.subheadline.weight(.semibold))
                            Text("Look around, then remove them and add your own.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Remove") { Ledger.removeExamples() }
                            .buttonStyle(.glassProminent)
                            .controlSize(.small)
                    }
                }
            }
            if filtered.isEmpty {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(days, id: \.0) { day, transactions in
                Section {
                    ForEach(transactions) { transaction in
                        Button { router.edit(transaction) } label: {
                            TransactionRow(transaction: transaction)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                withAnimation { Ledger.delete([transaction]) }
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button("Duplicate", systemImage: "plus.square.on.square") {
                                var draft = TransactionDraft(transaction)
                                draft.timestamp = .now
                                router.add(draft: draft)
                            }
                            .tint(.brand)
                        }
                        .contextMenu {
                            Button("Edit", systemImage: "pencil") { router.edit(transaction) }
                            Button("Duplicate", systemImage: "plus.square.on.square") {
                                var draft = TransactionDraft(transaction)
                                draft.timestamp = .now
                                router.add(draft: draft)
                            }
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                withAnimation { Ledger.delete([transaction]) }
                            }
                            // The app's tint would otherwise colour the trash icon too.
                            .tint(.red)
                        }
                    }
                } header: {
                    HStack {
                        Text(dayTitle(day))
                        Spacer()
                        let net = transactions.reduce(0) { $0 + library.signedGeneral($1) }
                        Text(library.money(net, sign: true))
                            .monospacedDigit()
                            .foregroundStyle(net > 0 ? Color.income : .secondary)
                    }
                    .font(.subheadline.weight(.semibold))
                    .textCase(nil)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func dayTitle(_ day: Date) -> String {
        if calendar.isDateInToday(day) { return String(localized: "Today") }
        if calendar.isDateInYesterday(day) { return String(localized: "Yesterday") }
        let sameYear = calendar.isDate(day, equalTo: .now, toGranularity: .year)
        return day.formatted(sameYear
            ? .dateTime.weekday(.wide).day().month(.wide)
            : .dateTime.day().month(.wide).year())
            .sentenceCased
    }
}

private typealias Editor = TransactionEditor
