// PaywallView.swift

import SwiftUI
import StoreKit
import SafariServices

enum Feature: String, Identifiable, CaseIterable {
    case edit, analytics, icons, currencies
    
    var id: String { rawValue }
    var title: String {
        switch self {
        case .edit: "Edit transactions"
        case .analytics: "Analyze xpenses"
        case .icons: "Custom icons"
        case .currencies: "Custom currencies"
        }
    }
    var icon: String {
        switch self {
        case .edit: "pencil"
        case .analytics: "chart.xyaxis.line"
        case .icons: "star"
        case .currencies: "dollarsign.circle"
        }
    }
}

struct PaywallView: View {
    @State private var store: Store = .shared
    @Environment(\.dismiss) private var dismiss
    
    private var width: CGFloat { screenSize.width / 2 - 16 }
    
    var body: some View {
        SubscriptionStoreView(productIDs: store.ids) {
            VStack(spacing: 10) {
                AppIconView()
                    .padding(.top)
                
                Text("xpenses+")
                    .font(.largeTitle)
                    .bold()
                
                LazyVGrid(columns: [
                    .init(.fixed(width), spacing: 5, alignment: .leading),
                    .init(.fixed(width), spacing: 5, alignment: .leading)
                ]) {
                    ForEach(Feature.allCases) { feature in
                        self.feature(icon: feature.icon, title: feature.title)
                    }
                }
                
                feature(icon: "lock.open", title: "No limits", width: width * 2 + 5, alignment: .center)
            }
        }
        .storeButton(.hidden, for: .redeemCode)
        .storeButton(.visible, for: .restorePurchases)
        .storeButton(.visible, for: .cancellation)
        .subscriptionStoreControlStyle(.prominentPicker)
        .subscriptionStoreButtonLabel(.action)
        .subscriptionStorePolicyDestination(for: .termsOfService) { policy(.terms) }
        .subscriptionStorePolicyDestination(for: .privacyPolicy) { policy(.privacy) }
        .onInAppPurchaseCompletion { product, result in
            guard case .success(.success(.verified(let transaction))) = result else { return }
            await store.update(transaction.subscriptionStatus)
            dismiss()
        }
        .interactiveDismissDisabled()
    }
    
    func feature(icon: String, title: String, width: CGFloat? = nil, alignment: Alignment? = nil) -> some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: icon)
                Text(title)
                    .lineLimit(1)
            }
            .font(.headline)
        }
        .padding(5)
        .frame(width: width ?? self.width, alignment: alignment ?? .leading)
        .background(.bar)
        .clipShape(.rect(cornerRadius: 10))
    }
    
    func policy(_ url: URL) -> some View {
        Safari(url: url)
            .frame(width: screenSize.width)
            .ignoresSafeArea()
    }
}

struct Safari: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

#Preview {
    PaywallView()
}
