// OverviewView.swift

import Charts
import SwiftData
import SwiftUI

// MARK: - OverviewView

struct OverviewView: View {
    @AppStorage(OverviewLayout.orderKey, store: .shared) private var storedOrder = ""
    @AppStorage(OverviewLayout.hiddenKey, store: .shared) private var storedHidden = ""
    @Environment(\.library) private var library
    @State private var router = Router.shared
    @State private var budget = Budget.shared
    @State private var showWallets = false
    @State private var openWallet: Wallet?
    @State private var addWallet = false
    @State private var editing = false

    private var month: [WalletTransaction] { library.transactions(in: .month()) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    let hidden = OverviewLayout.hidden(storedHidden)
                    let month = month
                    ForEach(OverviewLayout.order(storedOrder).filter { !hidden.contains($0) }) { section in
                        self.section(section, month: month)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(Date.now.formatted(.dateTime.month(.wide)).sentenceCased)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit", systemImage: "slider.horizontal.3") { editing = true }
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Wallets", systemImage: "wallet.bifold") { showWallets = true }
                }
            }
            .navigationDestination(isPresented: $showWallets) { WalletsView() }
            .navigationDestination(item: $openWallet) { WalletDetailView(wallet: $0) }
            .sheet(isPresented: $addWallet) { WalletEditor(wallet: nil) }
            .sheet(isPresented: $editing) { OverviewEditor() }
        }
    }

    // MARK: Wallets

    private var walletsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Wallets", action: "All") { showWallets = true }
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(library.activeWallets) { wallet in
                        Button { openWallet = wallet } label: { WalletCard(wallet: wallet) }
                            .buttonStyle(.plain)
                    }
                    Button {
                        if library.wallets.count < Feature.freeWallets || router.require(.wallets) { addWallet = true }
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "plus")
                                .font(.title2.weight(.semibold))
                            Text("Add")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.brand)
                        .frame(width: 96, height: 118)
                        .background(Color.brand.opacity(0.1), in: .rect(cornerRadius: 24, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    // MARK: Recent

    private var recent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Recent", action: library.transactions.isEmpty ? nil : "See all") {
                router.tab = .transactions
            }
            if library.transactions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "square.and.pencil")
                        .font(.largeTitle)
                        .foregroundStyle(Color.brand)
                    Text("Add your first expense")
                        .font(.headline)
                    Text("Tap + or just tell Siri: “Add expense in xpenses”.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .card(padding: 24)
            } else {
                VStack(spacing: 0) {
                    ForEach(
                        Array(library.transactions.prefix(5).enumerated()),
                        id: \.element.id,
                    ) { index, transaction in
                        if index > 0 { Divider().padding(.leading, 54) }
                        Button { router.edit(transaction) } label: {
                            TransactionRow(transaction: transaction, showsDate: true)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                    }
                }
                // The rows' own 10 pt make up the rest of 14 above and below, as at the sides.
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .card(padding: 0)
            }
        }
    }

    // MARK: Categories

    @ViewBuilder private func topCategories(_ month: [WalletTransaction]) -> some View {
        let totals = categoryTotals(month)
        if !totals.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Top categories", action: "Analytics") { router.tab = .analytics }
                VStack(spacing: 14) {
                    ForEach(totals.prefix(4), id: \.0?.id) { category, amount in
                        HStack(spacing: 12) {
                            CategoryTile(category: category, size: 38)
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(category?.name.localized ?? String(localized: "No category"))
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(library.money(amount))
                                        .font(.subheadline.weight(.semibold))
                                        .monospacedDigit()
                                }
                                ProgressBar(
                                    value: amount / max(totals.first?.1 ?? 1, 1),
                                    color: category?.color ?? .gray,
                                    height: 6,
                                )
                            }
                        }
                    }
                }
                .card()
            }
        }
    }

    @ViewBuilder private func section(_ section: OverviewSection, month: [WalletTransaction]) -> some View {
        switch section {
        case .balance: BalanceCard(spent: library.spent(month), earned: library.earned(month))
        case .quickAdd: QuickEntryField()
        case .wallets: walletsSection
        case .week: WeekChart()
        case .categories: topCategories(month)
        case .recent: recent
        }
    }

    private func categoryTotals(_ month: [WalletTransaction]) -> [(Category?, Double)] {
        var totals = [Category.ID?: Double]()
        for transaction in month where transaction.type == .expense {
            totals[library.topID(transaction.categoryID), default: 0] += library.toGeneral(
                transaction.amount,
                wallet: library.wallet(transaction.walletID),
            ) ?? 0
        }
        return totals.map { (library.category($0.key), $0.value) }.sorted { $0.1 > $1.1 }
    }
}

