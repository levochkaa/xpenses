// OnboardingView.swift

import CloudKit
import SwiftData
import SwiftUI

struct OnboardingView: View {
    private struct Page {
        let symbol: String
        let title: LocalizedStringResource
        let text: LocalizedStringResource
        let chips: [(String, LocalizedStringResource)]
    }

    @AppStorage("firstLaunchViewShown", store: .shared) private var onboarded = false
    @Environment(\.modelContext) private var context
    @State private var page = 0
    @State private var currency: DynamicCurrency?
    @State private var choosing = false
    @State private var checkingCloud = false
    @State private var currencies = [DynamicCurrency].default

    private let pages: [Page] = [
        Page(
            symbol: "chart.pie.fill",
            title: "See where your money goes",
            text: "Expenses, income and transfers in one clear picture, by day, month and category.",
            chips: [("basket.fill", "Groceries"), ("fork.knife", "Eating out"), ("car.side.fill", "Transport")],
        ),
        Page(
            symbol: "mic.fill",
            title: "Add in a second",
            text: "Type “coffee 4.5”, tap + or ask Siri. Widgets, Control Center and the Action Button work too.",
            chips: [
                ("mic.fill", "Siri"),
                ("square.grid.2x2.fill", "Widgets"),
                ("platter.filled.top.iphone", "Live Activity"),
            ],
        ),
        Page(
            symbol: "globe",
            title: "Every wallet, every currency",
            text: "Cards, cash and crypto with live rates for 300+ currencies. Synced with iCloud. No accounts, no ads.",
            chips: [("creditcard.fill", "Cards"), ("bitcoinsign", "Crypto"), ("icloud.fill", "iCloud")],
        ),
    ]

    var body: some View {
        ZStack {
            Color.brandFill.ignoresSafeArea()
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        pageView(pages[index]).tag(index)
                    }
                    currencyPage.tag(pages.count)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 8) {
                    ForEach(0...pages.count, id: \.self) { index in
                        Capsule()
                            .fill(.white.opacity(index == page ? 1 : 0.35))
                            .frame(width: index == page ? 22 : 8, height: 8)
                    }
                }
                .animation(.snappy, value: page)
                .padding(.bottom, 20)

