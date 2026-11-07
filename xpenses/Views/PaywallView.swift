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
            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 10) {
                        AppIconView(scale: 1.1)
                            .shadow(color: Color.brand.opacity(0.5), radius: 20, y: 10)
                        Text("xpenses+")
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Everything you need to see where your money goes.")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(.top, 36)

                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(features) { feature in
                            HStack(alignment: .top, spacing: 14) {
                                SymbolTile(symbol: feature.symbol, color: feature.color, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(feature.title)
                                        .font(.headline)
                                    Text(feature.subtitle)
                                        .font(.subheadline)
                                        .opacity(0.8)
                                }
                                .foregroundStyle(.white)
                            }
                        }
                    }
                    .padding(20)
                    .background(.white.opacity(0.12), in: .rect(cornerRadius: 26, style: .continuous))
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Brand.mesh.ignoresSafeArea())
        }
        .subscriptionStoreControlStyle(.prominentPicker)
        .subscriptionStoreButtonLabel(.multiline)
        .storeButton(.visible, for: .restorePurchases)
        .storeButton(.visible, for: .policies)
        .subscriptionStorePolicyDestination(url: .terms, for: .termsOfService)
        .subscriptionStorePolicyDestination(url: .privacy, for: .privacyPolicy)
        .tint(.brand)
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.bold))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .padding(.trailing, 16)
            .padding(.top, 8)
            .accessibilityLabel(Text("Close"))
        }
        .onInAppPurchaseCompletion { _, result in
            guard case .success(.success(.verified)) = result else { return }
            await store.refresh()
            dismiss()
        }
    }
}