// MARK: - BalanceCard

private struct BalanceCard: View {
    @AppStorage("balanceHidden", store: .shared) private var hidden = false
    @Environment(\.library) private var library
    @State private var budget = Budget.shared

    let spent: Double
    let earned: Double

    /// Balances summed per currency, largest first.
    private var holdings: [(code: String, amount: Double)] {
        var sums = [String: Double]()
        for wallet in library.wallets {
            sums[library.code(of: wallet).uppercased(), default: 0] += wallet.balance
        }
        return sums
            .filter { $0.value != 0 }
            .sorted {
                (library.toGeneral($0.value, code: $0.key) ?? 0) > (library.toGeneral($1.value, code: $1.key) ?? 0)
            }
            .map { (code: $0.key, amount: $0.value) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Total balance")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Button {
                    withAnimation(.snappy) { hidden.toggle() }
                } label: {
                    Image(systemName: hidden ? "eye.slash.fill" : "eye.fill")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            Text(hidden ? "••••••" : library.money(library.totalBalance))
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
                .contentTransition(.numericText())
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            if holdings.count > 1 {
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(holdings, id: \.code) { holding in
                            HStack(spacing: 5) {
                                CurrencyTag(code: holding.code, onFill: true)
                                Text(hidden ? "•••" : Money.format(holding.amount, code: holding.code, compact: true))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .monospacedDigit()
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }

            HStack(spacing: 10) {
                pill(symbol: "arrow.down.right", title: "Spent", value: spent, color: Color(hex: 0xFFD1DC))
                pill(symbol: "arrow.up.right", title: "Income", value: earned, color: Color(hex: 0xC6F6DD))
            }

            if let monthly = budget.monthly {
                let left = monthly - spent
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(left >= 0
                            ? "\(library.money(left)) left of \(library.money(monthly))"
                            : "\(library.money(-left)) over budget")
                            .font(.footnote.weight(.semibold))
                        Spacer()
                        if let daily = budget.dailyAllowance(spentThisMonth: spent), left > 0 {
                            Text("\(library.money(daily, compact: true))/day")
                                .font(.footnote.weight(.semibold))
                        }
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    ProgressBar(value: spent / max(monthly, 1), color: .white, height: 8)
                }
            }
        }
        .padding(22)
        .background(Color.brandFill)
        .clipShape(.rect(cornerRadius: 30, style: .continuous))
    }

    private func pill(symbol: String, title: LocalizedStringResource, value: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .frame(width: 24, height: 24)
                .background(color, in: .circle)
                .foregroundStyle(.black.opacity(0.75))
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
                Text(hidden ? "•••" : library.money(value))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(.white.opacity(0.14), in: .rect(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - WalletCard

struct WalletCard: View {
    @Environment(\.library) private var library

    let wallet: Wallet

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                WalletTile(wallet: wallet, size: 34)
                Spacer()
                if wallet.isDefault {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }
                if library.code(of: wallet).lowercased() != library.general.code.lowercased() {
                    CurrencyTag(code: library.code(of: wallet))
                }
            }
            Spacer(minLength: 12)
            Text(wallet.name.localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(library.money(wallet.balance, wallet: wallet))
                .font(.headline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(14)
        .frame(width: 156, height: 118, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - WeekChart

private struct WeekChart: View {
    @Environment(\.library) private var library

    private var days: [(Date, Double)] {
        (0..<7).reversed().map { offset in
            let day = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -offset, to: .now) ?? .now)
            return (day, library.spent(library.transactions(in: .day(day))))
        }
    }

    var body: some View {
        let days = days
        let total = days.reduce(0) { $0 + $1.1 }
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Last 7 days")
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text(library.money(total))
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                    Text("spent")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Today \(library.money(days.last?.1 ?? 0))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.highlight, in: .capsule)
                }
                Chart(days, id: \.0) { day, amount in
                    BarMark(
                        x: .value("Day", day, unit: .day),
                        y: .value("Spent", amount),
                        width: .ratio(0.6),
                    )
                    .clipShape(.rect(cornerRadius: 6))
                    .foregroundStyle(calendar.isDateInToday(day)
                        ? AnyShapeStyle(Color.highlight)
                        : AnyShapeStyle(Color.brand.opacity(0.25)))
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                    }
                }
                .chartYAxis(.hidden)
                .frame(height: 120)
            }
            .card()
        }
    }
}
