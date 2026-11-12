// FloatingTabBar.swift

import SwiftUI

// MARK: - AddButtonPlacement

/// Where the + button stands. Long-press it and drag to move it.
enum AddButtonPlacement: String, CaseIterable {
    case leading, center, trailing
}

// MARK: - FloatingTabBar

/// Liquid Glass tab bar with a separate + button the user can move to either side of the bar or
/// into its middle. The system bar can only put such a button on the trailing side. The capsule and the + share
/// one glass container in `LensTabStrip`; the bar keeps where the + stands and shows where a moving one lands.
struct FloatingTabBar: View {
    static let tabs: [(AppTab, LocalizedStringResource, String)] = [
        (.overview, "Overview", "square.grid.2x2.fill"),
        (.transactions, "Transactions", "list.bullet.rectangle.portrait.fill"),
        (.analytics, "Analytics", "chart.pie.fill"),
        (.settings, "Settings", "gearshape.fill"),
    ]

    @Binding var selection: AppTab

    @AppStorage("addButtonPlacement", store: .shared) private var placement = AddButtonPlacement.trailing
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var dragging = false
    @State private var target: AddButtonPlacement?
    @State private var moved = 0

    let onAdd: () -> Void

    private var height: CGFloat { Self.height(compact: verticalSizeClass == .compact) }

    /// The room the tabs leave the + button over the middle of the bar.
    private var inlineGap: CGFloat { height - 8 + 16 }

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 620)
            LensTabStrip(
                items: Self.tabs.map { LensTabStrip.Item(title: String(localized: $0.1), symbol: $0.2) },
                selectedIndex: Self.tabs.firstIndex { $0.0 == selection },
                width: width,
                height: height,
                gap: placement == .center ? LensTabStrip.Gap(index: Self.tabs.count / 2, length: inlineGap) : nil,
                add: LensTabStrip.AddButton(
                    placement: placement,
                    onTap: onAdd,
                    onMove: { offset in move(offset, width: width) },
                    onPlace: { placement = $0 },
                ),
            ) { index in
                selection = Self.tabs[index].0
            }
            .frame(width: width, height: height)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .bottom) {
                if dragging { dropZones(width: proxy.size.width) }
            }
        }
        .frame(height: height)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
        .sensoryFeedback(.impact(weight: .medium), trigger: moved)
        .sensoryFeedback(.selection, trigger: target)
    }

    private func dropZones(width _: CGFloat) -> some View {
        HStack {
            ForEach(AddButtonPlacement.allCases, id: \.self) { zone in
                Capsule()
                    .fill(Color.brand.opacity(target == zone ? 0.9 : 0.25))
                    .frame(width: 36, height: 5)
                if zone != .trailing { Spacer() }
            }
        }
        .padding(.horizontal, 24)
        .offset(y: 12)
        .transition(.opacity)
        .allowsHitTesting(false)
    }

    static func height(compact: Bool) -> CGFloat { compact ? 50 : 62 }

    // MARK: Moving the +

    /// The finger carrying the + button: shows the slot it would land in, and puts it there on release.
    private func move(_ offset: CGFloat?, width: CGFloat) {
        guard let offset else {
            let new = target ?? placement
            withAnimation(.snappy) { dragging = false }
            placement = new
            target = nil
            moved += 1
            return
        }
        if !dragging {
            withAnimation(.snappy) { dragging = true }
            moved += 1
        }
        target = nearest(for: offset, width: max(width, 300))
    }

    /// Picks the slot closest to where the finger is: thirds of the bar's width.
    private func nearest(for offset: CGFloat, width: CGFloat) -> AddButtonPlacement {
        let start: CGFloat =
            switch placement {
            case .leading: 0
            case .center: width / 2
            case .trailing: width
            }
        let x = start + offset
        if x < width / 3 { return .leading }
        if x > width * 2 / 3 { return .trailing }
        return .center
    }
}

// MARK: - SideTabBar

/// The tabs standing in the strip the system keeps for its tab bar on iPhone Duo, as ArtWorkout's and the system's
/// bars stand there, with the + button under them in the same glass. The column keeps to the bottom of the strip,
/// under the thumb; the system puts the toolbar's buttons at its top.
struct SideTabBar: View {
    static let width = LensTabStrip.standingWidth

    @Binding var selection: AppTab

    let onAdd: () -> Void

    var body: some View {
        let height = LensTabStrip.standingHeight(forItems: FloatingTabBar.tabs.count)
        LensTabStrip(
            items: FloatingTabBar.tabs.map { LensTabStrip.Item(title: String(localized: $0.1), symbol: $0.2) },
            selectedIndex: FloatingTabBar.tabs.firstIndex { $0.0 == selection },
            width: Self.width,
            height: height,
            axis: .vertical,
            add: LensTabStrip.AddButton(onTap: onAdd),
        ) { index in
            selection = FloatingTabBar.tabs[index].0
        }
        .frame(width: Self.width, height: height)
    }
}
