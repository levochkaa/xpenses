// MarketingScene.swift

#if DEBUG
import SwiftUI
import WidgetKit

/// System-looking scenes for App Store screenshots: `-demo -marketing lockscreen|homescreen|siri`.
/// They draw the real widget, Live Activity and Siri snippet views over a wallpaper, since the
/// simulator can't be scripted into those system surfaces.
struct MarketingScene: View {
    enum Kind: String {
        case lockscreen, homescreen, siri
    }

    static var requested: Kind? {
        ProcessInfo.processInfo.argumentValue("-marketing").flatMap(Kind.init(rawValue:))
    }

    let kind: Kind

    private var snapshot: SpendingSnapshot { AppSync.makeSnapshot(Library.fetch()) }
    /// A coffee at local prices, matching the screenshot captions ("coffee 4.50", «кофе 250»).
    private var coffee: Double {
        let prices: [String: Double] = [
            "usd": 4.5,
            "eur": 3.5,
            "gbp": 3.2,
            "rub": 250,
            "uah": 70,
            "kzt": 900,
            "try": 90,
        ]
        let code = snapshot.currencyCode.lowercased()
        if let price = prices[code] { return price }
        let scaled = 4.5 * (DemoData.scale[code] ?? 1)
        return scaled >= 10 ? (scaled / 10).rounded() * 10 : scaled
    }

    private var entry: SnapshotEntry { SnapshotEntry(date: .now, snapshot: snapshot) }

    private var activityState: TodayActivityAttributes.ContentState {
        let last = snapshot.recent.first
        return .init(
            spent: snapshot.todaySpent,
            income: snapshot.todayIncome,
            count: snapshot.todayCount,
            lastTitle: last?.title,
            lastSymbol: last?.symbol,
            lastColorHex: last?.colorHex,
            lastAmount: last?.amount,
            dailyAllowance: Budget.shared.dailyAllowance(spentThisMonth: snapshot.monthSpent - snapshot.todaySpent),
            monthSpent: snapshot.monthSpent,
            monthBudget: snapshot.monthBudget,
        )
    }

    var body: some View {
        ZStack {
            wallpaper
            switch kind {
            case .lockscreen: lockscreen
            case .homescreen: homescreen
            case .siri: siri
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(kind == .lockscreen)
    }

    private var wallpaper: some View {
        // Stands in for an iOS wallpaper so the scene reads as the Lock Screen: ink fading to night.
        LinearGradient(colors: [Color.brandFill, Color(hex: 0x0B0820)], startPoint: .top, endPoint: .bottom)
    }

    // MARK: Lock Screen

    private var lockscreen: some View {
        VStack(spacing: 0) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 78)
            Text("9:41")
                .font(.system(size: 104, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
            HStack(spacing: 14) {
                LockScreenView(entry: entry, familyOverride: .accessoryCircular)
                    .frame(width: 72, height: 72)
                    .background(.white.opacity(0.18), in: .circle)
                LockScreenView(entry: entry, familyOverride: .accessoryRectangular)
                    .frame(width: 170, height: 72, alignment: .leading)
                    .padding(.horizontal, 12)
                    .background(.white.opacity(0.18), in: .rect(cornerRadius: 18, style: .continuous))
            }
            .foregroundStyle(.white)
            .padding(.top, 8)
            Spacer()
            LockScreenActivity(
                attributes: TodayActivityAttributes(
                    currencyCode: snapshot.currencyCode,
                    currencySymbol: snapshot.currencySymbol,
                ),
                state: activityState,
            )
            .padding(18)
            .background(Color(hex: 0x1A1440).opacity(0.78), in: .rect(cornerRadius: 26, style: .continuous))
            // The system keeps a Live Activity about phone width on wide screens: 448pt on the unfolded iPhone Duo.
            .frame(maxWidth: 448)
            .padding(.horizontal, 14)
            .padding(.bottom, 120)
        }
    }

    // MARK: Home Screen

    private var homescreen: some View {
        // Portrait stacks the widgets; the unfolded iPhone Duo's landscape screen puts the large one beside them.
        ViewThatFits(in: .vertical) {
            VStack(spacing: 22) {
                smallWidgets
                widget(.systemLarge, width: 364, height: 380)
            }
            .padding(.top, 70)
            .frame(maxHeight: .infinity, alignment: .top)
            HStack(alignment: .top, spacing: 22) {
                smallWidgets
                widget(.systemLarge, width: 364, height: 362)
            }
            .frame(maxHeight: .infinity)
        }
    }

    private var smallWidgets: some View {
        VStack(spacing: 22) {
            widget(.systemMedium, width: 364, height: 170)
            HStack(spacing: 22) {
                widget(.systemSmall, width: 170, height: 170)
                VStack(spacing: 14) {
                    controlButton("plus.circle.fill", title: "Add Expense")
                    controlButton("chart.pie.fill", title: "Spending")
                }
                .frame(width: 170, height: 170)
            }
        }
    }

    // MARK: Siri

    private var siri: some View {
        ZStack {
            OverviewView()
                .environment(\.library, Library.fetch())
                .blur(radius: 14)
                .overlay(Color.black.opacity(0.35))
            VStack(spacing: 14) {
                Spacer()
                Text("“Log spending in xpenses”")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Text(
                    "“\(String(localized: "Coffee").lowercased()) \(coffee.formatted(.number.precision(.fractionLength(coffee.rounded() == coffee ? 0 : 2))))”",
                )
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                TransactionSnippet(
                    title: String(localized: "Coffee"),
                    symbol: "fork.knife",
                    color: Color(hex: 0xFF4F9A),
                    amount: Money.format(-coffee, code: snapshot.currencyCode, symbol: snapshot.currencySymbol),
                    snapshot: snapshot,
                )
                .glassEffect(.regular, in: .rect(cornerRadius: 30, style: .continuous))
                .padding(.horizontal, 14)
                .padding(.bottom, 54)
            }
        }
    }

    private func widget(_ family: WidgetFamily, width: CGFloat, height: CGFloat) -> some View {
        SpendingWidgetView(entry: entry, familyOverride: family)
            .padding(16)
            .frame(width: width, height: height)
            .background { WidgetBackground() }
            .clipShape(.rect(cornerRadius: 26, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 10)
    }

    private func controlButton(_ symbol: String, title: LocalizedStringResource) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Color.brand, in: .circle)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxHeight: .infinity)
        .glassEffect(.regular, in: .rect(cornerRadius: 28, style: .continuous))
    }
}
#endif
