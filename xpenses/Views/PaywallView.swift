// PaywallView.swift

import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.store) private var store
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        SubscriptionStoreView(productIDs: store.ids)
            .storeButton(.visible, for: .redeemCode)
            .storeButton(.visible, for: .restorePurchases)
            .storeButton(.visible, for: .cancellation)
            .subscriptionStoreControlStyle(.prominentPicker)
            .subscriptionStoreButtonLabel(.action)
            .subscriptionStorePolicyDestination(for: .termsOfService) { policy(Constants.termsOfService) }
            .subscriptionStorePolicyDestination(for: .privacyPolicy) { policy(Constants.privacyPolicy) }
            .onInAppPurchaseCompletion { product, result in
                guard case .success(.success(.verified(let transaction))) = result else { return }
                await store.update(transaction.subscriptionStatus)
                dismiss()
            }
    }
    
    func policy(_ text: String) -> some View {
        ScrollView {
            Text(text)
                .frame(width: screenSize.width - 10)
        }
    }
}

#Preview {
    PaywallView()
}
