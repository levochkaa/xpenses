// SettingsView.swift

import AppIntents
import Speech
import StoreKit
import SwiftData
import SwiftUI

// MARK: - SettingsView

struct SettingsView: View {
    @AppStorage("colorScheme", store: .shared) private var scheme = AppColorScheme.automatic
    @AppStorage("example", store: .shared) private var hasExamples = false
    @AppStorage("voice.locale", store: .shared) private var voiceLocale = ""
    @AppStorage("keypadLayout", store: .shared) private var keypadLayout = KeypadLayout.phone
    @Environment(\.library) private var library
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    @FocusState private var budgetFocused
    @State private var store = Store.shared
    @State private var budget = Budget.shared
    @State private var router = Router.shared
    @State private var lock = AppLock.shared
    @State private var settingPasscode = false
    @State private var liveActivity = AppSync.liveActivityEnabled
    @State private var voiceAllowed = VoiceEntryController.hasPermissions
    @State private var voiceLanguages = VoiceLanguages.recognizer
    @State private var showPolicy: URL?
    @State private var redeem = false
    @State private var importing = false
    @State private var pendingImport: CSVImport?
    @State private var importResult: ImportResult?
    @State private var budgetText = ""
    @State private var selectGeneral = false

    private var generalBinding: Binding<DynamicCurrency?> {
        Binding(
            get: { library.currencies.first(where: \.isGeneral) },
            set: { currency in
                guard let currency else { return }
                for item in library.currencies {
                    item.isGeneral = item.id == currency.id
                }
                Persistence.save()
                Task { await Rates.shared.refresh(base: currency.currencyCode) }
            },
        )
    }

