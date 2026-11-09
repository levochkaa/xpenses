// PaywallView.swift

import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var store = Store.shared
    /// The lifetime offer is the default while it runs; after it, the annual plan.
    @State private var plan = Offer.endsAt == nil || Offer.isActive() ? Plan.lifetime : Plan.annual
    @State private var purchasing = false
    @State private var failed = false
    /// The plans go beside the features when the sheet is wider than tall: the unfolded iPhone Duo and iPad.
    @State private var wide = false

    /// The feature that led here, shown first. Nil after onboarding.
    let feature: Feature?

    private var features: [Feature] {
        guard let feature else { return Feature.allCases }
        return [feature] + Feature.allCases.filter { $0 != feature }
    }

    private var terms: String {
        guard let product = store.products[plan] else { return " " }
        return switch plan {
        case .lifetime: String(localized: "One-time purchase: \(product.displayPrice)")
        case .annual: String(localized: "Renews every year at \(product.displayPrice). Cancel anytime.")
        case .monthly: String(localized: "Renews every month at \(product.displayPrice). Cancel anytime.")
        }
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
                Text("Unlock every feature")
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
                            Text("Continue")
                        }
                    }
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .foregroundStyle(Color.brandFill)
                }
                .buttonStyle(.glassProminent)
                .tint(.white)
                .disabled(purchasing || store.products[plan] == nil)
                .padding(.top, 14)

                Text(terms)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)

                HStack(spacing: 18) {
                    Button("Restore") { Task { await store.restore()
                        if store.isSubscribed { dismiss() }
                    } }
                    Button("Terms") { openURL(.terms) }
                    Button("Privacy") { openURL(.privacy) }
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.top, 8)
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
                            Text(saving.twelveMonths, format: product.priceFormatStyle)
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
                        Text(String(localized: "\((product.price / 12).formatted(product.priceFormatStyle)) / month"))
                            .font(.headline.monospacedDigit())
                    } else if let product {
                        Text(price(item, product))
                            .font(.headline.monospacedDigit())
                        if item == .lifetime, offer {
                            Text(Offer.original(of: product.price), format: product.priceFormatStyle)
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

    /// The lifetime offer leads while it runs; after it, the plans go from monthly to lifetime with the annual
    /// plan in the middle.
    private func order(offer: Bool) -> [Plan] {
        offer ? [.lifetime, .annual, .monthly] : [.monthly, .annual, .lifetime]
    }

    private func price(_ item: Plan, _ product: Product) -> String {
        switch item {
        case .lifetime: product.displayPrice
        case .annual: String(localized: "\(product.displayPrice) / year")
        case .monthly: String(localized: "\(product.displayPrice) / month")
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
