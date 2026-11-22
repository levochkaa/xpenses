// OverviewSections.swift

import SwiftUI

// MARK: - OverviewSection

/// A block of the Overview screen the user can hide and move.
enum OverviewSection: String, CaseIterable, Identifiable {
    /// In the default order.
    case balance, quickAdd, recent, wallets, week, categories

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .balance: "Total balance"
        case .quickAdd: "Quick add"
        case .wallets: "Wallets"
        case .week: "Last 7 days"
        case .categories: "Top categories"
        case .recent: "Recent"
        }
    }

    var symbol: String {
        switch self {
        case .balance: "banknote.fill"
        case .quickAdd: "square.and.pencil"
        case .wallets: "wallet.bifold.fill"
        case .week: "chart.bar.fill"
        case .categories: "square.grid.2x2.fill"
        case .recent: "list.bullet"
        }
    }

    var color: Color {
        switch self {
        case .balance: .brand
        case .quickAdd: .brandPurple
        case .wallets: .brand
        case .week: .brandPink
        case .categories: .brandOrange
        case .recent: .income
        }
    }
}

// MARK: - OverviewLayout

/// The order of the Overview's sections and which are hidden, per device in the App Group defaults as
/// comma-separated raw values. Sections a later version adds come in at the end, shown.
enum OverviewLayout {
    static let orderKey = "overview.order"
    static let hiddenKey = "overview.hidden"

    static func order(_ stored: String) -> [OverviewSection] {
        let saved = stored.split(separator: ",").compactMap { OverviewSection(rawValue: String($0)) }
        return saved + OverviewSection.allCases.filter { !saved.contains($0) }
    }

    static func hidden(_ stored: String) -> Set<OverviewSection> {
        Set(stored.split(separator: ",").compactMap { OverviewSection(rawValue: String($0)) })
    }

    static func store(_ sections: some Sequence<OverviewSection>) -> String {
        sections.map(\.rawValue).joined(separator: ",")
    }
}

// MARK: - OverviewEditor

/// Turns the Overview's sections on and off and orders them by drag.
struct OverviewEditor: View {
    @AppStorage(OverviewLayout.orderKey, store: .shared) private var storedOrder = ""
    @AppStorage(OverviewLayout.hiddenKey, store: .shared) private var storedHidden = ""
    @Environment(\.dismiss) private var dismiss

    private var order: [OverviewSection] { OverviewLayout.order(storedOrder) }
    private var hidden: Set<OverviewSection> { OverviewLayout.hidden(storedHidden) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(order) { section in
                        Toggle(isOn: shown(section)) {
                            HStack(spacing: 12) {
                                SymbolTile(symbol: section.symbol, color: section.color, size: 30)
                                Text(section.title)
                            }
                        }
                    }
                    .onMove { source, destination in
                        var sections = order
                        sections.move(fromOffsets: source, toOffset: destination)
                        storedOrder = OverviewLayout.store(sections)
                    }
                } footer: {
                    Text("Turn sections on or off and drag them to change the order.")
                }

                if !storedOrder.isEmpty || !storedHidden.isEmpty {
                    Section {
                        Button("Reset") {
                            storedOrder = ""
                            storedHidden = ""
                        }
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }

    private func shown(_ section: OverviewSection) -> Binding<Bool> {
        Binding(
            get: { !hidden.contains(section) },
            set: { on in
                var hidden = hidden
                if on { hidden.remove(section) } else { hidden.insert(section) }
                // In the screen's order, so the stored value reads the same however it was reached.
                storedHidden = OverviewLayout.store(order.filter(hidden.contains))
            },
        )
    }
}
