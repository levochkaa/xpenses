// PaywallView.swift

import StoreKit
import SwiftUI

struct PaywallView: View {
    private static var defaultPlan: Plan {
        let plan = Offer.endsAt == nil || Offer.isActive() ? Plan.lifetime : Plan.annual
        return Store.shared.subscription?.productID == plan.rawValue ? .lifetime : plan
    }

    @Environment(\.dismiss) private var dismiss
    @State private var store = Store.shared
    /// The lifetime offer is the default while it runs; after it, the annual plan. A subscriber starts on the
    /// lifetime purchase when the default is the plan they already have.
    @State private var plan = PaywallView.defaultPlan
    @State private var purchasing = false
    @State private var failed = false
    /// The plans go beside the features when the sheet is wider than tall: the unfolded iPhone Duo and iPad.
    @State private var wide = false
    /// Plans whose free trial this person can still take.
    @State private var trialEligible = Set<Plan>()

    /// The feature that led here, shown first. Nil after onboarding.
    let feature: Feature?

    private var features: [Feature] {
        guard let feature else { return Feature.allCases }
        return [feature] + Feature.allCases.filter { $0 != feature }
    }

    /// The subscription this person already pays for: the paywall then changes plans.
    private var current: ActiveSubscription? { store.subscription }

    private var terms: String {
        guard let product = store.products[plan] else { return " " }
        let price = Self.price(product.price, product)
        if let current {
            return switchTerms(price: price, from: current)
        }
        if let trial = trial(plan) {
            let period = Self.period(trial.period)
            return switch plan {
            case .monthly: String(localized: "Free for \(period), then \(price) a month. Cancel anytime.")
            default: String(localized: "Free for \(period), then \(price) a year. Cancel anytime.")
            }
        }
        return switch plan {
        case .lifetime: String(localized: "One-time purchase: \(price)")
        case .annual: String(localized: "Renews every year at \(price). Cancel anytime.")
        case .monthly: String(localized: "Renews every month at \(price). Cancel anytime.")
        }
    }

    /// "Try for $0" with a free trial, "Subscribe" for a subscription, "Continue" for the lifetime purchase,
    /// "Change plan" for a subscriber's switch.
    private var buyTitle: String {
        guard let product = store.products[plan] else { return String(localized: "Continue") }
        if current != nil, plan != .lifetime { return String(localized: "Change plan") }
        if trial(plan) != nil { return String(localized: "Try for \(Self.price(0, product))") }
        return plan == .lifetime ? String(localized: "Continue") : String(localized: "Subscribe")
    }

