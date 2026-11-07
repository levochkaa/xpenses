// XpensesWidgets.swift

import AppIntents
import SwiftUI
import WidgetKit

// MARK: - XpensesWidgets

@main struct XpensesWidgets: WidgetBundle {
    var body: some Widget {
        SpendingWidget()
        LockScreenWidget()
        AddExpenseControl()
        TodayLiveActivity()
    }
}

// MARK: - SnapshotEntry

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: SpendingSnapshot
}

// MARK: - SnapshotProvider

struct SnapshotProvider: TimelineProvider {
    func placeholder(in _: Context) -> SnapshotEntry {
        SnapshotEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        let snapshot = context.isPreview ? .placeholder : (SpendingSnapshot.load() ?? .placeholder)
        completion(SnapshotEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let snapshot = SpendingSnapshot.load() ?? .placeholder
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86400))
        // A second entry at midnight shows today as zero until the app writes new totals.
        completion(Timeline(
            entries: [SnapshotEntry(date: .now, snapshot: snapshot), SnapshotEntry(date: midnight, snapshot: snapshot)],
            policy: .after(midnight.addingTimeInterval(60)),
        ))
    }
}

// MARK: - SpendingWidget

struct SpendingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "spending", provider: SnapshotProvider()) { entry in
            SpendingWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetBackground() }
                .widgetURL(DeepLink.overview.url)
        }
        .configurationDisplayName("Spending")
        .description("Today's and this month's spending, your budget and a quick + button.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - WidgetBackground

private struct WidgetBackground: View {
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        if mode == .fullColor {
            MeshGradient(
                width: 2, height: 2,
                points: [[0, 0], [1, 0], [0, 1], [1, 1]],
                colors: [Color(hex: 0x4F3BFF), Color(hex: 0x9B4DFF), Color(hex: 0x7C3AED), Color(hex: 0xE0479E)],
            )
        } else {
            Color.clear
        }
    }
}

// MARK: - SpendingWidgetView

struct SpendingWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode

    let entry: SnapshotEntry

    private var snapshot: SpendingSnapshot { entry.snapshot }
    private var today: Double {
        Calendar.current.isDate(snapshot.day, inSameDayAs: entry.date) ? snapshot.todaySpent : 0
    }

    var body: some View {
        switch family {
        case .systemMedium: medium
        case .systemLarge: large
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text("Today")
                    .font(.subheadline.weight(.semibold))
                    .opacity(0.8)
                Spacer()
                AddButton()
            }
            Spacer(minLength: 4)
            Text(snapshot.money(today))
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .monospacedDigit()
                .widgetAccentable()
            Text("Month \(snapshot.money(snapshot.monthSpent, compact: true))")
                .font(.caption.weight(.semibold))
                .opacity(0.8)
                .lineLimit(1)
            if let progress = snapshot.budgetProgress {
                BudgetBar(progress: progress)
                    .padding(.top, 8)
            }
        }
        .foregroundStyle(.white)
    }

    private var medium: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Today")
                    .font(.subheadline.weight(.semibold))
                    .opacity(0.8)
                Text(snapshot.money(today))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .monospacedDigit()
                    .widgetAccentable()
                Text("This month \(snapshot.money(snapshot.monthSpent, compact: true))")
                    .font(.caption.weight(.semibold))
                    .opacity(0.8)
                Spacer(minLength: 6)
                if let progress = snapshot.budgetProgress, let left = snapshot.budgetLeft {
                    Text(left >= 0
                        ? "\(snapshot.money(left, compact: true)) left"
                        : "\(snapshot.money(-left, compact: true)) over")
                        .font(.caption2.weight(.bold))
                        .opacity(0.85)
                    BudgetBar(progress: progress)
                }
            }
            VStack(spacing: 8) {
                WeekBars(values: snapshot.week)
                HStack(spacing: 8) {
                    QuickButton(title: "Expense", symbol: "minus", kind: .expense)
                    QuickButton(title: "Income", symbol: "plus", kind: .income)
                }
            }
        }
        .foregroundStyle(.white)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 14) {
            medium.frame(height: 140)
            Divider().overlay(.white.opacity(0.3))
            VStack(spacing: 10) {
                ForEach(snapshot.recent.prefix(4)) { item in
                    HStack(spacing: 10) {
                        Image(systemName: item.symbol)
                            .font(.caption.weight(.bold))
                            .frame(width: 28, height: 28)
                            .background(.white.opacity(0.2), in: .rect(cornerRadius: 8))
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        Text(snapshot.money(item.amount, sign: item.amount > 0))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
    }
}

// MARK: - AddButton

private struct AddButton: View {
    var body: some View {
        Button(intent: OpenNewTransactionIntent(kind: .expense)) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .bold))
                .frame(width: 30, height: 30)
                .background(.white.opacity(0.25), in: .circle)
        }
        .buttonStyle(.plain)
        .widgetAccentable()
    }
}

