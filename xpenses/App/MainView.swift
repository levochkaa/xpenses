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
    @State private var editorWidth: CGFloat?

    @State private var router = Router.shared
    /// Where the system stands its tab bar: the unfolded iPhone Duo. `nil` lays the tabs along the bottom.
    @State private var barEdge: HorizontalEdge?
    @State private var rates = Rates.shared
    @State private var store = Store.shared
    @State private var budget = Budget.shared
    @State private var archive = WalletArchive.shared
    @State private var subcategories = Subcategories.shared
    @State private var categorySymbols = CategorySymbols.shared

    private var library: Library {
        let general = Library.General.resolve(currencies)
        return Library(
            wallets: wallets,
            categories: categories,
            transactions: transactions,
            currencies: currencies,
            icons: icons,
            rates: rates.rates(base: general.code),
            archived: archive.ids,
            parents: subcategories.parents,
            symbols: categorySymbols.symbols,
            general: general,
        )
    }

    var body: some View {
        let library = library
        // The tabs are built here and only shown by `AppTabs`, so switching tabs redraws the bar, not every tab
        // and not the library of everything.
        AppTabs(
            barEdge: barEdge,
            overview: OverviewView().besideFloatingTabBar(standing: barEdge != nil),
            transactions: TransactionsView().besideFloatingTabBar(standing: barEdge != nil),
            analytics: AnalyticsView().besideFloatingTabBar(standing: barEdge != nil),
            settings: SettingsView().besideFloatingTabBar(standing: barEdge != nil),
        )
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .background(VerticalBarEdgeReader { barEdge = $0 })
        .onGeometryChange(for: CGFloat?.self) { proxy in
            // Keep a margin around the sheet. An oversized proposal makes iPadOS switch to full screen.
            proxy.size.width >= 800 && proxy.size.height >= 640 ? min(proxy.size.width - 80, 930) : nil
        } action: { editorWidth = $0 }
        .sheet(item: $router.editor) { request in
            TransactionEditor(request: request)
                .presentationSizing(EditorSizing(width: editorWidth))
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
        .onChange(of: fingerprint(library)) { AppSync.refresh() }
        .onChange(of: [wallets.count, transactions.count]) {
            if !Persistence.isDemo { ExampleData.cleanUpAfterSync(context: Persistence.context) }
        }
        .onChange(of: transactions.count) {
            // Asks for a rating after the 5th, 25th and 100th real transaction, never on first launch. Counted here
            // and not in the body, which runs far more often than the count changes.
            guard !Persistence.isDemo, reviewAskedAt < 100 else { return }
            let count = transactions.count(where: { !$0.example })
            guard let milestone = [5, 25, 100].last(where: { count >= $0 }), milestone > reviewAskedAt else { return }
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

    /// Changes whenever something the widgets show changes, such as a change synced from another device. Every
    /// amount a transaction adds, edits or removes moves a wallet's balance, so the balances stand in for a pass over
    /// all transactions, which this body can't afford.
    private func fingerprint(_ library: Library) -> [Double] {
        [
            Double(transactions.count),
            wallets.reduce(0) { $0 + $1.balance },
            transactions.first?.timestamp.timeIntervalSince1970 ?? 0,
            Double(library.rates.count),
            budget.monthly ?? 0,
            Double(library.parents.count),
        ]
    }
}

// MARK: - EditorSizing

/// A regular window has room for the same side-by-side keypad and form as the unfolded Duo.
/// The system constrains the proposal to the space available in the current window.
private struct EditorSizing: PresentationSizing {
    let width: CGFloat?

    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        if let width {
            ProposedViewSize(width: width, height: min(width * 0.82, 690))
        } else {
            AutomaticPresentationSizing.automatic.proposedSize(for: root, context: context)
        }
    }
}

// MARK: - AppTabs

/// The four tabs and the tab bar. It alone reads the selected tab, so a switch redraws only this view.
private struct AppTabs<Overview: View, Transactions: View, Analytics: View, Settings: View>: View {
    @State private var router = Router.shared

    let barEdge: HorizontalEdge?
    let overview: Overview
    let transactions: Transactions
    let analytics: Analytics
    let settings: Settings

    var body: some View {
        TabView(selection: $router.tab) {
            Tab(value: AppTab.overview) { overview }
            Tab(value: AppTab.transactions) { transactions }
            Tab(value: AppTab.analytics) { analytics }
            Tab(value: AppTab.settings) { settings }
        }
        .overlay(alignment: .bottom) {
            if barEdge == nil {
                FloatingTabBar(selection: $router.tab) { router.add() }
                    .ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .overlay {
            if let barEdge { sideTabBar(on: barEdge) }
        }
    }

    /// The column stands on the line of the system's toolbar buttons at the top of the strip the system keeps for
    /// its bar: the middle of the strip without the system's margin at the screen edge. The + button at its foot
    /// keeps as far from the bottom of the screen as from its side. The safe area already keeps the tabs' content
    /// out of that strip.
    func sideTabBar(on edge: HorizontalEdge) -> some View {
        GeometryReader { proxy in
            let strip = edge == .leading ? proxy.safeAreaInsets.leading : proxy.safeAreaInsets.trailing
            // Measured on the iPhone Duo (iOS 27.2), folded and unfolded: the toolbar buttons center 6 pt inward of
            // the strip's middle.
            let lane = max(strip - 12, SideTabBar.width)
            let margin = max(0, strip - (lane + SideTabBar.width) / 2)
            SideTabBar(selection: $router.tab) { router.add() }
                .frame(width: lane)
                // Into the bottom safe area, which on the Duo keeps the + higher above the bottom than from the side.
                .offset(y: proxy.safeAreaInsets.bottom - margin)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: edge == .leading ? .bottomLeading : .bottomTrailing,
                )
                // Out of the safe area into the strip: a reader that ignores the safe area reports no insets.
                .offset(x: edge == .leading ? -lane : lane)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

private extension View {
    /// Hides the system tab bar and lets lists scroll their last rows above the floating one, which a standing bar
    /// does not cover.
    func besideFloatingTabBar(standing: Bool) -> some View {
        modifier(FloatingTabBarSpace(standing: standing))
    }
}

// MARK: - FloatingTabBarSpace

/// The tab bar floats over the tabs. Safe area does not reach the scroll views inside a tab's `NavigationStack`,
/// but content margins do, so the last rows scroll up above the bar.
private struct FloatingTabBarSpace: ViewModifier {
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    let standing: Bool

    func body(content: Content) -> some View {
        content
            .toolbarVisibility(.hidden, for: .tabBar)
            .contentMargins(
                .bottom,
                standing ? 0 : FloatingTabBar.height(compact: verticalSizeClass == .compact) + 12,
                for: .scrollContent,
            )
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
        // `-importCSV zen.csv [-importReplace | -importUpdateOnly]`: imports a file from the app's Documents once, then
        // deletes it. `-importUpdateOnly` only moves transactions already here into the file's subcategories.
        if let name = info.argumentValue("-importCSV"),
           let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        {
            let url = documents.appending(path: name)
            if let text = try? String(contentsOf: url, encoding: .utf8), let file = try? CSVImport.parse(text) {
                let summary = file.apply(
                    replace: info.arguments.contains("-importReplace"),
                    updateOnly: info.arguments.contains("-importUpdateOnly"),
                    context: Persistence.context,
                )
                print("importCSV: \(summary)")
                try? FileManager.default.removeItem(at: url)
            }
        }
        // `-walletSetup wallets.json` with {"balances": {"name": 12.5}, "archived": ["name"], "icons": {"name": "bog"},
        // "deleteIcons": ["uploaded icon id"]}: sets balances, archived wallets (all of them, when the key is there)
        // and icons by wallet name once, deletes uploaded icons, then deletes the file. For moving a real setup over.
        if let name = info.argumentValue("-walletSetup"),
           let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        {
            let url = documents.appending(path: name)
            if let data = try? Data(contentsOf: url),
               let setup = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            {
                let balances = setup["balances"] as? [String: Double] ?? [:]
                let archived = setup["archived"].map { Set(($0 as? [String] ?? []).map { $0.lowercased() }) }
                let icons = setup["icons"] as? [String: String] ?? [:]
                for wallet in Library.fetch().wallets {
                    let key = wallet.name.localized
                    if let balance = balances[key] { wallet.balance = balance }
                    if let icon = icons[key] { wallet.iconID = icon }
                    if let archived {
                        WalletArchive.shared.set(wallet.id, archived: archived.contains(key.lowercased()))
                    }
                }
                let deleted = Set(setup["deleteIcons"] as? [String] ?? [])
                let stored = (try? Persistence.context.fetch(FetchDescriptor<DynamicWalletIcon>())) ?? []
                for icon in stored where icon.imageName == nil && deleted.contains(icon.id) {
                    Persistence.context.delete(icon)
                }
                Ledger.commit()
                try? FileManager.default.removeItem(at: url)
                print("walletSetup: done")
            }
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
