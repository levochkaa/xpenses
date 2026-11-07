// WidgetViews.swift

import SwiftUI
import WidgetKit

// MARK: - SnapshotEntry

// Widget and Live Activity views live here, not in the extension, so the app can draw them in
// `-marketing` scenes for App Store screenshots.

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: SpendingSnapshot
}

// MARK: - WidgetBackground

struct WidgetBackground: View {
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
    @Environment(\.widgetFamily) private var environmentFamily
    @Environment(\.widgetRenderingMode) private var mode

    let entry: SnapshotEntry
    /// Set by `-marketing` scenes, which draw the widget outside WidgetKit.
    var familyOverride: WidgetFamily?

    private var family: WidgetFamily { familyOverride ?? environmentFamily }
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
                MicButton()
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
            Spacer(minLength: 6)
            HStack(spacing: 6) {
                QuickButton(title: "Expense", symbol: "minus", kind: .expense, iconOnly: true)
                QuickButton(title: "Income", symbol: "plus", kind: .income, iconOnly: true)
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
                    MicButton()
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

// MARK: - MicButton

/// Starts a voice entry without opening the app.
private struct MicButton: View {
    var body: some View {
        Button(intent: VoiceEntryIntent()) {
            Image(systemName: "mic.fill")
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
    var iconOnly = false

    var body: some View {
        Button(intent: OpenNewTransactionIntent(kind: kind)) {
            Label(title, systemImage: symbol)
                .font(iconOnly ? .body.weight(.bold) : .caption.weight(.bold))
                .labelStyle(iconOnly ? AnyLabelStyle(.iconOnly) : AnyLabelStyle(.titleAndIcon))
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

// MARK: - LockScreenView

struct LockScreenView: View {
    @Environment(\.widgetFamily) private var environmentFamily

    let entry: SnapshotEntry
    var familyOverride: WidgetFamily?

    private var family: WidgetFamily { familyOverride ?? environmentFamily }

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

// MARK: - LockScreenActivity

struct LockScreenActivity: View {
    let attributes: TodayActivityAttributes
    let state: TodayActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Spent today")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                    Text(attributes.money(state.spent))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                Spacer()
                HStack(spacing: 8) {
                    Link(destination: DeepLink.add(.income).url) {
                        circle("plus", color: .income)
                    }
                    Link(destination: DeepLink.add(.expense).url) {
                        circle("minus", color: .brand)
                    }
                }
            }
            if let title = state.lastTitle, let amount = state.lastAmount {
                HStack(spacing: 8) {
                    Image(systemName: state.lastSymbol ?? "circle.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Color(hex: state.lastColorHex ?? 0x5B4BFF), in: .rect(cornerRadius: 6))
                    Text("Last: \(title)")
                        .lineLimit(1)
                    Spacer()
                    Text(attributes.money(amount, sign: amount > 0))
                        .monospacedDigit()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
            }
            ActivityBudgetLine(attributes: attributes, state: state)
        }
    }

    private func circle(_ symbol: String, color: Color) -> some View {
        Image(systemName: symbol)
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(color, in: .circle)
    }
}

// MARK: - ActivityBudgetLine

struct ActivityBudgetLine: View {
    let attributes: TodayActivityAttributes
    let state: TodayActivityAttributes.ContentState

    var body: some View {
        if let budget = state.monthBudget, budget > 0 {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    if let daily = state.dailyAllowance {
                        Text("\(attributes.money(max(daily - state.spent, 0))) left for today")
                    }
                    Spacer()
                    Text("\(attributes.money(state.monthSpent)) / \(attributes.money(budget))")
                        .foregroundStyle(.white.opacity(0.7))
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.2))
                        Capsule()
                            .fill(state.monthSpent > budget
                                ? AnyShapeStyle(Color.expense)
                                : AnyShapeStyle(Brand.gradient))
                                .frame(width: max(6, proxy.size.width * min(state.monthSpent / budget, 1)))
                    }
                }
                .frame(height: 6)
            }
        } else {
            Text("\(state.count) transactions today")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}

// MARK: - AnyLabelStyle

private struct AnyLabelStyle: LabelStyle {
    private let make: (Configuration) -> AnyView

    init(_ style: some LabelStyle) {
        self.make = { AnyView(style.makeBody(configuration: $0)) }
    }

    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}
