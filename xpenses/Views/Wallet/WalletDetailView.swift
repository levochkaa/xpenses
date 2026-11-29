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

/// Sets a wallet's balance on the app's keypad. A change can go in as a correction, an income or expense of the
/// difference that analytics counts, or straight onto the balance with nothing in the history.
struct BalanceEditor: View {
    enum Mode { case correction, silent }

    /// Satoshis: the most a crypto wallet's balance needs.
    private static let decimals = 8

    @AppStorage("keypadLayout", store: .shared) private var keypadLayout = KeypadLayout.phone
    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var expression: String
    /// A debt's minus, typed with − before any digit: the keypad's expressions are amounts.
    @State private var negative: Bool
    @State private var mode = Mode.correction

    let wallet: Wallet

    /// The balance as the keypad first shows it.
    private var start: (expression: String, negative: Bool) {
        (TransactionEditor.plain(abs(wallet.balance), digits: Self.decimals), wallet.balance < 0)
    }

    private var value: Double {
        // Untouched, or put back with Now: the balance itself, not its digits as shown.
        if expression == start.expression, negative == start.negative { return wallet.balance }
        let magnitude = Calculator.value(expression)
        return negative ? -magnitude : magnitude
    }

    /// The change, rounded past what any currency shows so float noise is not a change.
    private var difference: Double {
        ((value - wallet.balance) * 1e8).rounded() / 1e8
    }

    init(wallet: Wallet) {
        self.wallet = wallet
        _expression = State(initialValue: TransactionEditor.plain(abs(wallet.balance), digits: Self.decimals))
        _negative = State(initialValue: wallet.balance < 0)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 20) {
                        amount
                        if difference != 0 { options }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    .animation(.snappy, value: difference == 0)
                }
                Keypad(
                    layout: keypadLayout,
                    onKey: input,
                    onDelete: deleteLast,
                    onClear: {
                        expression = ""
                        negative = false
                    },
                )
                .background(.bar)
            }
            .background(Color(.systemGroupedBackground))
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
                        .disabled(expression.isEmpty)
                }
            }
        }
    }

    private var amount: some View {
        let currency = library.currency(of: wallet)
        var shown = expression.isEmpty ? "0" : expression
        if negative {
            // The minus covers the whole sum: −(5000−180), not −5000−180.
            shown = Calculator.hasOperation(expression) ? "−(\(shown))" : "−" + shown
        }
        return VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(shown)
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .opacity(expression.isEmpty ? 0.35 : 1)
                Text(currency?.symbol ?? currency?.currencyCode ?? "")
                    .font(.system(size: 27, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            if Calculator.hasOperation(expression) {
                Text("= \(library.money(value, wallet: wallet))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            // Puts the current balance back after a change.
            Button(action: restore) {
                Text("Now \(library.money(wallet.balance, wallet: wallet))")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(difference == 0 ? Color.secondary : Color.brand)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
        // Every key, as in the transaction editor; the digits roll instead of jumping.
        .animation(.snappy, value: expression)
        .animation(.snappy, value: negative)
    }

    private var options: some View {
        let change = library.money(difference, wallet: wallet, sign: difference > 0)
        return VStack(spacing: 0) {
            option(
                .correction,
                title: String(localized: "Add a correction of \(change)"),
                detail: difference > 0
                    ? String(localized: "Analytics counts it as income.")
                    : String(localized: "Analytics counts it as an expense."),
            )
            Divider().padding(.leading, 44)
            option(
                .silent,
                title: String(localized: "Save without a transaction"),
                detail: String(localized: "Analytics won't count the difference."),
            )
        }
        .card(padding: 6)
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
            .padding(10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(self.mode == mode ? .isSelected : [])
    }

    private func input(_ key: String) {
        if key == "−", expression.isEmpty {
            negative = true
        } else {
            expression = Calculator.append(key, to: expression, decimals: Self.decimals)
        }
    }

    private func deleteLast() {
        if !expression.isEmpty {
            expression.removeLast()
        } else {
            negative = false
        }
    }

    private func restore() {
        (expression, negative) = start
    }

    private func save() {
        let value = value
        let difference = difference
        // Nothing changed: the balance stays to its last digit.
        guard difference != 0 else { return dismiss() }
        if mode == .correction {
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
