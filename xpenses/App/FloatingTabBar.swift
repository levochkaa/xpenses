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
    @Namespace private var pill
    @State private var dragging = false
    @State private var dragOffset: CGFloat = 0
    @State private var target: AddButtonPlacement?
    @State private var moved = 0

    let onAdd: () -> Void

    private var height: CGFloat { verticalSizeClass == .compact ? 50 : 62 }

    var body: some View {
        GeometryReader { proxy in
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    if placement == .leading { addButton(width: min(proxy.size.width, 620)) }
                    bar
                    if placement == .trailing { addButton(width: min(proxy.size.width, 620)) }
                }
                .frame(maxWidth: 620)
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

    private var bar: some View {
        HStack(spacing: 0) {
            ForEach(Array(Self.tabs.enumerated()), id: \.offset) { index, tab in
                if placement == .center, index == Self.tabs.count / 2 {
                    addButton(width: 0, inline: true)
                }
                tabButton(tab.0, title: tab.1, symbol: tab.2)
            }
        }
        .padding(4)
        .frame(height: height)
        .glassEffect(.regular.interactive(), in: .capsule)
        .glassEffectID("bar", in: glass)
    }

    private func tabButton(_ tab: AppTab, title: LocalizedStringResource, symbol: String) -> some View {
        let selected = selection == tab
        return Button {
            withAnimation(.snappy(duration: 0.28)) { selection = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .semibold))
                    .frame(height: 22)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(selected ? Color.brand : .primary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if selected {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                        .matchedGeometryEffect(id: "pill", in: pill)
                }
            }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: + button

    private func addButton(width: CGFloat, inline: Bool = false) -> some View {
        let size: CGFloat = inline ? 54 : height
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
