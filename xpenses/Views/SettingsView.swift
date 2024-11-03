// SettingsView.swift

import SwiftUI

struct SettingsView: View {
    @State private var showMailView = false
    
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
            .sheet(isPresented: $showMailView) {
                mailView
            }
        }
    }
    
    var mailView: MailView {
        MailView(
            subject: "xpenses: suggestion/issue",
            toRecipients: ["levochkaaa@icloud.com"],
            body: ""
        )
    }
}
