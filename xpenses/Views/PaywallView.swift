// PaywallView.swift

import StoreKit
import SwiftUI

enum Feature: String, Identifiable, CaseIterable {
    case wallets
    case sync
    case analytics
    case generalCurrency
    case search
    case limits
    case edit
    case icons
    case currencies
    case etc

    static let `default`: Feature = .wallets

    var id: String { rawValue }
    var title: String {
        switch self {
        case .wallets: "Wallets"
        case .sync: "Synchronization"
        case .analytics: "Analytics"
        case .generalCurrency: "General Currency"
        case .search: "Search"
        case .limits: "No Limits"
        case .edit: "Edit Transactions"
        case .icons: "Custom Icons"
        case .currencies: "Custom Currencies"
        case .etc: "Additional Features"
        }
    }

    var description: String { "\(title).Description" }
    var icon: String {
        switch self {
        case .wallets: "creditcard"
        case .sync: "arrow.trianglehead.2.clockwise.rotate.90.icloud"
        case .analytics: "chart.xyaxis.line"
        case .generalCurrency: "dollarsign.circle"
        case .search: "magnifyingglass"
        case .limits: "lock.open"
        case .edit: "pencil"
        case .icons: "photo"
        case .currencies: "dollarsign.circle"
        case .etc: "star"
        }
    }
}

struct CustomPaywallView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack {
                AppIconView()
                    .padding(.top)

                Text("xpenses+")
                    .font(.largeTitle)
                    .bold()

                ForEach(Feature.allCases) { feature in
                    HStack(alignment: .top) {
                        Image(systemName: feature.icon)
                            .font(.system(.largeTitle))
                        VStack {
                            Text(feature.title.localized)
                                .lineLimit(1)
                                .font(.title2)
                                .bold()
                            Text(feature.description.localized)
                                .lineLimit(2)
                                .font(.body)
                                .foregroundStyle(Color.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                }
            }
        }
        .background(colorScheme == .dark ? .dark : .white)
//        .overlay(alignment: .bottom) {}
    }
}

struct PaywallView: View {
    @State var feature: Feature

    init(feature: Feature = .wallets) {
        _feature = State(initialValue: feature)
    }

    @State private var store: Store = .shared
    @Environment(\.dismiss) private var dismiss

    private var width: CGFloat { screenSize.width - 16 }

    var body: some View {
        SubscriptionStoreView(productIDs: store.ids) {
            VStack(spacing: 10) {
                AppIconView()
                    .padding(.top)

                Text("xpenses+")
                    .font(.largeTitle)
                    .bold()

                TabView(selection: $feature) {
                    ForEach(Feature.allCases) { feature in
                        self.feature(feature)
                            .tag(feature)
                    }
                }
                .tabViewStyle(.page)
            }
        }
        .storeButton(.hidden, for: .redeemCode)
        .storeButton(.hidden, for: .restorePurchases)
        .storeButton(.visible, for: .cancellation)
        .subscriptionStoreControlStyle(.prominentPicker)
        .subscriptionStoreButtonLabel(.action)
//        .subscriptionStorePolicyDestination(for: .termsOfService) { policy(.terms) }
//        .subscriptionStorePolicyDestination(for: .privacyPolicy) { policy(.privacy) }
        .onInAppPurchaseCompletion { _, result in
            guard case let .success(.success(.verified(transaction))) = result else { return }
            await store.update(transaction.subscriptionStatus)
            dismiss()
        }
        .interactiveDismissDisabled()
    }

    @ViewBuilder func feature(_ feature: Feature) -> some View {
        VStack {
            Image(systemName: feature.icon)
                .font(.system(.largeTitle))
            Text(feature.title.localized)
                .lineLimit(1)
                .font(.title2)
                .bold()
            Text(feature.description.localized)
                .lineLimit(2)
                .font(.body)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(20)
        .background(.bar)
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal)
    }
}

#Preview {
    PaywallView()
}
