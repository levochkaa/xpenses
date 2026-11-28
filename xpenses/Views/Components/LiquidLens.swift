// LiquidLens.swift

import UIKit

// MARK: - LiquidLens

/// UIKit's liquid lens: the glass selection that `UISegmentedControl` and the system tab bar lift, carry and
/// stretch. UIKit keeps it private, so it is reached by name, the way Telegram's `LiquidLensView`
/// reaches it, and `init` fails on a system that lacks the class or one of the selectors used here; the caller
/// then draws a selection of its own.
///
/// The lens goes between two copies of the content, which share one superview: `liftedContent` below it, shown inside
/// the lens, and `content` above it, cut away under the lens. While lifted, the lens is drawn in `liftedContainer`, an
/// ancestor that does not clip, so it can grow past the control's capsule. At rest the lens shows the resting selection
/// it puts at the back of `liftedContent`, in its own shape.
///
/// Ported from Telegram 13.2's `LiquidLensView`: UIKit animates only the lens's material into and out of the lifted
/// state. The lens's hang time and size are timed here, and its position and flex (`LiquidLensFlex`) are worked out
/// ahead (`LiquidLensMotionPlan`) and played as keyframe animations. A change replans from where the current plan is,
/// and a new move keeps the lens's velocity, or the finger's after the lens followed it. The lens cuts `content` with a
/// punch-out of its own, which takes the lens's bounds and keyframes, so it stays on the glass through size changes.
@MainActor final class LiquidLens {
    /// How far a lifted lens grows past its frame on each side.
    static let liftedOutset: CGFloat = 6

    // MARK: Private

    private static let className = "_UILiquidLensView"
    private static let initializer = "initWithRestingBackground:"
    private static let setters = [
        "setLiftedContainerView:",
        "setLiftedContentView:",
        "setOverridePunchoutView:",
        "setLiftedContentMode:",
        "setStyle:",
        "setWarpsContentBelow:",
        "setLifted:animated:alongsideAnimations:completion:",
    ]

    /// `_UILiquidLensViewLargeVariantSpec` (the lens's style 1): how long a lens stays lifted at least, and the
    /// duration of its lift and unlift size spring (no bounce).
    private static let hangTime: TimeInterval = 0.22
    private static let liftSpringDuration: TimeInterval = 0.25
    /// The bounce of every move and size change the caller springs.
    private static let bounce: CGFloat = 0.15
    private static let restingFadeDuration: TimeInterval = 0.2
    /// The finger's velocity is its displacement over the immediate updates of this long before a move starts; a longer
    /// window than one touch event, because events arrive in bursts after the main thread stalls.
    private static let immediateVelocityWindow = 0.1
    private static let minImmediateVelocityInterval = 0.03
    private static let maxCarriedSpeed: CGFloat = 3000

    // MARK: Internal

    let view: UIView

    // MARK: Private

    /// Cuts `content` where the lens is. UIKit's own punch-out follows the lens layer's rect through a match-move
    /// animation, not the glass UIKit lays out inside the lens; this one gets the lens's bounds and animations.
    private let punchout = UIView()
    /// UIKit puts its punch-out next to the lens's `overridePunchoutView`: a view in this hidden one, where it cuts
    /// nothing.
    private let uikitPunchoutSink = UIView()
    private let restingBackground = LiquidLensRestingBackground()

    /// What the caller asked for; no frame while the lens is hidden.
    private var frame: CGRect?
    private var isLifted = false
    /// Whether UIKit's lens is lifted: after an unlift is asked for it stays lifted for the rest of its hang time.
    private var isLensLifted = false
    private var liftTime: CFTimeInterval = 0
    private var unlift: Task<Void, Never>?
    private var pendingUnliftSpring: TimeInterval?
    private var isFlexActive = false
    /// Whether the lens flexes itself: only once UIKit's flex is switched off, so that two flexes never stack.
    private var flexesItself = false
    /// Waits out the rest of the hang time before an unlift.
    private let sleep: (TimeInterval) async throws -> Void
    private var segment: LiquidLensPositionSegment?
    private var plan: LiquidLensMotionPlan?
    /// The lens's recent immediate positions (the finger's), newest last.
    private var immediatePositions = [(time: Double, position: CGPoint)]()

