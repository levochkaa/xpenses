// LensTabStrip.swift

import SwiftUI

// MARK: - LensTabStrip

/// The tabs' glass capsule with UIKit's liquid lens over the selected tab, as the system tab bar and
/// Telegram's have: a touch lifts the lens and brings it to the finger, the lens follows the finger, and
/// letting go selects the tab under it. Ported from ArtWorkout's `GlassSegmentedPicker`.
///
/// `gap` leaves room between two tabs for the + button, which is drawn over the capsule, not in it.
///
/// A `.vertical` strip stands as the system's tab bar stands on the unfolded iPhone Duo: icons only, 40 × 50 pt tabs
/// 6 pt inside its ends and 4 pt inside its sides, with a 44 × 58 pt selection. Its tabs keep their titles for
/// VoiceOver.
struct LensTabStrip: UIViewRepresentable {
    struct Item: Equatable {
        let title: String
        let symbol: String
    }

    struct Gap: Equatable {
        /// The gap comes before this tab.
        let index: Int
        let length: CGFloat
    }

    final class Coordinator {
        var onSelect: ((Int) -> Void)?

        fileprivate var drawn: Drawn?
        fileprivate var segments = [LensTabStripView.Segment]()
    }

    fileprivate struct Drawn: Equatable {
        let items: [Item]
        let size: CGSize
        let axis: Axis
        let colorScheme: ColorScheme
        let scale: CGFloat
    }

    static let inset: CGFloat = 4
    /// The standing strip's width and its tabs' length.
    static let standingWidth: CGFloat = 48
    static let standingTabLength: CGFloat = 50

    private static let standingInset: CGFloat = 6
    private static let standingSelectionOutset = CGSize(width: 2, height: 4)

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.layoutDirection) private var layoutDirection

    let items: [Item]
    let selectedIndex: Int?
    let width: CGFloat
    let height: CGFloat
    var axis = Axis.horizontal
    var gap: Gap?
    let onSelect: (Int) -> Void

    private var layout: LensTabStripView.Layout {
        switch axis {
        case .horizontal:
            LensTabStripView.Layout(
                axis: .horizontal,
                inset: Self.inset,
                crossInset: Self.inset,
                gap: gap,
                isRTL: layoutDirection == .rightToLeft,
            )
        case .vertical:
            LensTabStripView.Layout(
                axis: .vertical,
                inset: Self.standingInset,
                crossInset: Self.inset,
                selectionOutset: Self.standingSelectionOutset,
                gap: gap,
            )
        }
    }

    private var segmentSize: CGSize {
        let count = CGFloat(max(1, items.count))
        let layout = layout
        let gap = gap?.length ?? 0
        return switch axis {
        case .horizontal:
            CGSize(
                width: max(0, (width - 2 * layout.inset - gap) / count),
                height: height - 2 * layout.crossInset,
            )
        case .vertical:
            CGSize(
                width: width - 2 * layout.crossInset,
                height: max(0, (height - 2 * layout.inset - gap) / count),
            )
        }
    }

    static func standingHeight(forItems count: Int) -> CGFloat {
        CGFloat(count) * standingTabLength + 2 * standingInset
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> LensTabStripView {
        let view = LensTabStripView()
        let coordinator = context.coordinator
        view.onSelect = { [weak coordinator] index in coordinator?.onSelect?(index) }
        return view
    }

    func updateUIView(_ view: LensTabStripView, context: Context) {
        context.coordinator.onSelect = onSelect
        view.update(segments: segments(context.coordinator), layout: layout, selectedIndex: selectedIndex)
    }

    func sizeThatFits(_: ProposedViewSize, uiView _: LensTabStripView, context _: Context) -> CGSize? {
        CGSize(width: width, height: height)
    }

    /// Draws each tab twice, plain and selected, only when the tabs, their size or the appearance change.
    private func segments(_ coordinator: Coordinator) -> [LensTabStripView.Segment] {
        let drawn = Drawn(items: items, size: segmentSize, axis: axis, colorScheme: colorScheme, scale: displayScale)
        guard coordinator.drawn != drawn else { return coordinator.segments }
        coordinator.segments = items.map { item in
            LensTabStripView.Segment(
                title: item.title,
                image: draw(item, selected: false),
                selectedImage: draw(item, selected: true),
                length: axis == .horizontal ? segmentSize.width : segmentSize.height,
            )
        }
        coordinator.drawn = drawn
        return coordinator.segments
    }

    @MainActor private func draw(_ item: Item, selected: Bool) -> UIImage? {
        let renderer = ImageRenderer(content: VStack(spacing: 3) {
            Image(systemName: item.symbol)
                .font(.system(size: 19, weight: .semibold))
                .frame(height: 22)
            if axis == .horizontal {
                Text(item.title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 2)
            }
        }
        .foregroundStyle(selected ? Color.brand : Color.primary)
        .frame(width: segmentSize.width, height: segmentSize.height)
        .environment(\.colorScheme, colorScheme))
        renderer.scale = displayScale
        return renderer.uiImage?.withRenderingMode(.alwaysOriginal)
    }
}

