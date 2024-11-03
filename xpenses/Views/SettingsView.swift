// SettingsView.swift

import SwiftUI
import StoreKit

struct SettingsView: View {
    @State private var showMailView = false
    @State private var showPolicy: URL?
    @State private var showOfferCodeRedemption = false
    
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
    var body: some View {
        NavigationStack {
            Form {
                if !isSubscribed {
                    Section {
                        Button("Subscribe to xpenses+", systemImage: "star") {
                            Navigation.shared.present(.paywall)
                        }
                        
                        Button("Terms of Service", systemImage: "doc.text") {
                            showPolicy = .terms
                        }
                        
                        Button("Privacy Policy", systemImage: "hand.raised") {
                            showPolicy = .privacy
                        }
                        
                        Button("Reedem Code", systemImage: "giftcard") {
                            showOfferCodeRedemption = true
                        }
                        
                        Button("Restore Purchases", systemImage: "arrow.clockwise") {
                            Task { try await AppStore.sync() }
                        }
                    } header: {
                        Text("Subscription")
                    }
                }
                
                Section {
                    // TODO: General Currency
                } header: {
                    Text("App")
                }
                
                Section {
                    Button("Mail developer", systemImage: "envelope") {
                        if MailView.canSendMail {
                            showMailView = true
                        } else {
                            mailView.sendMailByURL()
                        }
                    }
                } header: {
                    Text("Other")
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