    /// `-[_UILiquidLensView _lifted]`; `nil` when the lens has no such method.
    private var isUIKitLensLifted: Bool? {
        let selector = NSSelectorFromString("_lifted")
        guard view.responds(to: selector) else { return nil }
        typealias Get = @convention(c) (AnyObject, Selector) -> Bool
        return unsafeBitCast(view.method(for: selector), to: Get.self)(view, selector)
    }

    // MARK: Internal

    init?(
        liftedContainer: UIView,
        liftedContent: UIView,
        content: UIView,
        sleep: @escaping (TimeInterval) async throws -> Void = { try await Task.sleep(for: .seconds($0)) },
    ) {
        guard let container = liftedContent.superview,
              content.superview === container,
              let lensClass = NSClassFromString(Self.className) as? UIView.Type,
              (Self.setters + [Self.initializer])
                .allSatisfy({ lensClass.instancesRespond(to: NSSelectorFromString($0)) }),
              let view = Self.make(lensClass)
        else { return nil }
        self.view = view
        self.sleep = sleep
        view.isUserInteractionEnabled = false
        view.layer.zPosition = 10
        container.insertSubview(view, aboveSubview: liftedContent)

        restingBackground.isUserInteractionEnabled = false
        restingBackground.frame = liftedContent.bounds
        restingBackground.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        liftedContent.insertSubview(restingBackground, at: 0)

        punchout.isUserInteractionEnabled = false
        punchout.backgroundColor = .black
        punchout.layer.compositingFilter = "destOut"
        container.insertSubview(punchout, aboveSubview: content)
        let uikitPunchout = UIView()
        uikitPunchoutSink.isHidden = true
        uikitPunchoutSink.isUserInteractionEnabled = false
        uikitPunchoutSink.addSubview(uikitPunchout)
        container.addSubview(uikitPunchoutSink)

        send("setLiftedContainerView:", liftedContainer)
        send("setLiftedContentView:", liftedContent)
        send("setOverridePunchoutView:", uikitPunchout)
        send("setLiftedContentMode:", 1)
        send("setStyle:", 1)
        send("setWarpsContentBelow:", true)
        // The flex is `LiquidLensFlex`, planned with the position. UIKit's, which guesses the lens's motion by sampling
        // it, stays attached (the lens activates and deactivates it as it lifts) with nothing to flex from.
        if view.responds(to: NSSelectorFromString("flexInteraction")),
           let flex = view.value(forKey: "flexInteraction") as? NSObject,
           flex.responds(to: NSSelectorFromString("setPreferredFlexSources:"))
        {
            flex.setValue(0 as NSNumber, forKey: "preferredFlexSources")
            self.flexesItself = true
        }
        view.alpha = 0
        punchout.alpha = 0
    }

    /// `alloc` hands over an object that `init` consumes, and `init` returns one that is ours.
    private static func make(_ lensClass: UIView.Type) -> UIView? {
        typealias Initialize = @convention(c) (AnyObject, Selector, UIView) -> Unmanaged<UIView>?
        guard let allocated = (lensClass as AnyObject).perform(NSSelectorFromString("alloc"))?.takeUnretainedValue()
        else { return nil }
        let selector = NSSelectorFromString(initializer)
        let initialize = unsafeBitCast(lensClass.instanceMethod(for: selector), to: Initialize.self)
        return initialize(allocated, selector, UIView())?.takeRetainedValue()
    }

