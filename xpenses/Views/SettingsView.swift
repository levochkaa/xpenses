// SettingsView.swift

import SwiftUI
import StoreKit

struct SettingsView: View {
    @State private var showMailView = false
    @State private var showPolicy: URL?
    @State private var showOfferCodeRedemption = false
    @State private var showSelectCurrency = false
    @State private var showCategories = false
    
    @State private var rates: Rates = .shared
    @State private var store: Store = .shared
    @State private var dataStore: DataStore = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
    @Environment(\.modelActor) private var modelActor
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    
    @AppStorage("colorScheme") private var myColorScheme: MyColorScheme = .automatic
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Categories", systemImage: "archivebox") {
                        showCategories = true
                    }
                    Button("General Currency", systemImage: "dollarsign") {
                        if isSubscribed {
                            showSelectCurrency = true
                        } else {
                            Navigation.shared.present(.paywall(feature: .generalCurrency))
                        }
                    }
                    let fallback = self.colorScheme == .dark ? (MyColorScheme.dark.image ?? "") : (MyColorScheme.light.image ?? "")
                    Picker("Theme", selection: $myColorScheme) {
                        ForEach(MyColorScheme.allCases) { colorScheme in
                            Label(
                                colorScheme.title,
                                systemImage: colorScheme.image ?? fallback
                            )
                            .tag(colorScheme)
                        }
                    }
                    Button("Language", systemImage: "globe") {
                        openURL(.settings)
                    }
                    Button("Mail developer", systemImage: "envelope") {
                        if MailView.canSendMail {
                            showMailView = true
                        } else {
                            mailView.sendMailByURL()
                        }
                    }
                } header: {
                    Text("App")
                }
                
                Section {
                    if !isSubscribed {
                        Button("Subscribe to xpenses+", systemImage: "star") {
                            Navigation.shared.present(.paywall(feature: .default))
                        }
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
                
//                Text("\(Bundle.appVersion) (\(Bundle.buildVersion))")
//                    .frame(maxWidth: .infinity)
//                    .listRowBackground(Color.clear)
            }
            .preferredColorScheme(myColorScheme.colorScheme)
            .foregroundStyle(.primary)
            .navigationTitle("Settings")
            .sheet(isPresented: $showMailView) { mailView }
            .sheet(item: $showPolicy) { policyView($0) }
            .offerCodeRedemption(isPresented: $showOfferCodeRedemption)
            .sheet(isPresented: $showSelectCurrency) {
                SelectCurrencyView(currency: $rates.generalCurrency)
                    .presentationCornerRadius(30)
            }
            .navigationDestination(isPresented: $showCategories) {
                CategoriesView()
            }
            .onChange(of: rates.generalCurrency) { _, newGeneralCurrency in
                Task.background {
                    await dataStore.currencies.forEach { $0.isGeneral = false }
                    await modelActor.edit(model: newGeneralCurrency) { $0.isGeneral = true }
                    await rates.fetchGeneralCurrencyIfNeeded()
                }
            }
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

enum MyColorScheme: String, CaseIterable, Identifiable {
    case automatic, light, dark
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
            case .automatic: "Automatic"
            case .light: "Light"
            case .dark: "Dark"
        }
    }
    
    var image: String? {
        switch self {
            case .automatic: nil
            case .light: "sun.max"
            case .dark: "moon"
        }
    }
    
    var colorScheme: ColorScheme? {
        switch self {
            case .automatic: nil
            case .light: .light
            case .dark: .dark
        }
    }
}
