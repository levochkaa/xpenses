// PaywallView.swift

import SwiftUI
import StoreKit

enum Feature: String, Identifiable, CaseIterable {
    case edit, analytics, icons, currencies
    
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var description: String {
        switch self {
        case .edit: "Transactions anytime"
        case .analytics: "Analyze your xpenses"
        case .icons: "Customize wallet icons"
        case .currencies: "Add custom currencies"
        }
    }
    var icon: Image {
        switch self {
        case .edit: Image(systemName: "pencil")
        case .analytics: Image(systemName: "chart.xyaxis.line")
        case .icons: Image(systemName: "star")
        case .currencies: Image(systemName: "dollarsign.circle")
        }
    }
}

struct PaywallView: View {
    @Environment(\.store) private var store
    @Environment(\.dismiss) private var dismiss
    
    private var width: CGFloat { screenSize.width / 2 - 16 }
    
    var body: some View {
        SubscriptionStoreView(productIDs: store.ids) {
            VStack(spacing: 10) {
                Image("icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .clipShape(.rect(cornerRadius: 20))
                    .padding(.top)
                
                Text("xpenses+")
                    .font(.largeTitle)
                    .bold()
                
                LazyVGrid(columns: [
                    .init(.fixed(width), spacing: 5, alignment: .leading),
                    .init(.fixed(width), spacing: 5, alignment: .leading)
                ]) {
                    ForEach(Feature.allCases) { feature in
                        VStack(alignment: .leading) {
                            HStack {
                                feature.icon
                                Text(feature.title)
                            }
                            .font(.headline)
                            Text(feature.description)
                                .font(.subheadline)
                                .lineLimit(1)
                        }
                        .padding(5)
                        .frame(width: width, alignment: .leading)
                        .background(.bar)
                        .clipShape(.rect(cornerRadius: 10))
                    }
                }
                
                VStack(alignment: .leading) {
                    HStack {
                        Image(systemName: "lock.open")
                        Text("No limits")
                    }
                    .font(.headline)
                }
                .padding(5)
                .frame(width: width * 2 + 5, alignment: .center)
                .background(.bar)
                .clipShape(.rect(cornerRadius: 10))
            }
        }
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
