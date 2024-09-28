// PaywallView.swift

import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.store) private var store
    
    var body: some View {
        SubscriptionStoreView(productIDs: store.ids)
            .storeButton(.visible, for: .redeemCode)
            .storeButton(.visible, for: .restorePurchases)
            .storeButton(.visible, for: .cancellation)
            .subscriptionStoreControlStyle(.prominentPicker)
            .subscriptionStoreButtonLabel(.action)
            .subscriptionStoreControlBackground(.gradientMaterial)
            .subscriptionStorePolicyDestination(for: .termsOfService) {
                ScrollView {
                    Text(Constants.termsOfService)
                        .frame(width: screenSize.width - 10)
                }
            }
            .subscriptionStorePolicyDestination(for: .privacyPolicy) {
                ScrollView {
                    Text(Constants.privacyPolicy)
                        .frame(width: screenSize.width - 10)
                }
            }
    }
}

#Preview {
    PaywallView()
}
