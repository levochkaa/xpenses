// LensTabStrip.swift

import SwiftUI

// MARK: - LensTabStrip

/// The tabs' glass capsule with UIKit's liquid lens over the selected tab, as the system tab bar and
/// Telegram's have: a touch lifts the lens and brings it to the finger, the lens follows the finger, and
/// letting go selects the tab under it. Ported from ArtWorkout's `GlassSegmentedPicker`.
///
/// `add` draws the lime + button in the same glass container as the capsule, as ArtWorkout's bars do, so the two
/// are drawn as one glass: beside the capsule, over a `gap` between two tabs in its middle, or under a standing
/// strip. A long press on the + moves it, and `AddButton.onMove` reports the finger.
///
/// A `.vertical` strip stands as the system's tab bar stands on iPhone Duo: icons only, 40 × 50 pt tabs 6 pt inside
/// its ends and 4 pt inside its sides, with a 44 × 58 pt selection. Held, it widens and shows the titles
/// (`LensTabHold`).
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

    /// The + button. A standing strip puts it under the tabs whatever `placement` says.
    struct AddButton {
        var placement = AddButtonPlacement.trailing
        let onTap: () -> Void
        /// Lets a long press move the button: the finger's horizontal offset, and `nil` when it lets go.
        var onMove: ((CGFloat?) -> Void)?
        /// VoiceOver's actions that move the button.
        var onPlace: ((AddButtonPlacement) -> Void)?
    }

    final class Coordinator {
        var onSelect: ((Int) -> Void)?
        var add: AddButton?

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
    /// The gap between the capsule and the + button beside or under it.
    static let addSpacing: CGFloat = 12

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
    var add: AddButton?
    let onSelect: (Int) -> Void

    private var accessory: LensTabStripView.Accessory? {
        guard let add else { return nil }
        return switch axis {
        case .vertical:
            LensTabStripView.Accessory(placement: .trailing, spacing: Self.addSpacing, side: width, symbolSize: 20)
        case .horizontal where add.placement == .center:
            // Over the gap, a little smaller than the capsule is high.
            LensTabStripView.Accessory(
                placement: .center,
                spacing: 0,
                side: height - 8,
                symbolSize: 22,
                isMovable: add.onMove != nil,
            )
        case .horizontal:
            LensTabStripView.Accessory(
                placement: add.placement,
                spacing: Self.addSpacing,
                side: height,
                symbolSize: 24,
                isMovable: add.onMove != nil,
            )
        }
    }

    private var layout: LensTabStripView.Layout {
        switch axis {
        case .horizontal:
            LensTabStripView.Layout(
                axis: .horizontal,
                inset: Self.inset,
                crossInset: Self.inset,
                gap: gap,
                isRTL: layoutDirection == .rightToLeft,
                accessory: accessory,
            )
        case .vertical:
            LensTabStripView.Layout(
                axis: .vertical,
                inset: Self.standingInset,
                crossInset: Self.inset,
                selectionOutset: Self.standingSelectionOutset,
                gap: gap,
                widensOnHold: true,
                accessory: accessory,
            )
        }
    }

    /// The capsule's length along the strip: all of it, or what the + button beside or under it leaves.
    private var capsuleLength: CGFloat {
        let length = axis == .horizontal ? width : height
        guard let accessory, accessory.placement != .center else { return length }
        return max(0, length - accessory.spacing - accessory.side)
    }

    private var segmentSize: CGSize {
        let count = CGFloat(max(1, items.count))
        let layout = layout
        let along = max(0, (capsuleLength - 2 * layout.inset - (gap?.length ?? 0)) / count)
        return switch axis {
        case .horizontal: CGSize(width: along, height: height - 2 * layout.crossInset)
        case .vertical: CGSize(width: width - 2 * layout.crossInset, height: along)
        }
    }

    /// The standing capsule with the + button under it.
    static func standingHeight(forItems count: Int) -> CGFloat {
        CGFloat(count) * standingTabLength + 2 * standingInset + addSpacing + standingWidth
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> LensTabStripView {
        let view = LensTabStripView()
        let coordinator = context.coordinator
        view.onSelect = { [weak coordinator] index in coordinator?.onSelect?(index) }
        view.onAccessory = { [weak coordinator] in coordinator?.add?.onTap() }
        view.onAccessoryMove = { [weak coordinator] offset in coordinator?.add?.onMove?(offset) }
        view.onAccessoryPlace = { [weak coordinator] placement in coordinator?.add?.onPlace?(placement) }
        return view
    }

    func updateUIView(_ view: LensTabStripView, context: Context) {
        context.coordinator.onSelect = onSelect
        context.coordinator.add = add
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
/// A strip that `widensOnHold` is held as the system's tab bar is on iPhone Duo (`LensTabHold`): the touch lifts
/// the lens and grows the capsule, and after 0.2 s, or as soon as the finger moves, the capsule widens and shows
/// the titles. A display link steps the springs and lays out the capsule, the tabs and the lens from them, so they
/// move as one; the release springs back in Core Animation.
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
        /// A standing strip that widens and shows its titles while held.
        var widensOnHold = false
        var accessory: Accessory?
    }

    /// The + button: a glass circle in the capsule's glass container.
    struct Accessory: Equatable {
        /// Beside the capsule, at its leading or trailing end, or over the `gap` in its middle; a standing strip
        /// takes `.trailing` as under it.
        var placement: AddButtonPlacement
        /// From the capsule; none over the gap.
        var spacing: CGFloat
        var side: CGFloat
        var symbolSize: CGFloat
        /// A long press moves it.
        var isMovable = false
    }

    /// A finger holding the lens; positions are along the strip.
    private struct Drag {
        let lensStart: CGFloat
        let lensLength: CGFloat
        let touchStart: CGFloat
        var touch: CGFloat
        let time: TimeInterval
    }

    /// A finger holding a strip that widens; positions are along the strip, in this view.
    private struct Hold {
        let startIndex: Int
        let touchStart: CGFloat
        var touch: CGFloat
        let time: TimeInterval
        var lastTime: TimeInterval
        var press: LensTabSpring
        var expand: LensTabSpring
        /// The lens's centre along the strip, in the resting capsule's coordinates.
        var lens: LensTabSpring
    }

    private static let springDuration: TimeInterval = 0.4
    /// A short spring keeps the lens under a moving finger without jumps.
    private static let followDuration: TimeInterval = 0.18
    private static let fadeDuration: TimeInterval = 0.2
    /// The least time the lens stays lifted after a tap, so that it crosses the strip as a lens.
    private static let liftDuration: TimeInterval = 0.3
    private static let selectionTint = UIColor.label.withAlphaComponent(0.08)
    /// A held strip widens after this long, or as soon as the finger moves this far.
    private static let holdExpandDelay: TimeInterval = 0.2
    private static let holdExpandDistance: CGFloat = 4
    private static let holdTitleFont = UIFont.systemFont(ofSize: 10, weight: .medium)
    /// Keeps a held title off the widened capsule's sides; a long title shrinks before it reaches them.
    private static let holdTitleInset: CGFloat = 6
    /// The titles fade out on release before the narrowing capsule passes them.
    private static let holdTitleFadeDuration: TimeInterval = 0.15
    /// How far the lifted lens's container reaches past the strip, so a held capsule and its lens are not cut.
    private static let liftedContainerOutset: CGFloat = 100

    var onSelect: ((Int) -> Void)?
    var onAccessory: (() -> Void)?
    /// A long press moving the + button: the finger's horizontal offset, `nil` when it lets go.
    var onAccessoryMove: ((CGFloat?) -> Void)?
    var onAccessoryPlace: ((AddButtonPlacement) -> Void)?

    /// Where the lifted lens is drawn: it holds the capsule and does not clip.
    private let liftedContainer = UIView()
    /// The glass container the capsule and the + button share, so that they are drawn as one glass. They stay two
    /// shapes and do not merge.
    private let glassContainerView: UIVisualEffectView = {
        let effect = UIGlassContainerEffect()
        effect.spacing = 0
        return UIVisualEffectView(effect: effect)
    }()

    /// Holds the + button over the middle of the capsule, outside the glass container: there the container would
    /// blend the circle's glass into the capsule's and blur it. Lies over the container, in its coordinates.
    private let inlineAccessoryHost = UIView()

    /// The lime + button.
    private let accessoryView: UIVisualEffectView = {
        let effect = UIGlassEffect(style: .regular)
        effect.isInteractive = true
        effect.tintColor = UIColor(Color.highlight)
        let view = UIVisualEffectView(effect: effect)
        view.cornerConfiguration = .capsule()
        view.isHidden = true
        return view
    }()

    private let accessoryButton = UIButton(type: .custom)
    private let moveRecognizer = UILongPressGestureRecognizer()
    /// Where the finger took the + button, in this view.
    private var moveStart: CGFloat?
    private var accessorySymbolSize: CGFloat?
    /// The middle of the gap between the tabs, along the capsule.
    private var gapCenter: CGFloat?
    private let backgroundView: UIVisualEffectView = {
        let effect = UIGlassEffect(style: .regular)
        effect.isInteractive = true
        // No `cornerConfiguration`: `.capsule()` takes its radius from the final bounds and overrides the layer's,
        // so a release spring narrowing the capsule showed it with square corners. The layer's radius shapes the
        // glass, as in Telegram's glass views.
        return UIVisualEffectView(effect: effect)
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
    /// The titles a hold shows: over the tabs, and under the lens in the selected color.
    private var titleLabels = [UILabel]()
    private var selectedTitleLabels = [UILabel]()
    /// The tabs' resting frames in the strip; a hold moves and scales the tabs from them.
    private var segmentFrames = [CGRect]()
    private var segments = [Segment]()
    private var layout = Layout()
    private var selectedIndex: Int?
    private var drag: Drag?
    private var hold: Hold?
    private var holdLink: CADisplayLink?
    private var isLifted = false
    private var lowering: Task<Void, Never>?
    private var fallbackFrame: CGRect?

    private var isHorizontal: Bool { layout.axis == .horizontal }

    /// The capsule at rest, in this view and in the glass container alike: all of it, or what the + button beside
    /// or under it leaves.
    private var restingCapsuleFrame: CGRect {
        guard let accessory = layout.accessory, accessory.placement != .center else { return bounds }
        let room = accessory.side + accessory.spacing
        guard isHorizontal else {
            return CGRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - room))
        }
        let width = max(0, bounds.width - room)
        return CGRect(x: accessoryIsOnTheRight ? 0 : room, y: 0, width: width, height: bounds.height)
    }

    /// The + button at rest.
    private var restingAccessoryFrame: CGRect {
        guard let accessory = layout.accessory else { return .zero }
        let side = accessory.side
        guard isHorizontal else {
            return CGRect(
                x: (bounds.width - side) / 2,
                y: bounds.height - side,
                width: side,
                height: side,
            )
        }
        let y = (bounds.height - side) / 2
        switch accessory.placement {
        case .center:
            let capsule = restingCapsuleFrame
            let center = capsule.minX + (gapCenter ?? capsule.width / 2)
            return CGRect(x: center - side / 2, y: y, width: side, height: side)
        case .leading,
             .trailing:
            return CGRect(x: accessoryIsOnTheRight ? bounds.width - side : 0, y: y, width: side, height: side)
        }
    }

    private var accessoryIsOnTheRight: Bool {
        (layout.accessory?.placement == .trailing) != layout.isRTL
    }

    init() {
        super.init(frame: .zero)
        backgroundColor = .clear
        addSubview(liftedContainer)
        liftedContainer.addSubview(glassContainerView)
        liftedContainer.addSubview(inlineAccessoryHost)
        glassContainerView.contentView.addSubview(backgroundView)
        glassContainerView.contentView.addSubview(accessoryView)
        moveRecognizer.minimumPressDuration = 0.35
        moveRecognizer.addTarget(self, action: #selector(movedAccessory(_:)))
        accessoryView.addGestureRecognizer(moveRecognizer)
        accessoryButton.accessibilityLabel = String(localized: "Add transaction")
        accessoryButton.addTarget(self, action: #selector(accessoryTapped), for: .touchUpInside)
        accessoryView.contentView.addSubview(accessoryButton)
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
        let outset = Self.liftedContainerOutset
        liftedContainer.frame = bounds.insetBy(dx: -outset, dy: -outset)
        glassContainerView.frame = CGRect(origin: CGPoint(x: outset, y: outset), size: bounds.size)
        inlineAccessoryHost.frame = glassContainerView.frame
        // A widening strip's titles and grown tabs run past the resting capsule while it springs back, as the
        // system's do.
        clipView.clipsToBounds = !layout.widensOnHold
        let capsuleLength = isHorizontal ? restingCapsuleFrame.width : restingCapsuleFrame.height
        var offset = layout.inset
        gapCenter = nil
        segmentFrames = segments.enumerated().map { index, segment in
            if let gap = layout.gap, gap.index == index {
                let center = offset + gap.length / 2
                gapCenter = isHorizontal && layout.isRTL ? capsuleLength - center : center
                offset += gap.length
            }
            let start = isHorizontal && layout.isRTL ? capsuleLength - offset - segment.length : offset
            offset += segment.length
            return tabFrame(start: start, length: segment.length)
        }
        accessoryView.isHidden = layout.accessory == nil
        if let accessory = layout.accessory {
            let host = accessory.placement == .center && isHorizontal
                ? inlineAccessoryHost
                : glassContainerView.contentView
            if accessoryView.superview !== host { host.addSubview(accessoryView) }
            // By bounds and centre: a moving button carries a transform.
            let frame = restingAccessoryFrame
            accessoryView.bounds = CGRect(origin: .zero, size: frame.size)
            accessoryView.center = CGPoint(x: frame.midX, y: frame.midY)
            accessoryButton.frame = accessoryView.contentView.bounds
            accessoryView.layer.cornerRadius = min(frame.width, frame.height) / 2
        }
        layoutCapsule()
        placeSelection(springDuration: nil)
    }

    /// Touches inside the capsule go to the strip; the corners outside it take none.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha > 0.01, self.point(inside: point, with: event) else {
            return nil
        }
        if !accessoryView.isHidden, accessoryView.convert(accessoryView.bounds, to: self).contains(point) {
            return accessoryButton
        }
        guard backgroundView.convert(backgroundView.bounds, to: self).contains(point) else { return nil }
        return labelsView.hitTest(convert(point, to: labelsView), with: event) ?? self
    }

    private static func makeTitleLabel(in container: UIView) -> UILabel {
        let label = UILabel()
        label.font = holdTitleFont
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        // The layer fades the title, and `alpha` stays 1: UIKit takes a new label's `alpha` from its layer's opacity
        // and draws the text with it. Outside a hold the title is also hidden: UIKit sets the layer's opacity back
        // from `alpha` when the strip comes back to a window.
        label.layer.opacity = 0
        label.alpha = 1
        label.isHidden = true
        label.isAccessibilityElement = false
        // Clear by its layer alone, the title would still count as on screen; the tab buttons carry the titles.
        label.accessibilityElementsHidden = true
        container.addSubview(label)
        return label
    }

    func update(segments: [Segment], layout: Layout, selectedIndex: Int?) {
        let isRebuilt = self.segments.count != segments.count || self.layout != layout
        let isAccessoryMoved = self.layout.accessory != nil && self.layout.accessory != layout.accessory
            && window != nil
        updateAccessory(layout.accessory)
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
        updateTitles()
        if isRebuilt { cancelDrag() }
        setNeedsLayout()
        select(selectedIndex, animated: !isRebuilt && window != nil)
        if isAccessoryMoved {
            // The capsule makes room and the + button takes its new place in one spring.
            UIView.animate(
                springDuration: 0.38,
                bounce: 0.2,
                initialSpringVelocity: 0,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction],
            ) {
                self.layoutIfNeeded()
            }
        }
    }

    /// The drag leaves the capsule's own response to the touch running.
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }

    /// The + button is not part of the strip the lens is dragged along.
    func gestureRecognizer(_: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(touch.view?.isDescendant(of: accessoryView) ?? false)
    }

    /// Steps the springs on real time, so a slow frame does not slow the motion down, and lays the strip out
    /// from them.
    fileprivate func stepHold() {
        guard var hold, let rest = holdRest() else {
            holdLink?.invalidate()
            holdLink = nil
            return
        }
        let now = CACurrentMediaTime()
        let time = CGFloat(min(now - hold.lastTime, 1.0 / 15.0))
        hold.lastTime = now
        if now - hold.time >= Self.holdExpandDelay {
            hold.expand.target = 1
        }
        hold.press.advance(by: time)
        hold.expand.advance(by: time)
        let held = LensTabHold(press: hold.press.value, expand: hold.expand.value, rest: rest)
        if let first = held.itemCenters.first, let last = held.itemCenters.last {
            // The capsule's growth carries the lens with the pressed tab; from there it follows the finger.
            let start = held.itemCenters[min(hold.startIndex, held.itemCenters.count - 1)]
            hold.lens.target = held.capsuleFrame.minY + min(max(start + hold.touch - hold.touchStart, first), last)
        }
        hold.lens.advance(by: time)
        self.hold = hold
        layoutCapsule()
        placeSelection(springDuration: nil)
    }

    private func updateAccessory(_ accessory: Accessory?) {
        guard let accessory else { return }
        if accessorySymbolSize != accessory.symbolSize {
            accessorySymbolSize = accessory.symbolSize
            let plus = UIImage(
                systemName: "plus",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: accessory.symbolSize, weight: .bold),
            )?
                .withTintColor(UIColor(Color.ink), renderingMode: .alwaysOriginal)
            // The interactive glass answers the press, so the + does not dim.
            accessoryButton.setImage(plus, for: .normal)
            accessoryButton.setImage(plus, for: .highlighted)
        }
        moveRecognizer.isEnabled = accessory.isMovable
        accessoryButton.accessibilityCustomActions = accessory.isMovable
            ? [
                (String(localized: "Move to the left"), AddButtonPlacement.leading),
                (String(localized: "Move to the middle"), .center),
                (String(localized: "Move to the right"), .trailing),
            ].map { name, placement in
                UIAccessibilityCustomAction(name: name) { [weak self] _ in
                    self?.onAccessoryPlace?(placement)
                    return true
                }
            }
            : nil
    }

    /// A long press lifts the + button, and the finger carries it along the bar; where it lets go is the caller's.
    @objc private func movedAccessory(_ recognizer: UILongPressGestureRecognizer) {
        let position = recognizer.location(in: self).x
        switch recognizer.state {
        case .began:
            moveStart = position
            UIView.animate(springDuration: 0.3, bounce: 0.2) {
                self.accessoryView.transform = CGAffineTransform(scaleX: 1.12, y: 1.12)
            }
            onAccessoryMove?(0)
        case .changed:
            guard let moveStart else { return }
            let offset = position - moveStart
            accessoryView.transform = CGAffineTransform(translationX: offset, y: 0).scaledBy(x: 1.12, y: 1.12)
            onAccessoryMove?(offset)
        default:
            guard moveStart != nil else { return }
            moveStart = nil
            UIView.animate(
                springDuration: 0.38,
                bounce: 0.2,
                initialSpringVelocity: 0,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction],
            ) {
                self.accessoryView.transform = .identity
            }
            onAccessoryMove?(nil)
        }
    }

    @objc private func accessoryTapped() {
        onAccessory?()
    }

    /// Lays out the capsule and its tabs: at rest, or as the hold has them.
    private func layoutCapsule() {
        let resting = restingCapsuleFrame
        let held = heldStrip()
        let capsule = held.map { $0.capsuleFrame.offsetBy(dx: resting.minX, dy: resting.minY) } ?? resting
        backgroundView.frame = capsule
        clipView.frame = backgroundView.contentView.bounds
        // The radius springs with the frame.
        let radius = min(capsule.width, capsule.height) / 2
        backgroundView.layer.cornerRadius = radius
        clipView.layer.cornerRadius = radius
        stripView.frame = clipView.bounds
        selectedLabelsView.frame = stripView.bounds
        restingTintView.frame = selectedLabelsView.bounds
        labelsView.frame = stripView.bounds

        let itemScale = hold.map { 1 + (LensTabHold.liftedItemScale - 1) * $0.press.value } ?? 1
        let titleAlpha = hold.map { Float(min(1, max(0, $0.expand.value * 2.5))) } ?? 0
        for (index, frame) in segmentFrames.enumerated() where buttons.indices.contains(index) {
            var center = CGPoint(x: frame.midX, y: frame.midY)
            var transform = CGAffineTransform.identity
            if let held, held.itemCenters.indices.contains(index) {
                center = CGPoint(x: capsule.width / 2, y: held.itemCenters[index])
                // The icon grows on top of the tab's scale and rises; the title keeps its place under the tab's
                // centre, so the two rise together as the system's do.
                let scale = itemScale * held.iconScale
                transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: 0, ty: held.iconOffset * itemScale)
            }
            for view in [buttons[index], selectedLabels[index]] as [UIView] {
                view.bounds = CGRect(origin: .zero, size: frame.size)
                view.center = center
                view.transform = transform
            }
            guard titleLabels.indices.contains(index), selectedTitleLabels.indices.contains(index) else { continue }
            for label in [titleLabels[index], selectedTitleLabels[index]] {
                label.center = CGPoint(x: center.x, y: center.y + LensTabHold.titleOffset * itemScale)
                label.transform = CGAffineTransform(scaleX: itemScale, y: itemScale)
                // By the layer: a label's `alpha` reached the screen only with the next layout pass, which the tab
                // switch holds back, so the titles stood through the release's fade and then vanished.
                if label.layer.opacity != titleAlpha { label.layer.opacity = titleAlpha }
            }
        }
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
        let index = selectedIndex.flatMap { segmentFrames.indices.contains($0) ? $0 : nil }
        let frame = holdLensFrame() ?? drag.map(lensFrame) ?? index.map { selectionFrame(around: segmentFrames[$0]) }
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
        if hold != nil, springDuration == nil, let frame {
            lens.follow(frame)
        } else {
            lens.place(frame, isLifted: isLifted, springDuration: springDuration)
        }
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
        // The tab switch stalls the main thread. Reported at once, it ran before this pass committed its
        // animations, so the lens and a released hold stood still through the stall and then jumped; committed
        // first, they run in the render server while the new tab is built.
        DispatchQueue.main.async { [weak self] in
            CATransaction.flush()
            self?.onSelect?(index)
        }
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
        guard !layout.widensOnHold else {
            held(recognizer)
            return
        }
        let location = recognizer.location(in: stripView)
        let position = isHorizontal ? location.x : location.y
        switch recognizer.state {
        case .began:
            guard let index = segmentIndex(nearest: position) else { return }
            let frame = segmentFrames[index]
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
        guard drag != nil || hold != nil else { return }
        drag = nil
        if hold != nil {
            endHold()
        } else {
            placeSelection(springDuration: Self.springDuration)
        }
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
        let capsule = restingCapsuleFrame.size
        return if isHorizontal {
            CGRect(x: start, y: layout.crossInset, width: length, height: capsule.height - 2 * layout.crossInset)
        } else {
            CGRect(x: layout.crossInset, y: start, width: capsule.width - 2 * layout.crossInset, height: length)
        }
    }

    private func selectionFrame(around frame: CGRect) -> CGRect {
        frame.insetBy(dx: -layout.selectionOutset.width, dy: -layout.selectionOutset.height)
    }

    private func segmentIndex(nearest position: CGFloat) -> Int? {
        segmentFrames.indices.filter(buttons.indices.contains).min { lhs, rhs in
            distance(from: position, to: segmentFrames[lhs]) < distance(from: position, to: segmentFrames[rhs])
        }
    }

    private func distance(from position: CGFloat, to frame: CGRect) -> CGFloat {
        if isHorizontal {
            max(frame.minX - position, 0, position - frame.maxX)
        } else {
            max(frame.minY - position, 0, position - frame.maxY)
        }
    }

    // MARK: Holding

    /// A standing strip that widens: the finger lifts it, widens it and carries the lens; letting go selects the
    /// tab under the lens.
    private func held(_ recognizer: LiquidLensTabRecognizer) {
        let position = recognizer.location(in: self).y
        switch recognizer.state {
        case .began:
            guard let rest = holdRest(), let index = segmentIndex(nearest: position) else { return }
            let start = holdStartOnScreen(rest: rest, pressedIndex: index)
            let now = CACurrentMediaTime()
            var press = LensTabSpring.press(at: start.press)
            press.target = 1
            hold = Hold(
                startIndex: index,
                touchStart: position,
                touch: position,
                time: now,
                lastTime: now,
                press: press,
                expand: .expand(at: start.expand),
                lens: .lens(at: start.lensCenter),
            )
            // The hold drives the capsule from what is on screen; a release still running would add to it.
            let driven: [[UIView]] = [
                [backgroundView, clipView, stripView, selectedLabelsView, restingTintView, labelsView],
                buttons,
                selectedLabels,
                titleLabels,
                selectedTitleLabels,
            ]
            for view in driven.joined() {
                view.layer.removeAllAnimations()
            }
            for label in titleLabels + selectedTitleLabels {
                label.isHidden = false
            }
            lift()
            layoutCapsule()
            placeSelection(springDuration: Self.springDuration)
            startHoldLink()
        case .changed:
            guard var hold else { return }
            hold.touch = position
            // A moving finger widens the strip at once.
            if abs(position - hold.touchStart) > Self.holdExpandDistance {
                hold.expand.target = 1
            }
            self.hold = hold
        case .ended:
            guard let hold, let rest = holdRest() else {
                cancelDrag()
                return
            }
            let index = LensTabHold.expanded(rest)
                .itemIndex(startIndex: hold.startIndex, translation: hold.touch - hold.touchStart)
            endHold()
            // The lens lowers onto the chosen tab in one move: UIKit resizes it along its lowering, and a spring to
            // the resting frame while still lifted would race that resize and bend the lens's ends to points.
            lowering?.cancel()
            lowering = nil
            isLifted = false
            if segments.indices.contains(index) {
                choose(index)
            }
            placeSelection(springDuration: Self.springDuration)
        default:
            cancelDrag()
        }
    }

    /// The resting strip a hold widens; `nil` when this strip does not widen.
    private func holdRest() -> LensTabHold.Rest? {
        guard layout.widensOnHold, let first = segmentFrames.first else { return nil }
        return LensTabHold.Rest(
            size: restingCapsuleFrame.size,
            itemCenters: segmentFrames.map(\.midY),
            lensSize: selectionFrame(around: first).size,
            hasAccessoryBelow: layout.accessory != nil,
        )
    }

    /// The strip as the running hold has it.
    private func heldStrip() -> LensTabHold? {
        guard let hold, let rest = holdRest() else { return nil }
        return LensTabHold(press: hold.press.value, expand: hold.expand.value, rest: rest)
    }

    /// The lens's frame in the held strip; `nil` without a hold.
    private func holdLensFrame() -> CGRect? {
        guard let hold, let held = heldStrip() else { return nil }
        return held.lensFrame(
            center: hold.lens.value - held.capsuleFrame.minY,
            liftedOutset: lens == nil ? 0 : LiquidLens.liftedOutset,
        )
    }

    /// A press during a release's animation starts from what is on screen, so quick taps do not jump.
    private func holdStartOnScreen(
        rest: LensTabHold.Rest,
        pressedIndex: Int,
    ) -> (press: CGFloat, expand: CGFloat, lensCenter: CGFloat) {
        var lensCenter = selectedIndex.flatMap { rest.itemCenters.indices.contains($0) ? rest.itemCenters[$0] : nil }
            ?? rest.itemCenters[pressedIndex]
        let lensView = lens?.view ?? fallbackSelectionView
        if let lensLayer = lensView.layer.presentation(), let container = lensView.superview {
            lensCenter = container.convert(lensLayer.position, to: self).y
        }
        guard let capsule = backgroundView.layer.presentation() else { return (0, 0, lensCenter) }
        // By the width, which grows all the way.
        let width = capsule.bounds.width
        let pressedWidth = LensTabHold.pressed(rest).capsuleFrame.width
        let expandedWidth = LensTabHold.expanded(rest).capsuleFrame.width
        guard width > pressedWidth else {
            return (max(0, (width - rest.size.width) / max(1, pressedWidth - rest.size.width)), 0, lensCenter)
        }
        return (1, (width - pressedWidth) / max(1, expandedWidth - pressedWidth), lensCenter)
    }

    private func startHoldLink() {
        guard holdLink == nil else { return }
        let link = CADisplayLink(
            target: LensTabHoldLinkTarget(strip: self),
            selector: #selector(LensTabHoldLinkTarget.step(_:)),
        )
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        holdLink = link
    }

    /// Lets the strip spring back to rest in Core Animation: the tab switch the release starts stalls the main
    /// thread, which a collapse stepped frame by frame would show. The caller lowers and places the lens.
    private func endHold() {
        holdLink?.invalidate()
        holdLink = nil
        hold = nil
        // The titles fade first, on their own curve, as the system's do; the spring below leaves their opacity alone.
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            // A hold that started during the fade keeps its titles.
            guard let self, hold == nil else { return }
            for label in titleLabels + selectedTitleLabels {
                label.isHidden = true
            }
        }
        for label in titleLabels + selectedTitleLabels {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = label.layer.presentation()?.opacity ?? label.layer.opacity
            fade.toValue = 0
            fade.duration = Self.holdTitleFadeDuration
            fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            label.layer.opacity = 0
            label.layer.add(fade, forKey: "fade")
        }
        CATransaction.commit()
        UIView.animate(
            springDuration: Self.springDuration,
            bounce: 0,
            initialSpringVelocity: 0,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction],
            animations: layoutCapsule,
        )
    }

    /// The titles a hold shows, sized to the widened capsule; none for a strip that does not widen.
    private func updateTitles() {
        let count = layout.widensOnHold ? segments.count : 0
        while titleLabels.count < count {
            titleLabels.append(Self.makeTitleLabel(in: labelsView))
            selectedTitleLabels.append(Self.makeTitleLabel(in: lens == nil ? labelsView : selectedLabelsView))
        }
        while titleLabels.count > count {
            titleLabels.removeLast().removeFromSuperview()
            selectedTitleLabels.removeLast().removeFromSuperview()
        }
        let width = LensTabHold.expandedWidth(forItems: count) - 2 * Self.holdTitleInset
        let height = ceil(Self.holdTitleFont.lineHeight)
        for (index, segment) in segments.enumerated() where titleLabels.indices.contains(index) {
            titleLabels[index].text = segment.title
            titleLabels[index].textColor = .label
            // Without a lens nothing shows the selected copy, so it stays empty.
            selectedTitleLabels[index].text = lens == nil ? nil : segment.title
            selectedTitleLabels[index].textColor = UIColor(Color.brand)
            for label in [titleLabels[index], selectedTitleLabels[index]] {
                label.transform = .identity
                label.bounds = CGRect(x: 0, y: 0, width: width, height: height)
            }
        }
    }
}

// MARK: - LensTabHoldLinkTarget

/// Holds the strip weakly: a display link keeps its target alive until it is invalidated.
@MainActor private final class LensTabHoldLinkTarget: NSObject {
    private weak var strip: LensTabStripView?

    init(strip: LensTabStripView) {
        self.strip = strip
    }

    @objc func step(_ link: CADisplayLink) {
        guard let strip else {
            link.invalidate()
            return
        }
        strip.stepHold()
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
        // Under a lens both states draw the same image, and a cross-dissolve of a moving tab leaves its old frame's
        // image behind as a ghost while a released hold springs back.
        guard animated, image(for: .normal) !== image(for: .selected) else {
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
