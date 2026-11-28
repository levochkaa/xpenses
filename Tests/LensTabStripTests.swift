// LensTabStripTests.swift

import Testing
import UIKit
@testable import xpenses

/// The strip reports a choice one main-queue turn after it, once Core Animation has committed the lens's move. A
/// SwiftUI refresh in between still passes the previous selection.
@MainActor struct LensTabStripTests {
    @MainActor private final class Strip {
        let view = LensTabStripView()
        var reported = [Int]()

        var buttons: [UIButton] { Self.buttons(in: view) }

        var selectedIndex: Int? {
            buttons.firstIndex { $0.accessibilityTraits.contains(.selected) }
        }

        init() {
            view.frame = CGRect(x: 0, y: 0, width: 240, height: 50)
            view.onSelect = { [weak self] in self?.reported.append($0) }
            view.update(segments: LensTabStripTests.segments(3), layout: .init(), selectedIndex: 0)
            view.layoutIfNeeded()
        }

        private static func buttons(in view: UIView) -> [UIButton] {
            view.subviews.flatMap { subview -> [UIButton] in
                if let button = subview as? UIButton { return [button] }
                return buttons(in: subview)
            }
        }

        func tap(_ index: Int) {
            buttons[index].sendActions(for: .touchUpInside)
        }

        /// Lets the report's main-queue turn run.
        func awaitReport() async {
            await withCheckedContinuation { continuation in
                DispatchQueue.main.async { continuation.resume() }
            }
        }
    }

    private static func segments(_ count: Int) -> [LensTabStripView.Segment] {
        (0..<count).map { LensTabStripView.Segment(title: "Tab \($0)", image: nil, selectedImage: nil, length: 80) }
    }

    @Test func aRefreshBeforeTheReportKeepsTheTappedSelection() async {
        let strip = Strip()
        strip.tap(1)
        #expect(strip.selectedIndex == 1)
        #expect(strip.reported.isEmpty)

        strip.view.update(segments: Self.segments(3), layout: .init(), selectedIndex: 0)
        #expect(strip.selectedIndex == 1)

        await strip.awaitReport()
        #expect(strip.reported == [1])
        strip.view.update(segments: Self.segments(3), layout: .init(), selectedIndex: 1)
        #expect(strip.selectedIndex == 1)
        // Once reported, the owner's selection rules again.
        strip.view.update(segments: Self.segments(3), layout: .init(), selectedIndex: 0)
        #expect(strip.selectedIndex == 0)
    }

    @Test func aRefreshThatRemovesTheTappedTabKeepsTheOwnersSelection() {
        let strip = Strip()
        strip.tap(2)
        strip.view.update(segments: Self.segments(2), layout: .init(), selectedIndex: 0)
        #expect(strip.selectedIndex == 0)
    }
}
