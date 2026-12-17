// AnalyticsView.swift

import Charts
import SwiftUI

struct AnalyticsView: View {
    private struct Slice: Identifiable {
        let category: Category?
        let amount: Double
        /// Subcategories with what was spent in each; the part put on the category itself has no category here.
        var parts = [(category: Category?, amount: Double)]()

        var id: String { category?.id.uuidString ?? "none" }
        var name: String { category?.name.localized ?? String(localized: "No category") }
        var color: Color { category?.color ?? .gray }
    }

    @Environment(\.library) private var library
    @State private var month = DateInterval.month().start
    @State private var kind = CategoryType.expense
    @State private var selectedAngle: Double?

    private var interval: DateInterval { .month(month) }
    private var transactions: [WalletTransaction] {
        library.transactions(in: interval).filter { $0.type.rawValue == kind.rawValue }
    }

    var body: some View {
        let transactions = transactions
        let slices = slices(transactions)
        let total = slices.reduce(0) { $0 + $1.amount }
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    LedgerColumns(spacing: 20) {
                        monthSwitcher
                        Picker("Type", selection: $kind.animation(.snappy)) {
                            Text("Expenses").tag(CategoryType.expense)
                            Text("Income").tag(CategoryType.income)
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: 44)
                    }

                    if slices.isEmpty {
                        ContentUnavailableView(
                            kind == .expense ? "No expenses this month" : "No income this month",
                            systemImage: "chart.pie",
                            description: Text("Transactions you add will show up here."),
                        )
                        .frame(minHeight: 320)
                    } else {
                        LedgerColumns(spacing: 20) {
                            VStack(spacing: 20) {
                                donut(slices, total: total)
                                stats(transactions, total: total)
                                dailyChart(transactions)
                            }
                            breakdown(slices, total: total)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Analytics")
        }
        .task {
            // Opens on the latest month with transactions when this month has none yet.
            guard library.transactions(in: .month()).isEmpty, let latest = library.transactions.first else { return }
            month = DateInterval.month(latest.timestamp).start
        }
    }

    // MARK: Month

    private var monthSwitcher: some View {
        HStack {
            Button { shift(-1) } label: { Image(systemName: "chevron.left").frame(width: 32, height: 32) }
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
                .contentTransition(.numericText())
            Spacer()
            Button { shift(1) } label: { Image(systemName: "chevron.right").frame(width: 32, height: 32) }
                .disabled(calendar.isDate(month, equalTo: .now, toGranularity: .month))
        }
        .font(.headline)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemGroupedBackground), in: .capsule)
    }

    // MARK: Daily

    private func dailyChart(_ transactions: [WalletTransaction]) -> some View {
        var sums = [Date: Double]()
        for transaction in transactions {
            sums[calendar.startOfDay(for: transaction.timestamp), default: 0] += library.toGeneral(
                transaction.amount,
                wallet: library.wallet(transaction.walletID),
            ) ?? 0
        }
        let range = calendar.range(of: .day, in: .month, for: month) ?? 1..<31
        let days: [(Date, Double)] = range.compactMap { day in
            guard let date = calendar.date(bySetting: .day, value: day, of: month), date <= .now || !calendar.isDate(
                month,
                equalTo: .now,
                toGranularity: .month,
            ) else { return nil }
            return (date, sums[calendar.startOfDay(for: date)] ?? 0)
        }
        let average = days.isEmpty ? 0 : days.reduce(0) { $0 + $1.1 } / Double(days.count)
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "By day")
            Chart {
                ForEach(days, id: \.0) { date, amount in
                    BarMark(x: .value("Day", date, unit: .day), y: .value("Amount", amount))
                        .clipShape(.rect(cornerRadius: 3))
                        .foregroundStyle(kind == .expense
                            ? AnyShapeStyle(Color.brand)
                            : AnyShapeStyle(Color.income.gradient))
                }
                if average > 0 {
                    RuleMark(y: .value("Average", average))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .foregroundStyle(.secondary)
                        .annotation(position: .top, alignment: .leading) {
                            Text("avg \(library.money(average, compact: true))")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisValueLabel(format: .dateTime.day())
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let amount = value.as(Double.self) { Text(library.money(amount, compact: true)) }
                    }
                }
            }
            .frame(height: 180)
            .card()
        }
    }

    // MARK: Donut

    private func donut(_ slices: [Slice], total: Double) -> some View {
        let selected = selectedSlice(slices)
        return Chart(slices) { slice in
            SectorMark(
                angle: .value("Amount", slice.amount),
                innerRadius: .ratio(0.64),
                outerRadius: .ratio(selected?.id == slice.id ? 1 : 0.94),
                angularInset: 2,
            )
            .cornerRadius(6)
            .foregroundStyle(slice.color.gradient)
            .opacity(selected == nil || selected?.id == slice.id ? 1 : 0.4)
        }
        .chartAngleSelection(value: $selectedAngle)
        .chartBackground { _ in
            VStack(spacing: 4) {
                Text(selected?.name ?? String(localized: kind == .expense ? "Spent" : "Earned"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(library.money(selected?.amount ?? total))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if let selected, total > 0 {
                    Text((selected.amount / total).formatted(.percent.precision(.fractionLength(0))))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected.color)
                }
            }
            .frame(maxWidth: 150)
        }
        .frame(height: 280)
        .padding(.vertical, 8)
        .card()
        .animation(.snappy, value: selectedAngle)
    }

    // MARK: Stats

    private func stats(_ transactions: [WalletTransaction], total: Double) -> some View {
        let days: Int = {
            if calendar.isDate(month, equalTo: .now, toGranularity: .month) {
                return calendar.component(.day, from: .now)
            }
            return calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        }()
        let biggest = transactions.max { a, b in
            (library.toGeneral(a.amount, wallet: library.wallet(a.walletID)) ?? 0) < (library.toGeneral(
                b.amount,
                wallet: library.wallet(b.walletID),
            ) ?? 0)
        }
        return HStack(spacing: 12) {
            stat("Per day", value: library.money(total / Double(max(days, 1))), symbol: "calendar", color: .brand)
            stat(
                "Biggest",
                value: biggest.map { library.amountText($0) } ?? "",
                symbol: "arrow.up.forward",
                color: .brandPink,
            )
            stat("Count", value: "\(transactions.count)", symbol: "number", color: .brandOrange)
        }
    }

    private func stat(_ title: LocalizedStringResource, value: String, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SymbolTile(symbol: symbol, color: color, size: 28)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .card(padding: 12)
    }

    // MARK: Breakdown

    private func breakdown(_ slices: [Slice], total: Double) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Categories")
            VStack(spacing: 16) {
                ForEach(slices) { slice in
                    HStack(alignment: .top, spacing: 12) {
                        CategoryTile(category: slice.category, size: 40)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(slice.name)
                                    .font(.subheadline.weight(.semibold))
                                Text((slice.amount / max(total, 1)).formatted(.percent.precision(.fractionLength(0))))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(library.money(slice.amount))
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                            }
                            ProgressBar(
                                value: slice.amount / max(slices.first?.amount ?? 1, 1),
                                color: slice.color,
                                height: 6,
                            )
                            ForEach(slice.parts.indices, id: \.self) { index in
                                let part = slice.parts[index]
                                HStack {
                                    Text(part.category?.name.localized ?? String(localized: "Other"))
                                    Spacer()
                                    Text(library.money(part.amount))
                                        .monospacedDigit()
                                }
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .card()
        }
    }

    /// Totals by top-level category; a subcategory counts toward its parent and is listed under it.
    private func slices(_ transactions: [WalletTransaction]) -> [Slice] {
        var totals = [Category.ID?: Double]()
        var parts = [Category.ID: [Category.ID: Double]]()
        for transaction in transactions {
            let amount = library.toGeneral(transaction.amount, wallet: library.wallet(transaction.walletID)) ?? 0
            let top = library.topID(transaction.categoryID)
            totals[top, default: 0] += amount
            if let top, let id = transaction.categoryID { parts[top, default: [:]][id, default: 0] += amount }
        }
        return totals.map { id, amount in
            var slice = Slice(category: library.category(id), amount: amount)
            if let id, let split = parts[id], split.keys.contains(where: { $0 != id }) {
                slice.parts = split
                    .map { ($0.key == id ? nil : library.category($0.key), $0.value) }
                    .filter { $0.1 > 0 }
                    .sorted { $0.1 > $1.1 }
            }
            return slice
        }
        .filter { $0.amount > 0 }
        .sorted { $0.amount > $1.amount }
    }

    private func shift(_ months: Int) {
        withAnimation(.snappy) {
            month = calendar.date(byAdding: .month, value: months, to: month) ?? month
        }
    }

    private func selectedSlice(_ slices: [Slice]) -> Slice? {
        guard let selectedAngle else { return nil }
        var cumulative = 0.0
        for slice in slices {
            cumulative += slice.amount
            if selectedAngle <= cumulative { return slice }
        }
        return nil
    }
}