    /// A keyframe a frame apart from `beginTime`, in the layer's time.
    private static func keyframes(
        _ keyPath: String,
        values: [Any],
        times: [Double],
        duration: Double,
        beginTime: CFTimeInterval,
    ) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: keyPath)
        animation.values = values
        animation.keyTimes = times.map { NSNumber(value: min(1, max(0, $0 / duration))) }
        animation.calculationMode = .linear
        animation.duration = duration
        animation.beginTime = beginTime
        animation.fillMode = .both
        animation.isRemovedOnCompletion = true
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 120, preferred: 120)
        return animation
    }

    /// Puts the lens over `frame`, or hides it for `nil`. With a `springDuration` the lens springs there from where it
    /// is
    /// on screen, keeping its velocity; without one it jumps, as a lens that follows a finger does. A lens that is
    /// asked
    /// to lower stays lifted for the rest of its hang time.
    func place(_ frame: CGRect?, isLifted: Bool, springDuration: TimeInterval?) {
        guard let frame else {
            guard self.frame != nil else { return }
            self.frame = nil
            animate(springDuration) {
                self.view.alpha = 0
                self.punchout.alpha = 0
            }
            return
        }
        let wasHidden = self.frame == nil
        guard wasHidden || isLifted != self.isLifted || frame != self.frame else { return }
        let isRelifted = isLifted && !self.isLifted
        self.frame = frame
        self.isLifted = isLifted
        guard wasHidden else {
            update(springDuration: springDuration, isRelifted: isRelifted)
            return
        }
        // A lens that shows up appears where it is asked to.
        update(springDuration: nil, isRelifted: isRelifted)
        animate(springDuration) {
            self.view.alpha = 1
            self.punchout.alpha = 1
        }
    }

    func updateAppearance(isDark: Bool) {
        restingBackground.update(isDark: isDark)
    }

    /// `isRelifted`: lifted after an unlift was asked for, as by a tap while the last one's hang time runs.
    private func update(springDuration: TimeInterval?, isRelifted: Bool) {
        if isLifted {
            cancelUnlift()
            if !isLensLifted {
                setLensLifted(true, springDuration: springDuration)
                return
            }
            // The tap carries the lens across the strip again, so its hang time starts over; else the lens would
            // lower mid-move. A drag's updates keep the lens lifted without restarting it.
            if isRelifted { liftTime = CACurrentMediaTime() }
        } else if isLensLifted {
            // UIKit keeps a lens lifted for at least its hang time, so that a tap shows the lift. It is timed here
            // instead of by UIKit's own unlift timer, which would also hold back the lens's frame until it fires.
            let remaining = liftTime + Self.hangTime - CACurrentMediaTime()
            if let springDuration, remaining > 0 {
                scheduleUnlift(after: remaining, springDuration: springDuration)
            } else {
                cancelUnlift()
                setLensLifted(false, springDuration: springDuration)
                return
            }
        }
        move(springDuration: springDuration)
    }

    /// UIKit animates the lens's material into and out of the lifted state; its size and position are animated here,
    /// with UIKit's lift spring for the size. UIKit's `alongsideAnimations` would run them inside its own spring, or,
    /// for an unlift within the hang time, only once its timer fires.
    private func setLensLifted(_ isLifted: Bool, springDuration: TimeInterval?) {
        let isAnimated = springDuration != nil
        isLensLifted = isLifted
        var resetsMotion = false
        if isLifted {
            liftTime = CACurrentMediaTime()
            if flexesItself, !isFlexActive {
                isFlexActive = true
                resetsMotion = true
            }
        }
        let completion: @convention(block) () -> Void = { [weak self] in
            // UIKit deactivates the lens's flex when the unlift completes.
            guard let self, !isLensLifted else { return }
            setFlexActive(false)
        }
        if isUIKitLensLifted != isLifted {
            typealias SetLifted = @convention(c) (
                AnyObject,
                Selector,
                Bool,
                Bool,
                @escaping @convention(block) () -> Void,
                (@convention(block) () -> Void)?,
            ) -> Void
            let selector = NSSelectorFromString("setLifted:animated:alongsideAnimations:completion:")
            let setLifted = unsafeBitCast(view.method(for: selector), to: SetLifted.self)
            // The size and position are animated here, but UIKit gets a block as UIKit's own callers pass: whether
            // every version accepts none is not known.
            setLifted(view, selector, isLifted, isAnimated, {}, completion)
        } else {
            // Already in that state (UIKit lowers a lens that leaves its window); UIKit would not call the completion.
            completion()
        }

        let bounds = lensBounds(isLifted: isLifted)
        if isAnimated {
            // Inside a view animation the lens lays its glass out along with its bounds.
            UIView.animate(
                springDuration: Self.liftSpringDuration,
                bounce: 0,
                initialSpringVelocity: 0,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction],
            ) {
                self.setLensBounds(bounds)
            }
        } else {
            setLensBounds(bounds)
        }
        let resetsFlex = !isAnimated && !isLifted
        if resetsFlex { isFlexActive = false }
        // The flex depends on the lens's size, so it is planned again also when the lens stays where it is.
        setPosition(springDuration: springDuration, replans: true, resetsMotion: resetsMotion, resetsFlex: resetsFlex)
        updateRestingBackground(isAnimated: isAnimated)
    }

    private func scheduleUnlift(after delay: TimeInterval, springDuration: TimeInterval) {
        pendingUnliftSpring = springDuration
        guard unlift == nil else { return }
        unlift = Task { @MainActor [weak self] in
            // A frame later than the hang time, so that UIKit, which measures it from its own lift, lowers at once.
            guard let sleep = self?.sleep else { return }
            try? await sleep(delay + 1.0 / 120.0)
            guard let self, !Task.isCancelled else { return }
            unlift = nil
            let springDuration = pendingUnliftSpring
            pendingUnliftSpring = nil
            guard frame != nil, !isLifted, isLensLifted else { return }
            setLensLifted(false, springDuration: springDuration)
        }
    }

    private func cancelUnlift() {
        unlift?.cancel()
        unlift = nil
        pendingUnliftSpring = nil
    }

    private func move(springDuration: TimeInterval?) {
        let bounds = lensBounds(isLifted: isLensLifted)
        let previous = view.bounds
        if previous != bounds {
            // The lens lays its glass out inside this animation, so the lens, its glass and the punch-out change size
            // together, centred on the lens's path.
            animate(springDuration) { self.setLensBounds(bounds) }
        }
        setPosition(springDuration: springDuration, replans: previous != bounds)
    }

    private func lensBounds(isLifted: Bool) -> CGRect {
        guard let frame else { return view.bounds }
        let outset = isLifted ? Self.liftedOutset : 0
        return CGRect(origin: .zero, size: frame.insetBy(dx: -outset, dy: -outset).size)
    }

    /// The lens's size, and the punch-out's with it: inside a view animation, both animate along with the glass that
    /// UIKit lays out inside the lens.
    private func setLensBounds(_ bounds: CGRect) {
        view.bounds = bounds
        punchout.bounds = bounds
        punchout.layer.cornerRadius = min(bounds.width, bounds.height) / 2
    }

    /// Moves the lens's glass to the frame's centre from where it is now, along the spring
    /// `UIView.animate(springDuration:bounce:)` draws, and plans the flex of that move. An interrupted move continues
    /// from
    /// its current position with its velocity, and the flex from its current state.
    private func setPosition(
        springDuration: TimeInterval?,
        replans: Bool,
        resetsMotion: Bool = false,
        resetsFlex: Bool = false,
    ) {
        guard let frame else { return }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let now = CACurrentMediaTime()
        var moves = false
        if segment?.to != center {
            let current = segment?.position(at: now) ?? view.center
            if let springDuration, current != center {
                let curve = LiquidLensSpringCurve(springDuration: springDuration, bounce: Self.bounce)
                segment = LiquidLensPositionSegment(
                    from: current,
                    to: center,
                    startTime: now,
                    duration: curve.duration,
                    progress: curve.progress,
                    initialVelocity: velocity(at: now),
                )
                immediatePositions.removeAll()
                UIView.performWithoutAnimation {
                    self.view.center = center
                    self.punchout.center = center
                }
            } else {
                segment = .resting(at: center, time: now)
                immediatePositions.append((now, center))
                immediatePositions.removeAll { now - $0.time > Self.immediateVelocityWindow }
                // Inside a view animation, as when the strip makes room for the + button, the lens moves with it.
                view.center = center
                punchout.center = center
            }
            moves = true
        }
        if moves || replans {
            replan(now: now, resetsMotion: resetsMotion, resetsFlex: resetsFlex)
        }
    }

    /// How fast the lens moves at `time`: along its current move, or, right after it followed the finger, as fast as
    /// the finger moved it. A new move starts with this velocity.
    private func velocity(at time: Double) -> CGPoint {
        var velocity = CGPoint.zero
        if let segment, time < segment.endTime {
            velocity = segment.velocity(at: time)
        } else {
            let recent = immediatePositions.filter { time - $0.time <= Self.immediateVelocityWindow }
            if recent.count > 1, let first = recent.first, let last = recent.last,
               time - last.time <= Self.immediateVelocityWindow / 2
            {
                // Over at least a few frames, so that a lone jump (a relayout) or a burst of events is not a speed.
                let interval = CGFloat(max(last.time - first.time, Self.minImmediateVelocityInterval))
                velocity = CGPoint(
                    x: (last.position.x - first.position.x) / interval,
                    y: (last.position.y - first.position.y) / interval,
                )
            }
        }
        let speed = hypot(velocity.x, velocity.y)
        guard speed > Self.maxCarriedSpeed else { return velocity }
        return CGPoint(x: velocity.x * Self.maxCarriedSpeed / speed, y: velocity.y * Self.maxCarriedSpeed / speed)
    }

    /// The flex follows the lens from its lift until its unlift completes, and then settles back.
    private func setFlexActive(_ isActive: Bool) {
        guard isFlexActive != isActive else { return }
        isFlexActive = isActive
        replan(now: CACurrentMediaTime(), resetsMotion: isActive)
    }

    private func replan(now: Double, resetsMotion: Bool = false, resetsFlex: Bool = false) {
        let segment = segment ?? .resting(at: view.center, time: now)
        var start = plan?.state(at: now) ?? LiquidLensMotionState(time: now)
        start.time = now
        if resetsMotion { start.motion = LiquidLensMotion() }
        if resetsFlex { start.animator.reset() }
        let plan = LiquidLensMotionPlan(
            start: start,
            segment: segment,
            isFlexActive: isFlexActive,
            size: view.bounds.size,
        )
        self.plan = plan
        let positions = plan.positionKeyframes
        // The punch-out moves and flexes with the lens.
        for layer in [view.layer, punchout.layer] {
            let beginTime = layer.convertTime(plan.startTime, from: nil)
            if positions.count > 1, let duration = positions.last?.time, duration > 0 {
                let animation = Self.keyframes(
                    "position",
                    values: positions.map { NSValue(cgPoint: $0.position) },
                    times: positions.map(\.time),
                    duration: duration,
                    beginTime: beginTime,
                )
                layer.add(animation, forKey: "liquidLensPosition")
            } else {
                layer.removeAnimation(forKey: "liquidLensPosition")
            }
            if plan.hasFlex, plan.endTime > plan.startTime {
                let animation = Self.keyframes(
                    "transform",
                    values: plan.states.map { NSValue(caTransform3D: $0.animator.flex.transform) },
                    times: plan.states.map { $0.time - plan.startTime },
                    duration: plan.endTime - plan.startTime,
                    beginTime: beginTime,
                )
                layer.add(animation, forKey: "liquidLensFlex")
            } else {
                layer.removeAnimation(forKey: "liquidLensFlex")
            }
        }
    }

    /// The resting selection shows while the lens rests: hidden while it is lifted, which lasts until it actually
    /// lowers, after its hang time.
    private func updateRestingBackground(isAnimated: Bool) {
        let alpha: CGFloat = isLensLifted ? 0 : 1
        guard restingBackground.alpha != alpha else { return }
        guard isAnimated else {
            restingBackground.alpha = alpha
            return
        }
        UIView.animate(
            withDuration: Self.restingFadeDuration,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction],
        ) {
            self.restingBackground.alpha = alpha
        }
    }

    private func animate(_ springDuration: TimeInterval?, _ changes: @escaping () -> Void) {
        guard let springDuration else {
            changes()
            return
        }
        UIView.animate(
            springDuration: springDuration,
            bounce: Self.bounce,
            initialSpringVelocity: 0,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction],
            animations: changes,
        )
    }

    private func send(_ name: String, _ object: AnyObject) {
        typealias Set = @convention(c) (AnyObject, Selector, AnyObject) -> Void
        let selector = NSSelectorFromString(name)
        unsafeBitCast(view.method(for: selector), to: Set.self)(view, selector, object)
    }

    private func send(_ name: String, _ value: Int) {
        typealias Set = @convention(c) (AnyObject, Selector, Int) -> Void
        let selector = NSSelectorFromString(name)
        unsafeBitCast(view.method(for: selector), to: Set.self)(view, selector, value)
    }

    private func send(_ name: String, _ value: Bool) {
        typealias Set = @convention(c) (AnyObject, Selector, Bool) -> Void
        let selector = NSSelectorFromString(name)
        unsafeBitCast(view.method(for: selector), to: Set.self)(view, selector, value)
    }
}