// MARK: - QuickButton

private struct QuickButton: View {
    let title: LocalizedStringResource
    let symbol: String
    let kind: TransactionKindEntity

    var body: some View {
        Button(intent: OpenNewTransactionIntent(kind: kind)) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.bold))
                .labelStyle(.titleAndIcon)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(.white.opacity(0.22), in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - BudgetBar

private struct BudgetBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.25))
                Capsule()
                    .fill(.white)
                    .frame(width: max(6, proxy.size.width * progress))
                    .widgetAccentable()
            }
        }
        .frame(height: 6)
    }
}

// MARK: - WeekBars

private struct WeekBars: View {
    let values: [Double]

    var body: some View {
        let maxValue = max(values.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(values.indices, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(index == values.count - 1 ? 1 : 0.4))
                    .frame(height: max(4, 60 * values[index] / maxValue))
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 60, alignment: .bottom)
        .widgetAccentable()
    }
}

// MARK: - LockScreenWidget

struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "lockScreen", provider: SnapshotProvider()) { entry in
            LockScreenView(entry: entry)
                .containerBackground(for: .widget) { Color.clear }
                .widgetURL(DeepLink.add(.expense).url)
        }
        .configurationDisplayName("Today")
        .description("Today's spending on the Lock Screen. Tap to add an expense.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - LockScreenView

struct LockScreenView: View {
    @Environment(\.widgetFamily) private var family

    let entry: SnapshotEntry

    private var snapshot: SpendingSnapshot { entry.snapshot }
    private var today: Double {
        Calendar.current.isDate(snapshot.day, inSameDayAs: entry.date) ? snapshot.todaySpent : 0
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            if let progress = snapshot.budgetProgress {
                Gauge(value: progress) {
                    Image(systemName: "plus")
                } currentValueLabel: {
                    Text(snapshot.money(today, compact: true))
                        .minimumScaleFactor(0.4)
                }
                .gaugeStyle(.accessoryCircularCapacity)
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: "plus").font(.caption.weight(.bold))
                        Text(snapshot.money(today, compact: true))
                            .font(.caption2.weight(.semibold))
                            .minimumScaleFactor(0.4)
                    }
                    .padding(4)
                }
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label("Today", systemImage: "plus.circle.fill")
                    .font(.caption.weight(.semibold))
                Text(snapshot.money(today))
                    .font(.headline)
                    .monospacedDigit()
                    .widgetAccentable()
                Text("Month \(snapshot.money(snapshot.monthSpent, compact: true))")
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            Text("Today \(snapshot.money(today))")
        }
    }
}

// MARK: - AddExpenseControl

struct AddExpenseControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.levochkaa.xpenses.addExpense") {
            ControlWidgetButton(action: OpenNewTransactionIntent(kind: .expense)) {
                Label("Add Expense", systemImage: "plus.circle.fill")
            }
        }
        .displayName("Add Expense")
        .description("Opens xpenses on a new expense.")
    }
}

#Preview(as: .systemSmall) {
    SpendingWidget()
} timeline: {
    SnapshotEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemMedium) {
    SpendingWidget()
} timeline: {
    SnapshotEntry(date: .now, snapshot: .placeholder)
}
