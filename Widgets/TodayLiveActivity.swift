// TodayLiveActivity.swift

import ActivityKit
import SwiftUI
import WidgetKit

// MARK: - TodayLiveActivity

struct TodayLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TodayActivityAttributes.self) { context in
            LockScreenActivity(attributes: context.attributes, state: context.state)
                .padding(16)
                .activityBackgroundTint(Color(hex: 0x1A1440).opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let attributes = context.attributes
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Today")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(attributes.money(state.spent))
                            .font(.title2.weight(.bold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Link(destination: DeepLink.add(.expense).url) {
                        Image(systemName: "plus")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.brand, in: .circle)
                    }
                    .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        if let title = state.lastTitle, let amount = state.lastAmount {
                            HStack(spacing: 8) {
                                Image(systemName: state.lastSymbol ?? "circle.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 24, height: 24)
                                    .background(Color(hex: state.lastColorHex ?? 0x5B4BFF), in: .rect(cornerRadius: 7))
                                Text(title).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Spacer()
                                Text(attributes.money(amount, sign: amount > 0))
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                            }
                        }
                        BudgetLine(attributes: attributes, state: state)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: "creditcard.fill")
                    .foregroundStyle(Brand.gradient)
            } compactTrailing: {
                Text(Money.format(
                    state.spent,
                    code: attributes.currencyCode,
                    symbol: attributes.currencySymbol,
                    compact: true,
                ))
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: 64)
            } minimal: {
                Image(systemName: "creditcard.fill")
                    .foregroundStyle(Brand.gradient)
            }
            .widgetURL(DeepLink.overview.url)
            .keylineTint(.brand)
        }
    }
}

// MARK: - LockScreenActivity

private struct LockScreenActivity: View {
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
            BudgetLine(attributes: attributes, state: state)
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

// MARK: - BudgetLine

private struct BudgetLine: View {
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

#Preview("Lock Screen", as: .content, using: TodayActivityAttributes(currencyCode: "USD", currencySymbol: "$")) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState(
        spent: 42.8, income: 0, count: 3, lastTitle: "Coffee", lastSymbol: "fork.knife", lastColorHex: 0xFF4F9A,
        lastAmount: -4.5, dailyAllowance: 80, monthSpent: 1284.5, monthBudget: 2500,
    )
}
