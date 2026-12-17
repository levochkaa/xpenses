// LedgerColumns.swift

import SwiftUI

/// Keep one set of views while a window resizes, including the quick entry field and its focus.
/// Read down the first column, then the second, in the user's chosen section order.
struct LedgerColumns: Layout {
    let spacing: CGFloat

    /// Pick the break nearest half the total height without reordering sections.
    static func split(_ heights: [CGFloat], spacing: CGFloat) -> Int {
        let half = heights.reduce(0) { $0 + $1 + spacing } / 2
        var offset: CGFloat = 0
        for (index, height) in heights.enumerated() {
            let next = offset + height + spacing
            if next >= half { return half - offset < next - half ? index : index + 1 }
            offset = next
        }
        return heights.count
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.width ?? 380
        return CGSize(width: width, height: positions(width: width, subviews: subviews).map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        for (view, rect) in zip(subviews, positions(width: bounds.width, subviews: subviews)) {
            view.place(
                at: CGPoint(x: bounds.minX + rect.midX, y: bounds.minY + rect.minY),
                anchor: .top,
                proposal: ProposedViewSize(width: rect.width, height: nil),
            )
        }
    }

    private func positions(width: CGFloat, subviews: Subviews) -> [CGRect] {
        let double = width >= 2 * 370 + spacing && subviews.count > 1
        let column = double ? (width - spacing) / 2 : width
        let proposal = ProposedViewSize(width: column, height: nil)
        let heights = subviews.map { $0.sizeThatFits(proposal).height }
        let split = double ? Self.split(heights, spacing: spacing) : heights.count
        var y: CGFloat = 0
        return heights.enumerated().map { index, height in
            if index == split { y = 0 }
            defer { y += height + spacing }
            return CGRect(x: index < split ? 0 : column + spacing, y: y, width: column, height: height)
        }
    }
}
