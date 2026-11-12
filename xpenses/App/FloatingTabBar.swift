// FloatingTabBar.swift

import SwiftUI

// MARK: - AddButtonPlacement

/// Where the + button stands. Long-press it and drag to move it.
enum AddButtonPlacement: String, CaseIterable {
    case leading, center, trailing
}

// MARK: - FloatingTabBar

/// Liquid Glass tab bar with a separate + button the user can move to either side of the bar or
/// into its middle. The system bar can only put such a button on the trailing side.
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

    @Namespace private var glass
    @State private var dragging = false
    @State private var dragOffset: CGFloat = 0
    @State private var target: AddButtonPlacement?
    @State private var moved = 0

    let onAdd: () -> Void

    private var height: CGFloat { Self.height(compact: verticalSizeClass == .compact) }

    /// The + button's side when it stands over the middle of the bar, and the room the tabs leave it.
    private var inlineSize: CGFloat { height - 8 }
    private var inlineGap: CGFloat { inlineSize + 16 }

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 620)
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    if placement == .leading { addButton(width: width) }
                    bar(width: placement == .center ? width : width - height - 12)
                    if placement == .trailing { addButton(width: width) }
                }
                .overlay {
                    // Over the bar, not in its glass, so that the pressed button swells past the bar.
                    if placement == .center { addButton(width: width, inline: true) }
                }
                .frame(maxWidth: .infinity)
            }
            .overlay(alignment: .bottom) {
                if dragging { dropZones(width: proxy.size.width) }
            }
        }
        .frame(height: height)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
        .animation(.spring(response: 0.38, dampingFraction: 0.8), value: placement)
        .sensoryFeedback(.impact(weight: .medium), trigger: moved)
        .sensoryFeedback(.selection, trigger: target)
    }

    // MARK: Bar

    private func bar(width: CGFloat) -> some View {
        LensTabStrip(
            items: Self.tabs.map { LensTabStrip.Item(title: String(localized: $0.1), symbol: $0.2) },
            selectedIndex: Self.tabs.firstIndex { $0.0 == selection },
            width: width,
            height: height,
            gap: placement == .center ? LensTabStrip.Gap(index: Self.tabs.count / 2, length: inlineGap) : nil,
        ) { index in
            selection = Self.tabs[index].0
        }
        .frame(width: width, height: height)
    }

    // MARK: + button

    private func addButton(width: CGFloat, inline: Bool = false) -> some View {
        let size: CGFloat = inline ? inlineSize : height
        return Image(systemName: "plus")
            .font(.system(size: inline ? 22 : 24, weight: .bold))
            .foregroundStyle(Color.ink)
            .frame(width: size, height: size)
            .contentShape(.circle)
            .glassEffect(.regular.tint(.highlight).interactive(), in: .circle)
            .glassEffectID("add", in: glass)
            .scaleEffect(dragging ? 1.12 : 1)
            .offset(x: dragging ? dragOffset : 0)
            .zIndex(1)
            .onTapGesture { if !dragging { onAdd() } }
            .gesture(moveGesture(width: width))
            .accessibilityLabel(Text("Add transaction"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: Text("Move to the left")) { placement = .leading }
            .accessibilityAction(named: Text("Move to the middle")) { placement = .center }
            .accessibilityAction(named: Text("Move to the right")) { placement = .trailing }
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

    private func moveGesture(width: CGFloat) -> some Gesture {
        LongPressGesture(minimumDuration: 0.35)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .onChanged { value in
                switch value {
                case .second(true, let drag):
                    if !dragging {
                        withAnimation(.snappy) { dragging = true }
                        moved += 1
                    }
                    dragOffset = drag?.translation.width ?? 0
                    target = nearest(for: dragOffset, width: max(width, 300))
                default:
                    break
                }
            }
            .onEnded { _ in
                let new = target ?? placement
                withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                    dragging = false
                    dragOffset = 0
                    placement = new
                }
                target = nil
                moved += 1
            }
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

/// The tabs standing in the strip the system keeps for its tab bar on the unfolded iPhone Duo, as ArtWorkout's
/// and the system's bars stand there, with the + button under them. The column keeps to the bottom of the strip,
/// under the thumb; the system puts the toolbar's buttons at its top.
struct SideTabBar: View {
    static let width = LensTabStrip.standingWidth

    private static let spacing: CGFloat = 12

    @Binding var selection: AppTab

    let onAdd: () -> Void

    var body: some View {
        GlassEffectContainer(spacing: Self.spacing) {
            VStack(spacing: Self.spacing) {
                LensTabStrip(
                    items: FloatingTabBar.tabs.map { LensTabStrip.Item(title: String(localized: $0.1), symbol: $0.2) },
                    selectedIndex: FloatingTabBar.tabs.firstIndex { $0.0 == selection },
                    width: Self.width,
                    height: LensTabStrip.standingHeight(forItems: FloatingTabBar.tabs.count),
                    axis: .vertical,
                ) { index in
                    selection = FloatingTabBar.tabs[index].0
                }
                .frame(width: Self.width, height: LensTabStrip.standingHeight(forItems: FloatingTabBar.tabs.count))

                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .frame(width: Self.width, height: Self.width)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(.highlight).interactive(), in: .circle)
                .accessibilityLabel(Text("Add transaction"))
            }
        }
    }
}