    private var importTitle: String {
        guard let summary = pendingImport?.summary else { return "" }
        return String(
            localized: "Import \(summary.transactions) transactions, \(summary.wallets) wallets and \(summary.categories) categories?",
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                if !store.isSubscribed {
                    Section {
                        Button { router.paywall = .wallets } label: { PlusBanner() }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }

                Section("Money") {
                    Button { selectGeneral = true } label: {
                        row("Main currency", symbol: "dollarsign", color: .income) {
                            Text("\(library.general.code)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    row("Monthly budget", symbol: "target", color: .brandPink) {
                        TextField("No limit", text: $budgetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .focused($budgetFocused)
                            .frame(maxWidth: 140)
                    }
                    NavigationLink { WalletsView() } label: {
                        row("Wallets", symbol: "wallet.bifold.fill", color: .brand) {
                            Text("\(library.wallets.count)").foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink { CategoriesView() } label: {
                        row("Categories", symbol: "square.grid.2x2.fill", color: .brandOrange) {
                            Text("\(library.topCategories.count)").foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    Button {
                        Task {
                            // Allow only asks for access; listening starts from Try it.
                            guard voiceAllowed else {
                                voiceAllowed = await VoiceEntryController.requestPermissions()
                                return
                            }
                            try? await VoiceEntryController.shared.toggle()
                        }
                    } label: {
                        row("Expense by voice", symbol: "mic.fill", color: .expense) {
                            Text(voiceAllowed ? "Try it" : "Allow")
                                .foregroundStyle(Color.brand)
                        }
                    }
                    Picker(selection: $voiceLocale) {
                        Text("Automatic").tag("")
                        ForEach(voiceLanguages, id: \.self) { identifier in
                            Text(VoiceLanguages.name(identifier)).tag(identifier)
                        }
                    } label: {
                        row("Voice language", symbol: "character.bubble.fill", color: .brandPurple) { EmptyView() }
                    }
                    .pickerStyle(.navigationLink)
                    .task { voiceLanguages = await VoiceLanguages.all() }
                    Toggle(isOn: $liveActivity) {
                        row("Today on Lock Screen", symbol: "platter.filled.top.iphone", color: .brandPink) {
                            EmptyView()
                        }
                    }
                    .onChange(of: liveActivity) { _, enabled in
                        AppSync.liveActivityEnabled = enabled
                    }
                } header: {
                    Text("Quick add")
                } footer: {
                    // In the footer, not as a clear last row: that row took the section's rounded bottom corners
                    // and left the toggle above it square.
                    VStack(spacing: 16) {
                        ShortcutsLink()
                            .shortcutsLinkStyle(.automaticOutline)
                            .frame(maxWidth: .infinity)
                        Text(
                            "Put “Expense by Voice” on the Action Button (Settings → Action Button → Shortcut → xpenses), press it and say “coffee 4.50”. Siri also knows “Log spending in xpenses”.",
                        )
                    }
                    .padding(.top, 8)
                }

                Section("App") {
                    Picker(selection: $scheme) {
                        ForEach(AppColorScheme.allCases) { Text($0.title).tag($0) }
                    } label: {
                        row("Theme", symbol: "circle.lefthalf.filled", color: .brandPurple) { EmptyView() }
                    }
                    Picker(selection: $keypadLayout) {
                        ForEach(KeypadLayout.allCases) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        row("Keypad", symbol: "circle.grid.3x3.fill", color: .brandOrange) { EmptyView() }
                    }
                    Button { openURL(URL(string: UIApplication.openSettingsURLString)!) } label: {
                        row("Language", symbol: "globe", color: Color(hex: 0x3B82F6)) { EmptyView() }
                    }
                    if store.isSubscribed || library.transactions.isEmpty {
                        ShareLink(item: CSVExport(library: library), preview: SharePreview("xpenses.csv")) {
                            row("Export to CSV", symbol: "square.and.arrow.up.fill", color: .income) { EmptyView() }
                        }
                    } else {
                        Button { router.paywall = .export } label: {
                            row("Export to CSV", symbol: "square.and.arrow.up.fill", color: .income) {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            }
                        }
                    }
                    Button { importing = true } label: {
                        row("Import from CSV", symbol: "square.and.arrow.down.fill", color: Color(hex: 0x3B82F6)) {
                            EmptyView()
                        }
                    }
                    if hasExamples {
                        Button(role: .destructive) { Ledger.removeExamples() } label: {
                            row("Remove example transactions", symbol: "wand.and.stars", color: .expense) { EmptyView()
                            }
                        }
                    }
                }

                Section {
                    Toggle(isOn: .init(
                        get: { lock.isEnabled },
                        set: { on in if on { settingPasscode = true } else { lock.disable() } },
                    )) {
                        row("Passcode lock", symbol: "lock.fill", color: .income) { EmptyView() }
                    }
                    if lock.isEnabled {
                        Button { settingPasscode = true } label: {
                            row("Change passcode", symbol: "circle.grid.3x3.fill", color: .gray) { EmptyView() }
                        }
                        if let biometry = lock.biometry {
                            Toggle(isOn: .init(
                                get: { lock.usesBiometrics },
                                set: { on in Task { await lock.setUsesBiometrics(on) } },
                            )) {
                                row("Unlock with \(biometry.name)", symbol: biometry.symbol, color: .income) {
                                    EmptyView()
                                }
                            }
                        }
                    }
                } footer: {
                    Text("xpenses asks for the passcode when it opens and stays unlocked until you close it.")
                }

                Section {
                    Button { mail() } label: {
                        row("Write to the developer", symbol: "envelope.fill", color: .brand) { EmptyView() }
                    }
                } footer: {
                    Text(
                        "I build xpenses on my own. If you have xpenses+ or are thinking about it and a feature is missing, write to me and I'll build it for you.",
                    )
                }

                Section("Support") {
                    Button { requestReview() } label: {
                        row("Rate xpenses", symbol: "star.fill", color: .yellow) { EmptyView() }
                    }
                    Button { showPolicy = .terms } label: {
                        row("Terms of Service", symbol: "doc.text.fill", color: .gray) { EmptyView() }
                    }
                    Button { showPolicy = .privacy } label: {
                        row("Privacy Policy", symbol: "hand.raised.fill", color: .gray) { EmptyView() }
                    }
                    Button { redeem = true } label: {
                        row("Redeem code", symbol: "giftcard.fill", color: .brandOrange) { EmptyView() }
                    }
                    Button { Task { await store.restore() } } label: {
                        row("Restore purchases", symbol: "arrow.clockwise", color: .gray) { EmptyView() }
                    }
                }

                Section {
                    Text("xpenses \(Bundle.appVersion) (\(Bundle.buildVersion))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            }
            .foregroundStyle(.primary)
            .navigationTitle("Settings")
            .sheet(item: $showPolicy) { Safari(url: $0).ignoresSafeArea() }
            .sheet(isPresented: $settingPasscode) {
                PasscodeSetup { lock.setPasscode($0) }
            }
            .sheet(isPresented: $selectGeneral) {
                SelectCurrencyView(selection: generalBinding)
            }
            .offerCodeRedemption(isPresented: $redeem)
            .fileImporter(isPresented: $importing, allowedContentTypes: [.commaSeparatedText, .plainText, .text]) {
                result in
                guard let url = try? result.get() else { return }
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                if let text = try? String(contentsOf: url, encoding: .utf8), let file = try? CSVImport.parse(text) {
                    pendingImport = file
                } else {
                    importResult = .failed
                }
            }
            .confirmationDialog(
                importTitle,
                isPresented: .init(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }),
                titleVisibility: .visible,
            ) {
                Button("Add to my data") { runImport(replace: false) }
                Button("Replace all data", role: .destructive) { runImport(replace: true) }
                Button("Cancel", role: .cancel) { pendingImport = nil }
            } message: {
                Text("Replace deletes every transaction, wallet and category first.")
            }
            .alert(item: $importResult) { result in
                switch result {
                case .failed:
                    Alert(
                        title: Text("Couldn't read this file"),
                        message: Text("Use a CSV exported from xpenses or ZenMoney."),
                    )
                case .imported(let count, let updated):
                    Alert(
                        title: Text("Imported transactions: \(count)"),
                        message: updated > 0 ? Text("Moved into subcategories: \(updated)") : nil,
                    )
                }
            }
            .onAppear { budgetText = budget.monthly.map { TransactionEditor.plain($0) } ?? "" }
            .onChange(of: budgetFocused) { _, focused in
                guard !focused else { return }
                let value = Double(budgetText.replacing(",", with: "."))
                budget.monthly = (value ?? 0) > 0 ? value : nil
                budgetText = budget.monthly.map { TransactionEditor.plain($0) } ?? ""
                AppSync.refresh()
            }
            .toolbar {
                if budgetFocused {
                    ToolbarItem(placement: .keyboard) {
                        Button("Done") { budgetFocused = false }
                    }
                }
            }
        }
    }

    private func row(
        _ title: LocalizedStringResource,
        symbol: String,
        color: Color,
        @ViewBuilder trailing: () -> some View,
    ) -> some View {
        HStack(spacing: 12) {
            SymbolTile(symbol: symbol, color: color, size: 30)
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            trailing()
        }
    }

    private func runImport(replace: Bool) {
        guard let file = pendingImport else { return }
        pendingImport = nil
        let summary = file.apply(replace: replace, context: Persistence.context)
        importResult = .imported(summary.transactions, updated: summary.updated)
    }

    private func mail() {
        let subject = "xpenses \(Bundle.appVersion)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "xpenses"
        if let url = URL(string: "mailto:levochkaaa@icloud.com?subject=\(subject)") { openURL(url) }
    }
}

// MARK: - PlusBanner

private struct PlusBanner: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "plus")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.2), in: .rect(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("xpenses+")
                    .font(.headline)
                Text("Unlimited wallets, Live Activity, export and more")
                    .font(.subheadline)
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(16)
        .background(Color.brandFill, in: .rect(cornerRadius: 26, style: .continuous))
    }
}

// MARK: - CSVExport

/// All transactions as CSV for the share sheet.
struct CSVExport: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { export in
            Data(export.csv.utf8)
        }
        .suggestedFileName("xpenses.csv")
    }

    let library: Library

    var csv: String {
        func escape(_ value: String) -> String {
            if value.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) {
                "\"\(value.replacing("\"", with: "\"\""))\""
            } else {
                value
            }
        }
        let formatter = ISO8601DateFormatter()
        var lines = ["Date,Type,Amount,Currency,Category,Wallet,To wallet,To amount,Note"]
        for transaction in library.transactions.reversed() {
            let wallet = library.wallet(transaction.walletID)
            let to = library.wallet(transaction.transferWalletID)
            lines.append([
                formatter.string(from: transaction.timestamp),
                transaction.type.rawValue,
                TransactionEditor.plain(transaction.amount),
                library.code(of: wallet),
                transaction.type == .transfer ? "" : library.categoryPath(transaction.categoryID),
                wallet?.name.localized ?? "",
                to?.name.localized ?? "",
                transaction.type == .transfer ? TransactionEditor.plain(transaction.transferAmount ?? 0) : "",
                transaction.comment,
            ]
                .map(escape)
                .joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }
}

// MARK: - ImportResult

private enum ImportResult: Identifiable {
    case imported(Int, updated: Int)
    case failed

    var id: String {
        switch self {
        case .imported(let count, let updated): "imported\(count)-\(updated)"
        case .failed: "failed"
        }
    }
}

// MARK: - VoiceLanguages

/// Languages offered for voice entry: every one the on-device dictation or the speech recognizer knows, the
/// user's own languages first and the rest by name.
enum VoiceLanguages {
    /// What `SFSpeechRecognizer` knows, available at once.
    static let recognizer = sorted(SFSpeechRecognizer.supportedLocales().map { $0.identifier(.bcp47) })

    /// Adds the languages on-device dictation knows.
    static func all() async -> [String] {
        let dictation = await DictationTranscriber.supportedLocales.map { $0.identifier(.bcp47) }
        return sorted(recognizer + dictation)
    }

    static func name(_ identifier: String) -> String {
        Locale.current.localizedString(forIdentifier: identifier) ?? identifier
    }

    private static func sorted(_ identifiers: [String]) -> [String] {
        let unique = Array(Set(identifiers.map { $0.replacing("_", with: "-") }))
        let preferred = Locale.preferredLanguages.map { $0.replacing("_", with: "-") }
        func rank(_ identifier: String) -> Int {
            if let index = preferred.firstIndex(of: identifier) { return index }
            let code = Locale(identifier: identifier).language.languageCode
            if let index = preferred.firstIndex(where: { Locale(identifier: $0).language.languageCode == code }) {
                return preferred.count + index
            }
            return Int.max
        }
        return unique.sorted { lhs, rhs in
            let left = rank(lhs)
            let right = rank(rhs)
            if left != right { return left < right }
            return name(lhs).localizedStandardCompare(name(rhs)) == .orderedAscending
        }
    }
}
