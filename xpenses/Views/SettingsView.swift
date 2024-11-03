// SettingsView.swift

import SwiftUI
import StoreKit

struct SettingsView: View {
    @State private var showMailView = false
    @State private var showPolicy: URL?
    @State private var showOfferCodeRedemption = false
    
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
//    @Environment(\.requestReview) private var requestReview
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if !isSubscribed {
                        Button("subscribe to xpenses+", systemImage: "star") {
                            Navigation.shared.present(.paywall)
                        }
                        
                        Button("terms of service", systemImage: "doc.text") {
                            showPolicy = .terms
                        }
                        
                        Button("privacy policy", systemImage: "hand.raised") {
                            showPolicy = .privacy
                        }
                        
                        Button("reedem code", systemImage: "giftcard") {
                            showOfferCodeRedemption = true
                        }
                        
                        Button("restore purchases", systemImage: "arrow.clockwise") {
                            Task { try await AppStore.sync() }
                        }
                    }
                    
//                    Button("rate app", systemImage: "star") {
//                        requestReview()
//                    }
                    
                    Button("mail developer", systemImage: "envelope") {
                        if MailView.canSendMail {
                            showMailView = true
                        } else {
                            mailView.sendMailByURL()
                        }
                    }
                }
                
//                Text("\(Bundle.appVersion) (\(Bundle.buildVersion))")
//                    .frame(maxWidth: .infinity)
//                    .listRowBackground(Color.clear)
            }
            .foregroundStyle(.primary)
            .navigationTitle("settings")
            .sheet(isPresented: $showMailView) { mailView }
            .sheet(item: $showPolicy) { policyView($0) }
            .offerCodeRedemption(isPresented: $showOfferCodeRedemption)
        }
    }
    
    func policyView(_ url: URL) -> some View {
        Safari(url: url)
            .frame(width: screenSize.width)
            .ignoresSafeArea()
    }
    
    var mailView: MailView {
        MailView(
            subject: "xpenses: suggestion/issue",
            toRecipients: ["levochkaaa@icloud.com"],
            body: ""
        )
    }
}
