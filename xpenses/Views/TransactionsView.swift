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

    /// Days shown before the list asks for more. Building every day of a long history at once froze the tab.
    private static let page = 45

    @AppStorage("example", store: .shared) private var hasExamples = false
    @Environment(\.library) private var library
    @State private var router = Router.shared
    @State private var query = ""
    @State private var filter = Filter.all
    @State private var walletFilter: Wallet.ID?

    @State private var dayLimit = Self.page

    /// Every day when nothing filters the list; else the days of the transactions that match.
    private var days: [Library.Day] {
        let query = query.lowercased().trimmingCharacters(in: .whitespaces)
        guard filter != .all || walletFilter != nil || !query.isEmpty else { return library.days }
        let texts = query.isEmpty ? [] : library.searchTexts
        return library.days { index, entry in
            if filter != .all, entry.type.rawValue != filter.rawValue { return false }
            if let walletFilter, entry.walletID != walletFilter, entry.transferWalletID != walletFilter { return false }
            return query.isEmpty || texts[index].contains(query)
        }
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
            .onChange(of: query) { dayLimit = Self.page }
            .onChange(of: filter) { dayLimit = Self.page }
            .onChange(of: walletFilter) { dayLimit = Self.page }
            .onChange(of: library.archived) {
                if let walletFilter, library.archived.contains(walletFilter) { self.walletFilter = nil }
            }
            .searchable(text: $query, prompt: "Search transactions")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Type", selection: $filter) {
                            ForEach(Filter.allCases) { Text($0.title).tag($0) }
                        }
                        Picker("Wallet", selection: $walletFilter) {
                            Text("All wallets").tag(Wallet.ID?.none)
                            ForEach(library.activeWallets) { wallet in
                                Label {
                                    Text(wallet.name.localized)
                                } icon: {
                                    Image(menuIconOf: wallet, library: library)
                                }
                                .tag(Optional(wallet.id))
                            }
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
        let days = days
        return List {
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
            if days.isEmpty {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(days.prefix(dayLimit)) { day in
                Section {
                    ForEach(day.transactions) { transaction in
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
                        Text(dayTitle(day.date))
                        Spacer()
                        Text(library.money(day.net, sign: true))
                            .monospacedDigit()
                            .foregroundStyle(day.net > 0 ? Color.income : .secondary)
                    }
                    .font(.subheadline.weight(.semibold))
                    .textCase(nil)
                }
            }
            if days.count > dayLimit {
                // Shown as the list nears its end: the next page of days.
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .onAppear { dayLimit += Self.page }
                    .id(dayLimit)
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