                Button(action: next) {
                    Group {
                        if checkingCloud {
                            Label("Looking for your data in iCloud…", systemImage: "icloud")
                        } else {
                            Text(page == pages.count ? "Start" : "Continue")
                        }
                    }
                    .font(.title2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .foregroundStyle(Color.brandFill)
                }
                .buttonStyle(.glassProminent)
                .tint(.white)
                .disabled(checkingCloud)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $choosing) {
            SelectCurrencyView(selection: $currency)
                .environment(
                    \.library,
                    Library(
                        wallets: [],
                        categories: [],
                        transactions: [],
                        currencies: currencies,
                        icons: [],
                        rates: [:],
                    ),
                )
        }
        .onAppear {
            let code = Locale.current.currency?.identifier.lowercased() ?? "usd"
            currency = currencies.first(where: { $0.id == code }) ?? currencies.first(where: { $0.id == "usd" })
        }
    }

    private var currencyPage: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(currency?.symbol ?? currency?.currencyCode ?? "$")
                .font(.system(size: 72, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 170, height: 170)
                .background(.white.opacity(0.16), in: .circle)
                .minimumScaleFactor(0.4)
            VStack(spacing: 12) {
                Text("Your main currency")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                Text("Totals and charts use it. Wallets can still be in any currency.")
                    .font(.body.weight(.medium))
                    .opacity(0.85)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
            Button { choosing = true } label: {
                HStack {
                    Text(currency?.name.localized ?? "")
                    Text(currency?.currencyCode ?? "").opacity(0.7)
                    Image(systemName: "chevron.down").font(.caption.weight(.bold))
                }
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.white.opacity(0.16), in: .capsule)
            }
            .buttonStyle(.plain)
            Spacer()
        }
    }

    private func pageView(_ page: Page) -> some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                Circle()
                    .fill(.white.opacity(0.14))
                    .frame(width: 210, height: 210)
                Circle()
                    .fill(.white.opacity(0.18))
                    .frame(width: 150, height: 150)
                Image(systemName: page.symbol)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(.white)
            }
            // Long translations drop the last chips instead of wrapping inside a capsule.
            ViewThatFits(in: .horizontal) {
                ForEach((1...page.chips.count).reversed(), id: \.self) { count in
                    chips(Array(page.chips.prefix(count)))
                }
            }
            .padding(.horizontal, 16)
            VStack(spacing: 12) {
                Text(page.title)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                Text(page.text)
                    .font(.body.weight(.medium))
                    .opacity(0.85)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private func chips(_ chips: [(String, LocalizedStringResource)]) -> some View {
        HStack(spacing: 8) {
            ForEach(chips.indices, id: \.self) { index in
                Label {
                    Text(chips[index].1)
                } icon: {
                    Image(systemName: chips[index].0)
                }
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.white.opacity(0.16), in: .capsule)
            }
        }
    }

    private func next() {
        if page < pages.count {
            withAnimation { page += 1 }
            return
        }
        Task { await finish() }
    }

    /// A device that joins an existing iCloud library gets its data from CloudKit some seconds after
    /// launch. When the user's private database already has the SwiftData zone, waits up to 30 seconds
    /// for the import, so the defaults are not added next to the synced data.
    private func waitForCloudData() async -> Bool {
        guard FileManager.default.ubiquityIdentityToken != nil else { return false }
        checkingCloud = true
        defer { checkingCloud = false }
        let hasZone: Bool
        var reachable = true
        do {
            let zones = try await CKContainer(identifier: "iCloud.xpenses").privateCloudDatabase.allRecordZones()
            hasZone = zones.contains { $0.zoneID.zoneName == "com.apple.coredata.cloudkit.zone" }
        } catch {
            hasZone = true // Offline or iCloud busy: wait a little in case data is on its way.
            reachable = false
        }
        guard hasZone else { return false }
        let deadline = Date.now.addingTimeInterval(reachable ? 30 : 4)
        while Date.now < deadline {
            if ((try? context.fetchCount(FetchDescriptor<Wallet>())) ?? 0) > 0 { return true }
            try? await Task.sleep(for: .milliseconds(500))
        }
        return false
    }

    private func finish() async {
        let foundCloudData = await waitForCloudData()
        let general = currency?.id ?? "usd"
        let existingWallets = (try? context.fetchCount(FetchDescriptor<Wallet>())) ?? 0
        // A second device gets the data from iCloud; adding defaults there would duplicate it.
        if existingWallets == 0, !foundCloudData {
            for item in currencies {
                item.isGeneral = item.id == general
                context.insert(item)
            }
            [DynamicWalletIcon].default.forEach(context.insert)
            [Category].default.forEach(context.insert)
            [
                Wallet(
                    id: "00000000-0000-0000-0000-000000000000",
                    name: "Bank account",
                    currencyID: general,
                    balance: 0,
                    isDefault: true,
                    iconID: nil,
                    order: 0,
                ),
                Wallet(
                    id: "00000000-0000-0000-0000-000000000001",
                    name: "Cash",
                    currencyID: general,
                    balance: 0,
                    isDefault: false,
                    iconID: nil,
                    order: 1,
                ),
            ].forEach(context.insert)
            let scale = DemoData.scale[general] ?? 1
            for example in [WalletTransaction].example {
                example.amount = (example.amount * scale * 100).rounded() / 100
                context.insert(example)
            }
            UserDefaults.shared.set(true, forKey: "example")
        }
        try? context.save()
        AppSync.refresh()
        withAnimation { onboarded = true }
    }
}
