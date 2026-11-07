// OnboardingView.swift

import CloudKit
import SwiftData
import SwiftUI

struct OnboardingView: View {
    private struct Page {
        let symbol: String
        let title: LocalizedStringResource
        let text: LocalizedStringResource
    }

    @AppStorage("firstLaunchViewShown", store: .shared) private var onboarded = false
    @Environment(\.modelContext) private var context
    @State private var page = 0
    @State private var checkingCloud = false

    /// One feature per page. Every claim here is something the app does today.
    private let pages: [Page] = [
        Page(
            symbol: "chart.pie.fill",
            title: "See where your money goes",
            text: "Spending by category, day and month in one chart.",
        ),
        Page(
            symbol: "text.cursor",
            title: "Type it like a note",
            text: "Write “coffee 4.5” and xpenses fills in the amount and the category.",
        ),
        Page(
            symbol: "mic.fill",
            title: "Or just say it",
            text: "Say “Add expense by voice in xpenses” to Siri, or put it on the Action Button.",
        ),
        Page(
            symbol: "square.grid.2x2.fill",
            title: "Widgets with buttons",
            text: "Add an expense or income from the Home Screen, Lock Screen and Control Center.",
        ),
        Page(
            symbol: "platter.filled.top.iphone",
            title: "Today on the Lock Screen",
            text: "A Live Activity keeps today's spending in sight.",
        ),
        Page(
            symbol: "globe",
            title: "Any currency",
            text: "Cards, cash and crypto in 300+ currencies with live exchange rates.",
        ),
        Page(
            symbol: "gauge.with.dots.needle.33percent",
            title: "Monthly budget",
            text: "Set a limit and see how much is left this month.",
        ),
        Page(
            symbol: "icloud.fill",
            title: "Synced with iCloud",
            text: "Your data stays in your iCloud on all your devices. No accounts, no ads.",
        ),
    ]

    /// The main currency comes from the region; Settings changes it.
    private var general: String {
        let code = Locale.current.currency?.identifier.lowercased() ?? "usd"
        return [DynamicCurrency].default.contains { $0.id == code } ? code : "usd"
    }

    var body: some View {
        ZStack {
            Color.brandFill.ignoresSafeArea()
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        pageView(pages[index]).tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { index in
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
                            Text(page == pages.count - 1 ? "Start" : "Continue")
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
    }

    private func pageView(_ page: Page) -> some View {
        VStack(spacing: 36) {
            Spacer()
            ZStack {
                Circle()
                    .fill(.white.opacity(0.14))
                    .frame(width: 230, height: 230)
                Circle()
                    .fill(.white.opacity(0.18))
                    .frame(width: 164, height: 164)
                Image(systemName: page.symbol)
                    .font(.system(size: 72, weight: .bold))
                    .foregroundStyle(.white)
            }
            VStack(spacing: 12) {
                Text(page.title)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                Text(page.text)
                    .font(.title3.weight(.medium))
                    .opacity(0.85)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private func next() {
        if page < pages.count - 1 {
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
        let existingWallets = (try? context.fetchCount(FetchDescriptor<Wallet>())) ?? 0
        // A second device gets the data from iCloud; adding defaults there would duplicate it.
        if existingWallets == 0, !foundCloudData {
            for item in [DynamicCurrency].default {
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