    /// What a year costs month by month, and the annual plan's saving on it.
    private var annualSaving: (twelveMonths: Decimal, share: Double)? {
        guard let annual = store.products[.annual]?.price, let monthly = store.products[.monthly]?.price else {
            return nil
        }
        let twelveMonths = monthly * 12
        let share = 1 - NSDecimalNumber(decimal: annual / twelveMonths).doubleValue
        return share > 0.05 ? (twelveMonths, share) : nil
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.brandFill.ignoresSafeArea()
            if wide {
                HStack(spacing: 0) {
                    featureList
                    checkout
                        .frame(width: 430)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            } else {
                featureList
                    .safeAreaInset(edge: .bottom, spacing: 0) { checkout }
            }

            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .padding(.leading, 16)
                .padding(.top, 8)
        }
        .onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height * 1.15 } action: { wide = $0 }
        .preferredColorScheme(.dark)
        .task {
            Offer.start()
            await store.loadProducts()
            for (plan, product) in store.products
                where await product.subscription?.isEligibleForIntroOffer == true
            {
                trialEligible.insert(plan)
            }
        }
        .alert("Purchase didn't go through", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check your connection and try again.")
        }
    }

    private var featureList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                ForEach(features) { feature in
                    HStack(alignment: .top, spacing: 14) {
                        SymbolTile(symbol: feature.symbol, color: feature.color, size: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(feature.title)
                                .font(.headline)
                            Text(feature.subtitle)
                                .font(.subheadline)
                                .opacity(0.75)
                        }
                        .foregroundStyle(.white)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 64)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private var header: some View {
        HStack(spacing: 14) {
            AppIconView(scale: 0.7)
            VStack(alignment: .leading, spacing: 2) {
                Text("xpenses+")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                Text(current == nil ? "Unlock every feature" : "Change your plan")
                    .font(.headline)
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
        }
        .padding(.bottom, 6)
    }

    // MARK: - Checkout

    private var checkout: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let offer = Offer.isActive(at: context.date)
            VStack(spacing: 0) {
                let plans = order(offer: offer)
                ForEach(plans) { item in
                    if item != plans.first { Divider().padding(.leading, 44) }
                    row(item, offer: offer)
                }
                Button(action: buy) {
                    Group {
                        if purchasing {
                            ProgressView().tint(Color.brandFill)
                        } else {
                            Text(buyTitle)
                        }
                    }
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .foregroundStyle(Color.brandFill)
                }
                .buttonStyle(.glassProminent)
                .tint(.white)
                .disabled(purchasing || store.products[plan] == nil || isCurrent(plan))
                .padding(.top, 14)

                Text(terms)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(
                Color(white: 0.11)
                    .clipShape(.rect(topLeadingRadius: 26, topTrailingRadius: 26))
                    .ignoresSafeArea(edges: .bottom),
            )
        }
    }

    private func row(_ item: Plan, offer: Bool) -> some View {
        let product = store.products[item]
        let selected = plan == item
        let owned = isCurrent(item)
        return Button { plan = item } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.white : Color.secondary)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(item.title)
                            .font(.headline)
                        if item == .lifetime, offer {
                            badge(1 - Offer.share)
                        } else if item == .annual, !offer, let saving = annualSaving {
                            badge(saving.share)
                        }
                    }
                    if owned {
                        Text(current?.productID == item.rawValue ? "Current plan" : "From the next renewal")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if item == .lifetime, offer, let endsAt = Offer.endsAt {
                        HStack(spacing: 8) {
                            Text("Limited-time offer")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(timerInterval: Date.now...endsAt, countsDown: true)
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.brandFill, in: .capsule)
                        }
                    }
                    if item == .annual, !offer, let product, let saving = annualSaving {
                        HStack(spacing: 6) {
                            Text(Self.price(saving.twelveMonths, product))
                                .strikethrough()
                            Text(price(.annual, product))
                        }
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 6) {
                    if let product, item == .annual, !offer, annualSaving != nil {
                        Text(String(localized: "\(Self.price(product.price / 12, product)) / month"))
                            .font(.headline.monospacedDigit())
                    } else if let product {
                        Text(price(item, product))
                            .font(.headline.monospacedDigit())
                        if item == .lifetime, offer {
                            Text(Self.price(Offer.original(of: product.price), product))
                                .font(.subheadline.monospacedDigit())
                                .strikethrough()
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        ProgressView()
                    }
                }
            }
            .foregroundStyle(.white)
            .padding(.vertical, 12)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(owned)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func badge(_ share: Double) -> some View {
        Text(verbatim: "−\(Int((share * 100).rounded()))%")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Color.brandFill)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(.white, in: .rect(cornerRadius: 5))
    }

    /// A price in the store's currency, without ".00" when it is whole: "$25", "399 ₽", "$24.99". The currency's
    /// own sign stands where the locale writes its code, as in `Money.format`: "₽349" in English, not "RUB 349".
    static func price(_ value: Decimal, _ product: Product) -> String {
        let style = product.priceFormatStyle
        return price(value, style: Money.usesNarrowSymbol(style.currencyCode) ? style.presentation(.narrow) : style)
    }

    static func price(_ value: Decimal, style: Decimal.FormatStyle.Currency) -> String {
        let amount = NSDecimalNumber(decimal: value).doubleValue
        guard abs(amount - amount.rounded()) < 0.005 else { return value.formatted(style) }
        return value.formatted(style.precision(.fractionLength(0)))
    }

    /// "3 days", "1 week".
    static func period(_ period: Product.SubscriptionPeriod) -> String {
        var components = DateComponents()
        switch period.unit {
        case .day: components.day = period.value
        case .week: components.weekOfMonth = period.value
        case .month: components.month = period.value
        case .year: components.year = period.value
        @unknown default: components.day = period.value
        }
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        return formatter.string(from: components) ?? "\(period.value)"
    }

    /// What a subscriber reads before switching: when the new plan starts and that a lifetime purchase leaves the
    /// subscription running.
    private func switchTerms(price: String, from current: ActiveSubscription) -> String {
        switch plan {
        case .lifetime:
            return String(
                localized: "One-time purchase: \(price). Your subscription doesn't stop by itself: cancel it in Settings after the purchase.",
            )
        case .annual,
             .monthly:
            let renews = plan == .annual
                ? String(localized: "Renews every year at \(price).")
                : String(localized: "Renews every month at \(price).")
            guard !plan.isUpgrade(from: current.productID), let date = current.expirationDate else {
                return renews + " " +
                    String(localized: "Starts now. Apple refunds the unused part of your current plan.")
            }
            return renews + " "
                +
                String(
                    localized: "Starts on \(date.formatted(date: .long, time: .omitted)), when your current plan ends.",
                )
        }
    }

    /// The plan the subscription already is, or moves to at its next renewal: buying it again does nothing.
    private func isCurrent(_ item: Plan) -> Bool {
        current?.productID == item.rawValue || current?.renewsTo == item.rawValue
    }

    /// The plan's free trial, when it has one and this person has not used it.
    private func trial(_ plan: Plan) -> Product.SubscriptionOffer? {
        guard current == nil, trialEligible.contains(plan),
              let offer = store.products[plan]?.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        return offer
    }

    /// The lifetime offer leads while it runs; after it, the plans go from monthly to lifetime with the annual
    /// plan in the middle.
    private func order(offer: Bool) -> [Plan] {
        offer ? [.lifetime, .annual, .monthly] : [.monthly, .annual, .lifetime]
    }

    private func price(_ item: Plan, _ product: Product) -> String {
        let price = Self.price(product.price, product)
        return switch item {
        case .lifetime: price
        case .annual: String(localized: "\(price) / year")
        case .monthly: String(localized: "\(price) / month")
        }
    }

    private func buy() {
        purchasing = true
        Task {
            defer { purchasing = false }
            do {
                if try await store.purchase(plan) { dismiss() }
            } catch {
                failed = true
            }
        }
    }
}
