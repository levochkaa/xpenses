// WalletDetailView.swift

import SwiftUI

// MARK: - WalletDetailView

/// A wallet's own page: its balance, the month's income and expenses, and its transactions by day. The gear opens
/// the wallet's settings, the balance opens the balance editor.
struct WalletDetailView: View {
    /// Days shown before the list asks for more, as in Transactions.
    private static let page = 45

    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var editingBalance = false
    @State private var dayLimit = Self.page

    let wallet: Wallet

    private var days: [Library.Day] {
        let id = wallet.id
        return library.days { _, entry in entry.walletID == id || entry.transferWalletID == id }
    }

    var body: some View {
        let days = days
        List {
            Section {
                header
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            if days.isEmpty {
                ContentUnavailableView("No transactions yet", systemImage: "list.bullet.rectangle.portrait")
                    .listRowBackground(Color.clear)
            }
            ForEach(days.prefix(dayLimit)) { day in
                Section {
                    ForEach(day.transactions) { transaction in
                        TransactionListItem(transaction: transaction)
                    }
                } header: {
                    let net = day.transactions.reduce(0) { $0 + effect(of: $1) }
                    HStack {
                        Text(TransactionsView.dayTitle(day.date))
                        Spacer()
                        Text(library.money(net, wallet: wallet, sign: net > 0))
                            .monospacedDigit()
                            .foregroundStyle(net > 0 ? Color.income : .secondary)
                    }
                    .font(.subheadline.weight(.semibold))
                    .textCase(nil)
                }
            }
            if days.count > dayLimit {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .onAppear { dayLimit += Self.page }
                    .id(dayLimit)
            }
        }
        .listStyle(.insetGrouped)
        // The header carries the name; a title over it would say it twice.
        .navigationTitle(wallet.name.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit wallet", systemImage: "gearshape") { editing = true }
            }
        }
        .sheet(isPresented: $editing) { WalletEditor(wallet: wallet) }
        .sheet(isPresented: $editingBalance) { BalanceEditor(wallet: wallet) }
        .onChange(of: library.wallets.contains { $0.id == wallet.id }) { _, exists in
            // Deleted from its settings: nothing left to show.
            if !exists { dismiss() }
        }
    }

    private var header: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                WalletTile(wallet: wallet, size: 64)
                    .padding(.bottom, 4)
                Text(wallet.name.localized)
                    .font(.headline)
                Button { editingBalance = true } label: {
                    VStack(spacing: 2) {
                        Text(library.money(wallet.balance, wallet: wallet))
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                            .contentTransition(.numericText())
                        Text("Balance")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Edit balance"))
            }
            .frame(maxWidth: .infinity)
            monthTotals
        }
        .padding(.vertical, 8)
    }

    /// This month's income and expenses through this wallet, transfers aside.
    private var monthTotals: some View {
        let month = library.transactions(in: .month()).filter { $0.walletID == wallet.id }
        let income = month.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
        let expenses = month.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        return VStack(alignment: .leading, spacing: 10) {
            Text(Date.now.formatted(.dateTime.month(.wide)).sentenceCased)
                .font(.title3.weight(.bold))
                .padding(.horizontal, 4)
            HStack(spacing: 12) {
                total("Income", amount: income, color: .income)
                total("Expenses", amount: expenses, color: .red)
            }
        }
    }

    private func total(_ title: LocalizedStringResource, amount: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            Text(library.money(amount, wallet: wallet))
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .card()
    }

    /// What a transaction did to this wallet's balance, in its currency.
    private func effect(of transaction: WalletTransaction) -> Double {
        switch transaction.type {
        case .expense: -transaction.amount
        case .income: transaction.amount
        case .transfer: transaction.walletID == wallet.id
            ? -transaction.amount
            : transaction.transferAmount ?? transaction.amount
        }
    }
}

// MARK: - BalanceEditor

/// Sets a wallet's balance. A change can go in as a correction, an income or expense of the difference that
/// analytics counts, or straight onto the balance with nothing in the history.
struct BalanceEditor: View {
    enum Mode { case correction, silent }

    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused
    @State private var text: String
    @State private var mode = Mode.correction

    let wallet: Wallet

    private var value: Double? {
        Double(text.replacing(",", with: ".").replacing(" ", with: "").replacing("−", with: "-"))
    }

    /// The change, rounded past what any currency shows so float noise is not a change.
    private var difference: Double {
        guard let value else { return 0 }
        return ((value - wallet.balance) * 1e8).rounded() / 1e8
    }

    init(wallet: Wallet) {
        self.wallet = wallet
        _text = State(initialValue: TransactionEditor.plain(wallet.balance))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 8) {
                        TextField("0", text: $text)
                            .focused($focused)
                            .keyboardType(.numbersAndPunctuation)
                            .autocorrectionDisabled()
                            .multilineTextAlignment(.center)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .onSubmit(save)
                        if difference != 0 {
                            Text("Now \(library.money(wallet.balance, wallet: wallet))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
                if difference != 0 {
                    Section {
                        let change = library.money(difference, wallet: wallet, sign: difference > 0)
                        option(
                            .correction,
                            title: String(localized: "Add a correction of \(change)"),
                            detail: difference > 0
                                ? String(localized: "Analytics counts it as income.")
                                : String(localized: "Analytics counts it as an expense."),
                        )
                        option(
                            .silent,
                            title: String(localized: "Save without a transaction"),
                            detail: String(localized: "Analytics won't count the difference."),
                        )
                    }
                }
            }
            .navigationTitle("Balance")
            .navigationSubtitle(wallet.name.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .buttonStyle(.glassProminent)
                        .disabled(value == nil)
                }
            }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium, .large])
    }

    private func option(_ mode: Mode, title: String, detail: String) -> some View {
        Button { self.mode = mode } label: {
            HStack(spacing: 12) {
                Image(systemName: self.mode == mode ? "largecircle.fill.circle" : "circle")
                    .font(.title2)
                    .foregroundStyle(self.mode == mode ? Color.brand : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(self.mode == mode ? .isSelected : [])
    }

    private func save() {
        guard let value else { return }
        let difference = difference
        if difference != 0, mode == .correction {
            Ledger.add(TransactionDraft(
                type: difference > 0 ? .income : .expense,
                amount: abs(difference),
                walletID: wallet.id,
                comment: String(localized: "Balance correction"),
            ))
        }
        // Exactly what was typed, whatever rounding the correction went through.
        wallet.balance = value
        Ledger.commit()
        dismiss()
    }
}