// MARK: - LiquidLensRestingBackground

/// The lens's resting selection, as UIKit's `_UITabSelectionView` draws it on iOS 27 (its `updateBackground` when the
/// platform metrics give no selection color, as the glass tab bar's do): the backdrop captured at a quarter of the
/// resolution, in a backdrop group of its own, blurred by 2 with normalized edges, then through a color matrix. Ported
/// from Telegram 13.2. Without Core Animation's filters a plain tint stands in.
private final class LiquidLensRestingBackground: UIVisualEffectView {
    private var isDark: Bool?

    init() {
        super.init(effect: UIBlurEffect(style: .light))
        for subview in subviews where String(describing: type(of: subview)).contains("VisualEffectSubview") {
            subview.isHidden = true
        }
        clipsToBounds = true
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// `_ColorMatrix.YCC(black:white:saturation:hue:).colorMatrix` (DesignLibrary), as `currentColorMatrixValue` builds
    /// it: light YCC(-0.2, 0.93, 1.2, 0), dark YCC(-0.07, 0.8, 1.2, 0), computed by Telegram in the iOS 27 simulator.
    private static func colorMatrix(isDark: Bool) -> [Float32] {
        if isDark {
            [
                1.1298, -0.2361, -0.0237, 0, -0.07,
                -0.0701, 0.964, -0.0238, 0, -0.07,
                -0.0702, -0.236, 1.1762, 0, -0.07,
                0, 0, 0, 1, 0,
            ]
        } else {
            [
                1.1851, -0.0502, -0.005, 0, -0.2,
                -0.0149, 1.1499, -0.0051, 0, -0.2,
                -0.0149, -0.05, 1.1949, 0, -0.2,
                0, 0, 0, 1, 0,
            ]
        }
    }

    private static func filter(_ name: String) -> NSObject? {
        let selector = NSSelectorFromString("filterWithName:")
        guard let filterClass = NSClassFromString("CAFilter") as? NSObject.Type, filterClass.responds(to: selector)
        else { return nil }
        return filterClass.perform(selector, with: name)?.takeUnretainedValue() as? NSObject
    }

    func update(isDark: Bool) {
        guard self.isDark != isDark else { return }
        self.isDark = isDark
        guard let backdrop = layer.sublayers?.first, backdrop.filters != nil,
              let blur = Self.filter("gaussianBlur"),
              let colorMatrix = Self.filter("colorMatrix")
        else {
            effect = nil
            backgroundColor = UIColor(white: isDark ? 1 : 0, alpha: 0.08)
            return
        }
        backdrop.backgroundColor = nil
        backdrop.isOpaque = false
        blur.setValue(2 as NSNumber, forKey: "inputRadius")
        blur.setValue(true as NSNumber, forKey: "inputNormalizeEdges")
        var matrix = Self.colorMatrix(isDark: isDark)
        colorMatrix.setValue(
            NSValue(bytes: &matrix, objCType: "{CAColorMatrix=ffffffffffffffffffff}"),
            forKey: "inputColorMatrix",
        )
        backdrop.filters = [blur, colorMatrix]
        backdrop.setValue(0.25 as NSNumber, forKey: "scale")
        backdrop.setValue(
            "LiquidLensRestingBackground-\(UInt(bitPattern: ObjectIdentifier(self)))",
            forKey: "groupName",
        )
    }
}

// MARK: - LiquidLensTabRecognizer

/// Telegram's TabSelectionRecognizer: begins as soon as a finger touches a lens's tabs, so the lens lifts and comes
/// to the finger before it moves, where a long press would wait out its duration and a pan would wait for movement.
/// Beginning, it cancels the tabs' own touches, so a tap selects through it too.
final class LiquidLensTabRecognizer: UIGestureRecognizer {
    /// Where the finger touched down, in the window.
    private var initialLocation: CGPoint?

    /// How far the finger has moved since it touched down.
    var translation: CGPoint {
        guard let initialLocation else { return .zero }
        let location = location(in: nil)
        return CGPoint(x: location.x - initialLocation.x, y: location.y - initialLocation.y)
    }

    override init(target: Any?, action: Selector?) {
        super.init(target: target, action: action)
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func reset() {
        super.reset()
        initialLocation = nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        if initialLocation == nil { initialLocation = touches.first?.location(in: nil) }
        state = state == .possible ? .began : .changed
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        state = .changed
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        state = .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        state = .cancelled
    }
}
