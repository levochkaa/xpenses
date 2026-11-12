// VerticalBarEdgeReader.swift

import SwiftUI
import UIKit

// MARK: - VerticalBarEdgeReader

/// Reports the edge where the system stands its tab bar, or `nil` where it lays the bar along the bottom. iOS 27.1
/// names that edge on the unfolded iPhone Duo; SwiftUI has no environment value for it, so a view reads UIKit's trait.
struct VerticalBarEdgeReader: UIViewRepresentable {
    final class ReaderView: UIView {
        var onChange: ((HorizontalEdge?) -> Void)?

        private var reported: HorizontalEdge??

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            if #available(iOS 27.1, *) {
                registerForTraitChanges(UITraitCollection.systemTraitsAffectingVerticalBarEdge) { (view: Self, _) in
                    view.report()
                }
            }
        }

        @available(*, unavailable) required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            report()
        }

        private func report() {
            guard window != nil else { return }
            var edge: HorizontalEdge?
            if #available(iOS 27.1, *) {
                edge =
                    switch traitCollection.verticalBarEdge {
                    case .leading: .leading
                    case .trailing: .trailing
                    default: nil
                    }
            }
            guard reported != .some(edge) else { return }
            reported = .some(edge)
            // The trait changes during a layout pass; SwiftUI state changes after it.
            DispatchQueue.main.async { [onChange] in onChange?(edge) }
        }
    }

    let onChange: (HorizontalEdge?) -> Void

    func makeUIView(context _: Context) -> ReaderView {
        let view = ReaderView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: ReaderView, context _: Context) {
        view.onChange = onChange
    }
}
