// PaywallView.swift

import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = Store.shared

    /// The feature that led here, shown first. Nil after onboarding.
    let feature: Feature?

    private var features: [Feature] {
        guard let feature else { return Feature.allCases }
        return [feature] + Feature.allCases.filter { $0 != feature }
    }

    var body: some View {
        SubscriptionStoreView(productIDs: store.ids) {
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    AppIconView(scale: 0.8)
                        .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("xpenses+")
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                        Text("Everything you need to see where your money goes.")
                            .font(.subheadline.weight(.medium))
                            .opacity(0.85)
                    }
                    .foregroundStyle(.white)
                    Spacer(minLength: 0)
                }
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                    spacing: 10,
                ) {
                    ForEach(features) { feature in
                        HStack(spacing: 10) {
                            SymbolTile(symbol: feature.symbol, color: feature.color, size: 32)
                            Text(feature.title)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(.white.opacity(0.14), in: .rect(cornerRadius: 16, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 56)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color.brandFill.ignoresSafeArea())
        }
        .subscriptionStoreControlStyle(.compactPicker)
        .subscriptionStoreButtonLabel(.multiline)
        .storeButton(.visible, for: .cancellation)
        .storeButton(.visible, for: .restorePurchases)
        .storeButton(.visible, for: .policies)
        .subscriptionStorePolicyDestination(url: .terms, for: .termsOfService)
        .subscriptionStorePolicyDestination(url: .privacy, for: .privacyPolicy)
        .tint(.brand)
        .onInAppPurchaseCompletion { _, result in
            guard case .success(.success(.verified)) = result else { return }
            await store.refresh()
            dismiss()
        }
    }
}
