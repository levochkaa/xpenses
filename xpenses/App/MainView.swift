// MainView.swift

import StoreKit
import SwiftData
import SwiftUI

// MARK: - MainView

struct MainView: View {
    @AppStorage("onboardingPaywallShown", store: .shared) private var onboardingPaywallShown = false
    @AppStorage("reviewAskedAt", store: .shared) private var reviewAskedAt = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    @Query(sort: \Category.order) private var categories: [Category]
    @Query(sort: \WalletTransaction.timestamp, order: .reverse) private var transactions: [WalletTransaction]
    @Query private var currencies: [DynamicCurrency]
    @Query private var icons: [DynamicWalletIcon]

    @State private var router = Router.shared
    @State private var rates = Rates.shared
    @State private var store = Store.shared
    @State private var budget = Budget.shared

    private var library: Library {
        Library(
            wallets: wallets,
            categories: categories,
            transactions: transactions,
            currencies: currencies,
            icons: icons,
            rates: rates.rates(base: Library.General.resolve(currencies).code),
        )
    }

    /// Changes whenever something the widgets show changes.
    private var fingerprint: [Double] {
        [
            Double(transactions.count),
            transactions.reduce(0) { $0 + $1.amount },
            wallets.reduce(0) { $0 + $1.balance },
            transactions.first?.timestamp.timeIntervalSince1970 ?? 0,
            Double(rates.rates(base: library.general.code).count),
            budget.monthly ?? 0,
        ]
    }

    var body: some View {
        TabView(selection: $router.tab) {
            Tab(value: AppTab.overview) { OverviewView().hidingSystemTabBar() }
            Tab(value: AppTab.transactions) { TransactionsView().hidingSystemTabBar() }
            Tab(value: AppTab.analytics) { AnalyticsView().hidingSystemTabBar() }
            Tab(value: AppTab.settings) { SettingsView().hidingSystemTabBar() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FloatingTabBar(selection: $router.tab) { router.add() }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .sheet(item: $router.editor) { request in
            TransactionEditor(request: request)
                .environment(\.library, library)
        }
        .sheet(item: $router.paywall) { feature in
            PaywallView(feature: feature)
        }
        .fullScreenCover(isPresented: .init(
            get: { !onboardingPaywallShown && store.initialized && !store.isSubscribed && !Persistence.isDemo },
            set: { if !$0 { onboardingPaywallShown = true } },
        )) {
            PaywallView(feature: nil)
        }
        .environment(\.library, library)
        .onOpenURL { url in
            if let link = DeepLink(url: url) { router.open(link) }
        }
        .task {
            if !Persistence.isDemo { Dedupe.run() }
            await VoiceEntryController.shared.endStaleActivities()
        }
        #if DEBUG
        .task { await openForScreenshots() }
        .task { await SpeechBench.runIfRequested() }
        #endif
        .task(id: library.general.code) {
            await rates.refresh(base: library.general.code)
        }
        .onChange(of: fingerprint) { AppSync.refresh() }
        .onChange(of: transactions.count(where: { !$0.example })) { _, count in
            // Asks for a rating after the 5th, 25th and 100th real transaction, never on first launch.
            guard !Persistence.isDemo, let milestone = [5, 25, 100].last(where: { count >= $0 }),
                  milestone > reviewAskedAt else { return }
            reviewAskedAt = milestone
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                requestReview()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            if !Persistence.isDemo { Dedupe.run() }
            AppSync.refresh()
            Task { await rates.refresh(base: library.general.code) }
        }
    }
}

private extension View {
    func hidingSystemTabBar() -> some View {
        toolbarVisibility(.hidden, for: .tabBar)
    }
}

#if DEBUG
fileprivate extension MainView {
    /// `-tab analytics`, `-openEditor "coffee 4.5"` and `-openWallets` for App Store screenshots.
    func openForScreenshots() async {
        let info = ProcessInfo.processInfo
        switch info.argumentValue("-tab") {
        case "transactions": router.tab = .transactions
        case "analytics": router.tab = .analytics
        case "settings": router.tab = .settings
        default: break
        }
        if info.arguments.contains("-paywall") {
            try? await Task.sleep(for: .milliseconds(600))
            router.paywall = .wallets
        }
        if let phrase = info.argumentValue("-openEditor") {
            try? await Task.sleep(for: .milliseconds(600))
            if let result = await QuickEntryParser.parse(phrase, library: Library.fetch(), useModel: false) {
                router.add(draft: result.draft)
            }
        }
    }
}
#endif