// MARK: - LensTabStripView

/// A capsule of interactive glass whose tabs share it, with the liquid lens over the selected tab. The tabs and
/// the lens lie in a strip clipped to the capsule; a lifted lens is drawn above it and is not clipped. Every move
/// starts from where the lens is on screen, so quick touches run into each other instead of skipping the
/// animation. Where UIKit has no lens, a glass view springs between the tabs instead.
final class LensTabStripView: UIView, UIGestureRecognizerDelegate {
    struct Segment {
        let title: String
        let image: UIImage?
        let selectedImage: UIImage?
        let length: CGFloat
    }

    struct Layout: Equatable {
        var axis = Axis.horizontal
        /// From the strip's ends to the first and last tabs, and from its sides to every tab.
        var inset: CGFloat = 0
        var crossInset: CGFloat = 0
        /// How far the selection reaches past its tab on each side.
        var selectionOutset = CGSize.zero
        var gap: LensTabStrip.Gap?
        var isRTL = false
    }

    /// A finger holding the lens; positions are along the strip.
    private struct Drag {
        let lensStart: CGFloat
        let lensLength: CGFloat
        let touchStart: CGFloat
        var touch: CGFloat
        let time: TimeInterval
    }

    private static let springDuration: TimeInterval = 0.4
    /// A short spring keeps the lens under a moving finger without jumps.
    private static let followDuration: TimeInterval = 0.18
    private static let fadeDuration: TimeInterval = 0.2
    /// The least time the lens stays lifted after a tap, so that it crosses the strip as a lens.
    private static let liftDuration: TimeInterval = 0.3
    private static let selectionTint = UIColor.label.withAlphaComponent(0.08)

    var onSelect: ((Int) -> Void)?

    /// Where the lifted lens is drawn: it holds the capsule and does not clip.
    private let liftedContainer = UIView()
    private let backgroundView: UIVisualEffectView = {
        let effect = UIGlassEffect(style: .regular)
        effect.isInteractive = true
        let view = UIVisualEffectView(effect: effect)
        view.cornerConfiguration = .capsule()
        return view
    }()

    private let clipView = UIView()
    /// The tabs, the lens and the selected labels the lens shows.
    private let stripView = UIView()
    private let selectedLabelsView = UIView()
    /// The selected tab's background, which the lens cuts to its shape at rest.
    private let restingTintView = UIView()
    private let labelsView = UIView()
    private let fallbackSelectionView = UIVisualEffectView()
    private let dragRecognizer = LiquidLensTabRecognizer(target: nil, action: nil)
    private var lens: LiquidLens?
    private var buttons = [LensTabButton]()
    private var selectedLabels = [UIImageView]()
    private var segments = [Segment]()
    private var layout = Layout()
    private var selectedIndex: Int?
    private var drag: Drag?
    private var isLifted = false
    private var lowering: Task<Void, Never>?
    private var fallbackFrame: CGRect?

    private var isHorizontal: Bool { layout.axis == .horizontal }

    init() {
        super.init(frame: .zero)
        backgroundColor = .clear
        addSubview(liftedContainer)
        liftedContainer.addSubview(backgroundView)
        clipView.clipsToBounds = true
        clipView.layer.cornerCurve = .continuous
        backgroundView.contentView.addSubview(clipView)
        clipView.addSubview(stripView)

        selectedLabelsView.isUserInteractionEnabled = false
        selectedLabelsView.addSubview(restingTintView)
        stripView.addSubview(selectedLabelsView)
        stripView.addSubview(labelsView)
        self.lens = LiquidLens(
            liftedContainer: liftedContainer,
            liftedContent: selectedLabelsView,
            punchout: labelsView,
        )
        if lens == nil {
            selectedLabelsView.removeFromSuperview()
            fallbackSelectionView.isUserInteractionEnabled = false
            fallbackSelectionView.clipsToBounds = true
            fallbackSelectionView.cornerConfiguration = .capsule()
            fallbackSelectionView.alpha = 0
            let effect = UIGlassEffect(style: .regular)
            effect.tintColor = Self.selectionTint
            fallbackSelectionView.effect = effect
            stripView.insertSubview(fallbackSelectionView, belowSubview: labelsView)
        }

        dragRecognizer.addTarget(self, action: #selector(dragged(_:)))
        dragRecognizer.delegate = self
        addGestureRecognizer(dragRecognizer)

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _) in
            view.restingTintView.backgroundColor = Self.selectionTint.resolvedColor(with: view.traitCollection)
        }
        restingTintView.backgroundColor = Self.selectionTint.resolvedColor(with: traitCollection)
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        liftedContainer.frame = bounds
        backgroundView.frame = bounds
        clipView.frame = backgroundView.contentView.bounds
        clipView.layer.cornerRadius = min(bounds.width, bounds.height) / 2
        stripView.frame = clipView.bounds
        selectedLabelsView.frame = stripView.bounds
        restingTintView.frame = selectedLabelsView.bounds
        labelsView.frame = stripView.bounds

