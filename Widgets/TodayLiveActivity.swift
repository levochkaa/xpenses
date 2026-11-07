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
                        ActivityBudgetLine(attributes: attributes, state: state)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: "creditcard.fill")
                    .foregroundStyle(Color.highlight)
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
                    .foregroundStyle(Color.highlight)
            }
            .widgetURL(DeepLink.overview.url)
            .keylineTint(.brand)
        }
    }
}

// MARK: - LockScreenActivity

#Preview("Lock Screen", as: .content, using: TodayActivityAttributes(currencyCode: "USD", currencySymbol: "$")) {
    TodayLiveActivity()
} contentStates: {
    TodayActivityAttributes.ContentState(
        spent: 42.8, income: 0, count: 3, lastTitle: "Coffee", lastSymbol: "fork.knife", lastColorHex: 0xFF4F9A,
        lastAmount: -4.5, dailyAllowance: 80, monthSpent: 1284.5, monthBudget: 2500,
    )
}