        var offset = layout.inset
        for (index, segment) in segments.enumerated() where buttons.indices.contains(index) {
            if let gap = layout.gap, gap.index == index { offset += gap.length }
            let start = isHorizontal && layout.isRTL ? bounds.width - offset - segment.length : offset
            let frame = tabFrame(start: start, length: segment.length)
            buttons[index].frame = frame
            selectedLabels[index].frame = frame
            offset += segment.length
        }
        placeSelection(springDuration: nil)
    }

    /// Touches inside the capsule go to the strip; the corners outside it take none.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha > 0.01, self.point(inside: point, with: event) else {
            return nil
        }
        return labelsView.hitTest(convert(point, to: labelsView), with: event) ?? self
    }

    func update(segments: [Segment], layout: Layout, selectedIndex: Int?) {
        let isRebuilt = self.segments.count != segments.count || self.layout != layout
        self.segments = segments
        self.layout = layout
        while buttons.count < segments.count {
            let button = LensTabButton(type: .custom)
            button.isPointerInteractionEnabled = true
            button.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            labelsView.addSubview(button)
            buttons.append(button)
            let selectedLabel = UIImageView()
            selectedLabel.contentMode = .center
            selectedLabelsView.addSubview(selectedLabel)
            selectedLabels.append(selectedLabel)
        }
        while buttons.count > segments.count {
            buttons.removeLast().removeFromSuperview()
            selectedLabels.removeLast().removeFromSuperview()
        }
        for (index, segment) in segments.enumerated() {
            // Under the lens the selected label shows through, so the buttons keep their plain label.
            buttons[index].configure(segment, showsSelectedImage: lens == nil)
            selectedLabels[index].image = segment.selectedImage
        }
        if isRebuilt { cancelDrag() }
        setNeedsLayout()
        select(selectedIndex, animated: !isRebuilt && window != nil)
    }

    /// The drag leaves the capsule's own response to the touch running.
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }

    private func select(_ index: Int?, animated: Bool) {
        let isChanged = selectedIndex != index
        selectedIndex = index
        for (offset, button) in buttons.enumerated() {
            button.setSelected(offset == index, animated: animated)
        }
        guard isChanged, animated else { return }
        placeSelection(springDuration: Self.springDuration)
    }

    /// Puts the lens over the selected tab, or under the finger during a drag. Called by every layout pass, so
    /// it changes nothing that is already where it should be.
    private func placeSelection(springDuration: TimeInterval?) {
        let index = selectedIndex.flatMap { buttons.indices.contains($0) ? $0 : nil }
        let frame = drag.map(lensFrame) ?? index.map { selectionFrame(around: buttons[$0].frame) }
        guard let lens else {
            placeFallbackSelection(frame, springDuration: springDuration)
            return
        }
        // A lifted lens is clear glass, as the system's is.
        let restingAlpha: CGFloat = isLifted ? 0 : 1
        if restingTintView.alpha != restingAlpha {
            let changes = { self.restingTintView.alpha = restingAlpha }
            if springDuration == nil {
                changes()
            } else {
                UIView.animate(
                    withDuration: Self.fadeDuration,
                    delay: 0,
                    options: [.beginFromCurrentState, .allowUserInteraction],
                    animations: changes,
                )
            }
        }
        lens.place(frame, isLifted: isLifted, springDuration: springDuration)
    }

    private func placeFallbackSelection(_ frame: CGRect?, springDuration: TimeInterval?) {
        guard let frame else {
            fallbackFrame = nil
            fallbackSelectionView.alpha = 0
            return
        }
        guard frame != fallbackFrame else { return }
        if fallbackFrame == nil { fallbackSelectionView.frame = frame }
        fallbackFrame = frame
        let changes = {
            self.fallbackSelectionView.frame = frame
            self.fallbackSelectionView.alpha = 1
        }
        guard let springDuration else {
            changes()
            return
        }
        UIView.animate(
            springDuration: springDuration,
            bounce: 0.15,
            initialSpringVelocity: 0,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState],
            animations: changes,
        )
    }

    // MARK: Choosing

    /// VoiceOver and the pointer activate a tab as a button.
    @objc private func tapped(_ button: LensTabButton) {
        guard let index = buttons.firstIndex(of: button) else { return }
        let moves = index != selectedIndex
        if moves { lift() }
        choose(index)
        if moves { lower(after: Self.liftDuration) }
    }

    private func choose(_ index: Int) {
        select(index, animated: true)
        onSelect?(index)
    }

    private func lift() {
        lowering?.cancel()
        lowering = nil
        isLifted = true
    }

    private func lower(after delay: TimeInterval) {
        lowering?.cancel()
        lowering = nil
        guard delay > 0 else {
            isLifted = false
            placeSelection(springDuration: Self.springDuration)
            return
        }
        lowering = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard let self, !Task.isCancelled else { return }
            lowering = nil
            isLifted = false
            placeSelection(springDuration: Self.springDuration)
        }
    }

    // MARK: Dragging

    @objc private func dragged(_ recognizer: LiquidLensTabRecognizer) {
        let location = recognizer.location(in: stripView)
        let position = isHorizontal ? location.x : location.y
        switch recognizer.state {
        case .began:
            guard let index = segmentIndex(nearest: position) else { return }
            let frame = buttons[index].frame
            drag = Drag(
                lensStart: isHorizontal ? frame.minX : frame.minY,
                lensLength: isHorizontal ? frame.width : frame.height,
                touchStart: position,
                touch: position,
                time: CACurrentMediaTime(),
            )
            lift()
            placeSelection(springDuration: Self.springDuration)
        case .changed:
            guard drag != nil else { return }
            drag?.touch = position
            placeSelection(springDuration: Self.followDuration)
        case .ended:
            guard let drag else { return }
            self.drag = nil
            let lens = lensFrame(drag)
            if let index = segmentIndex(nearest: isHorizontal ? lens.midX : lens.midY) {
                choose(index)
            }
            placeSelection(springDuration: Self.springDuration)
            lower(after: Self.liftDuration - (CACurrentMediaTime() - drag.time))
        default:
            cancelDrag()
        }
    }

    private func cancelDrag() {
        guard drag != nil else { return }
        drag = nil
        placeSelection(springDuration: Self.springDuration)
        lower(after: 0)
    }

    /// The lens during a drag: the touched tab's size, moved by the finger and kept inside the strip.
    private func lensFrame(_ drag: Drag) -> CGRect {
        let length = isHorizontal ? stripView.bounds.width : stripView.bounds.height
        let farthest = max(layout.inset, length - layout.inset - drag.lensLength)
        let start = min(max(drag.lensStart + drag.touch - drag.touchStart, layout.inset), farthest)
        return selectionFrame(around: tabFrame(start: start, length: drag.lensLength))
    }

    /// A tab's frame from where it starts along the strip.
    private func tabFrame(start: CGFloat, length: CGFloat) -> CGRect {
        if isHorizontal {
            CGRect(x: start, y: layout.crossInset, width: length, height: bounds.height - 2 * layout.crossInset)
        } else {
            CGRect(x: layout.crossInset, y: start, width: bounds.width - 2 * layout.crossInset, height: length)
        }
    }

    private func selectionFrame(around frame: CGRect) -> CGRect {
        frame.insetBy(dx: -layout.selectionOutset.width, dy: -layout.selectionOutset.height)
    }

    private func segmentIndex(nearest position: CGFloat) -> Int? {
        buttons.indices.min { lhs, rhs in
            distance(from: position, to: buttons[lhs].frame) < distance(from: position, to: buttons[rhs].frame)
        }
    }

    private func distance(from position: CGFloat, to frame: CGRect) -> CGFloat {
        if isHorizontal {
            max(frame.minX - position, 0, position - frame.maxX)
        } else {
            max(frame.minY - position, 0, position - frame.maxY)
        }
    }
}

// MARK: - LensTabButton

/// A tab does not dim while pressed: the lens and the interactive capsule answer the touch.
private final class LensTabButton: UIButton {
    func configure(_ segment: LensTabStripView.Segment, showsSelectedImage: Bool) {
        let selectedImage = showsSelectedImage ? segment.selectedImage : segment.image
        setImage(segment.image, for: .normal)
        setImage(segment.image, for: .highlighted)
        setImage(selectedImage, for: .selected)
        setImage(selectedImage, for: [.selected, .highlighted])
        accessibilityLabel = segment.title
    }

    func setSelected(_ isSelected: Bool, animated: Bool) {
        accessibilityTraits = isSelected ? [.button, .selected] : .button
        guard self.isSelected != isSelected else { return }
        guard animated else {
            self.isSelected = isSelected
            return
        }
        UIView.transition(
            with: self,
            duration: 0.2,
            options: [.transitionCrossDissolve, .allowUserInteraction, .beginFromCurrentState],
        ) {
            self.isSelected = isSelected
        }
    }
}
