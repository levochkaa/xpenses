// LiquidLensTests.swift

import CoreGraphics
import Foundation
import QuartzCore
import Testing
import UIKit
@testable import xpenses

// MARK: - LiquidLensFlexTests

/// Ported from Telegram 13.2's `LiquidLensFlexTests`.
struct LiquidLensFlexTests {
    private let size = CGSize(width: 95, height: 70)

    /// What UIKit's `-[_UIFlexInteraction updateFlex]` computed for the iOS 27 tab bar's lifted lens (95 x 70), read
    /// from its registers in the iOS 27.0 simulator: (acceleration, velocity) -> (scaleX, scaleY, driftX).
    @Test func targetMatchesUIKit() {
        let cases: [(acceleration: CGFloat, velocity: CGFloat, scaleX: CGFloat, scaleY: CGFloat, driftX: CGFloat)] = [
            (3255.3728, 108.5124, 1.1746, 0.7097, -8.2954),
            (1612.8375, 53.7612, 1.0968, 0.8387, -4.5966),
            (223.9126, 7.4638, 1.0134, 0.9776, -0.6382),
            (10.1147, -1.1239, 1.0006, 0.9990, 0.0288),
        ]
        for item in cases {
            let flex = LiquidLensFlex.target(
                size: size,
                velocity: CGPoint(x: item.velocity, y: 0),
                acceleration: CGPoint(x: item.acceleration, y: 0),
            )
            #expect(abs(flex.scaleX - item.scaleX) < 0.0001)
            #expect(abs(flex.scaleY - item.scaleY) < 0.0001)
            #expect(abs(flex.driftX - item.driftX) < 0.0001)
            #expect(flex.driftY == 0)
        }
    }

    /// `_UIVelocityIntegrator`, set up as `_UIFlexInteraction` sets it up, on the same 120 Hz samples of a critically
    /// damped move of 68 points, in the iOS 27.0 simulator: (position, velocity, acceleration) per sample.
    @Test func motionMatchesUIKitIntegrator() {
        let reference: [(position: CGFloat, velocity: CGFloat, acceleration: CGFloat)] = [
            (200.0000, 0.0000, 0.0000),
            (200.6926, 24.9359, 2992.4269),
            (202.5117, 42.3350, 2721.0173),
            (205.1299, 75.3302, 3092.5849),
            (208.2893, 118.8413, 3731.2723),
            (211.7884, 167.2476, 4354.3774),
            (215.4712, 215.6975, 4792.3306),
            (219.2187, 260.4995, 4967.5702),
            (222.9413, 299.2000, 4870.4040),
            (226.5734, 330.4728, 4535.1506),
            (230.0679, 353.7957, 4014.2633),
            (233.3926, 369.2763, 3367.2399),
            (236.5271, 377.4909, 2652.8063),
            (239.4598, 379.2167, 1919.0930),
            (242.1862, 375.3655, 1204.7339),
            (244.7068, 366.9282, 539.5581),
        ]
        var motion = LiquidLensMotion()
        for (index, item) in reference.enumerated() {
            motion.add(position: CGPoint(x: item.position, y: 30), timestamp: 1000 + Double(index) / 120)
            #expect(abs(motion.velocity.x - item.velocity) < 0.1)
            #expect(abs(motion.acceleration.x - item.acceleration) < 5)
            #expect(motion.velocity.y == 0)
        }
    }

    /// The same move to the left and to the right flexes the same, mirrored: equal scales, opposite drifts.
    @Test func movesInOppositeDirectionsAreMirrored() {
        for axis in 0..<2 {
            var forward = Run(size: size)
            var backward = Run(size: size)
            for frame in 0..<90 {
                let time = Double(frame) / 120
                let offset = 68 * CGFloat(1 - exp(-time * 18) * (1 + time * 18))
                let forwardPosition = axis == 0 ? CGPoint(x: 180 + offset, y: 31) : CGPoint(x: 31, y: 180 + offset)
                let backwardPosition = axis == 0 ? CGPoint(x: 180 - offset, y: 31) : CGPoint(x: 31, y: 180 - offset)
                forward.add(position: forwardPosition, timestamp: 1000 + time, isActive: frame < 60)
                backward.add(position: backwardPosition, timestamp: 1000 + time, isActive: frame < 60)

                let a = forward.animator.flex
                let b = backward.animator.flex
                #expect(abs(a.scaleX - b.scaleX) < 0.000001)
                #expect(abs(a.scaleY - b.scaleY) < 0.000001)
                #expect(abs(a.driftX + b.driftX) < 0.000001)
                #expect(abs(a.driftY + b.driftY) < 0.000001)
            }
            #expect(forward.peakStretch > 1.05)
        }
    }

    /// Speeding up stretches the lens along its path with the trailing edge lagging: the drift points backwards.
    @Test func speedingUpStretchesBehindTheLens() {
        let right = LiquidLensFlex.target(
            size: size,
            velocity: CGPoint(x: 400, y: 0),
            acceleration: CGPoint(x: 3000, y: 0),
        )
        #expect(right.scaleX > 1)
        #expect(right.scaleY < 1)
        #expect(right.driftX < 0)

        let left = LiquidLensFlex.target(
            size: size,
            velocity: CGPoint(x: -400, y: 0),
            acceleration: CGPoint(x: 3000, y: 0),
        )
        #expect(left.scaleX == right.scaleX)
        #expect(left.scaleY == right.scaleY)
        #expect(left.driftX == -right.driftX)
    }

    /// UIKit takes the drift's direction from the sign of the velocity, so a velocity of +0 drifted one way and -0 the
    /// other; without a velocity there is no drift.
    @Test func noVelocityNoDrift() {
        let flex = LiquidLensFlex.target(size: size, velocity: .zero, acceleration: CGPoint(x: -2000, y: 0))
        #expect(flex.scaleX < 1)
        #expect(flex.driftX == 0)
    }

    @Test func settlesBackToIdentity() {
        var animator = LiquidLensFlexAnimator()
        let target = LiquidLensFlex.target(
            size: size,
            velocity: CGPoint(x: 400, y: 0),
            acceleration: CGPoint(x: 3000, y: 0),
        )
        for _ in 0..<30 {
            animator.step(toward: target, size: size, isTracking: true, deltaTime: 1.0 / 120)
        }
        #expect(!animator.isSettled)
        for _ in 0..<360 {
            animator.step(toward: .identity, size: size, isTracking: false, deltaTime: 1.0 / 120)
        }
        #expect(animator.isSettled)
    }
}

// MARK: - LiquidLensMotionPlanTests

/// Ported from Telegram 13.2's `LiquidLensMotionPlanTests`, on the spring curve the strip moves the lens along instead
/// of Display's bezier.
struct LiquidLensMotionPlanTests {
    private let size = CGSize(width: 95, height: 70)
    private let spring = LiquidLensSpringCurve(springDuration: 0.4, bounce: 0.15)

    @Test func plannedMovesInOppositeDirectionsAreMirrored() {
        let start = LiquidLensMotionState(time: 100)
        let right = LiquidLensMotionPlan(
            start: start,
            segment: LiquidLensPositionSegment(
                from: CGPoint(x: 180, y: 31),
                to: CGPoint(x: 248.25, y: 31),
                startTime: 100,
                duration: 0.4,
                progress: smoothStep,
            ),
            isFlexActive: true,
            size: size,
        )
        let left = LiquidLensMotionPlan(
            start: start,
            segment: LiquidLensPositionSegment(
                from: CGPoint(x: 248.25, y: 31),
                to: CGPoint(x: 180, y: 31),
                startTime: 100,
                duration: 0.4,
                progress: smoothStep,
            ),
            isFlexActive: true,
            size: size,
        )
        #expect(right.states.count == left.states.count)
        var peak: CGFloat = 1
        for (a, b) in zip(right.states, left.states) {
            #expect(abs(a.animator.flex.scaleX - b.animator.flex.scaleX) < 0.000001)
            #expect(abs(a.animator.flex.scaleY - b.animator.flex.scaleY) < 0.000001)
            #expect(abs(a.animator.flex.driftX + b.animator.flex.driftX) < 0.000001)
            peak = max(peak, a.animator.flex.scaleX)
        }
        #expect(peak > 1.03)
    }

    @Test func planEndsAtRest() {
        let plan = LiquidLensMotionPlan(
            start: LiquidLensMotionState(time: 0),
            segment: LiquidLensPositionSegment(
                from: .zero,
                to: CGPoint(x: 100, y: 0),
                startTime: 0,
                duration: 0.4,
                progress: smoothStep,
            ),
            isFlexActive: true,
            size: size,
        )
        #expect(plan.endTime > 0.4)
        #expect(plan.endTime < LiquidLensMotionPlan.maxDuration)
        let last = plan.states[plan.states.count - 1].animator.flex
        #expect(abs(last.scaleX - 1) < 0.001)
        #expect(abs(last.scaleY - 1) < 0.001)
        #expect(abs(last.driftX) < 0.02)
    }

    /// A move replaced in the middle, between two frames, carries on from the flex where it is.
    @Test func interruptedPlanContinuesFromItsState() {
        let first = LiquidLensMotionPlan(
            start: LiquidLensMotionState(time: 0),
            segment: LiquidLensPositionSegment(
                from: .zero,
                to: CGPoint(x: 140, y: 0),
                startTime: 0,
                duration: 0.4,
                progress: smoothStep,
            ),
            isFlexActive: true,
            size: size,
        )
        let interruptionTime = 0.137
        let state = first.state(at: interruptionTime)
        #expect(state.time == interruptionTime)
        let position = first.segment.position(at: interruptionTime)
        let second = LiquidLensMotionPlan(
            start: state,
            segment: LiquidLensPositionSegment(
                from: position,
                to: CGPoint(x: -70, y: 0),
                startTime: interruptionTime,
                duration: 0.4,
                progress: smoothStep,
            ),
            isFlexActive: true,
            size: size,
        )

        #expect(second.states[0].animator.flex == state.animator.flex)
        #expect(state.animator.flex.scaleX > 1.01)
        // One frame later the flex has moved by about as much as a frame moves it, not jumped.
        let before = first.state(at: interruptionTime - LiquidLensMotionPlan.frameDuration).animator.flex
        let change = abs(second.states[1].animator.flex.scaleX - second.states[0].animator.flex.scaleX)
        let previousChange = abs(state.animator.flex.scaleX - before.scaleX)
        #expect(change < max(0.01, previousChange * 3))
        #expect(abs((second.positionKeyframes.first?.position.x ?? 0) - position.x) < 0.0001)
    }

    @Test func positionKeyframesFollowTheSegment() {
        let segment = LiquidLensPositionSegment(
            from: CGPoint(x: 10, y: 5),
            to: CGPoint(x: 90, y: 5),
            startTime: 2,
            duration: 0.4,
            progress: smoothStep,
        )
        let plan = LiquidLensMotionPlan(
            start: LiquidLensMotionState(time: 2),
            segment: segment,
            isFlexActive: false,
            size: size,
        )
        let keyframes = plan.positionKeyframes
        #expect(keyframes.count == 49)
        #expect(keyframes.first?.time == 0)
        #expect(abs((keyframes.last?.time ?? 0) - 0.4) < 0.000001)
        #expect(keyframes.first?.position == CGPoint(x: 10, y: 5))
        #expect(keyframes.last?.position == CGPoint(x: 90, y: 5))
        // An inactive flex at rest is not animated, whatever the lens does.
        #expect(plan.states.count == 1)
        #expect(!plan.hasFlex)
    }

    /// The curve is the step response of the spring UIKit makes for `UIView.animate(springDuration: 0.4, bounce:
    /// 0.15)`: it starts at rest, overshoots a little and has settled at the end.
    @Test func springCurveIsUIKitsSpring() {
        let uikit = CASpringAnimation(perceptualDuration: 0.4, bounce: 0.15)
        #expect(abs(spring.duration - uikit.settlingDuration) < 0.000001)
        #expect(spring.progress(0) == 0)
        #expect(spring.progress(1) == 1)
        #expect(spring.progress(0.001) < 0.001)
        #expect(abs(spring.progress(0.999) - 1) < 0.002)
        let peak = stride(from: 0.0, through: 1.0, by: 0.01).map(spring.progress).max() ?? 0
        #expect(peak > 1.001)
        #expect(peak < 1.05)
        let flat = LiquidLensSpringCurve(springDuration: 0.25, bounce: 0)
        let samples = stride(from: 0.0, through: 1.0, by: 0.01).map(flat.progress)
        #expect(zip(samples, samples.dropFirst()).allSatisfy { $0 <= $1 })
    }

    /// A move that interrupts another starts with its velocity and still ends where and when the curve does.
    @Test func retargetCarriesVelocity() {
        let first = LiquidLensPositionSegment(
            from: .zero,
            to: CGPoint(x: 140, y: 0),
            startTime: 0,
            duration: spring.duration,
            progress: spring.progress,
        )
        let time = 0.08
        let velocity = first.velocity(at: time)
        #expect(velocity.x > 300)

        let second = LiquidLensPositionSegment(
            from: first.position(at: time),
            to: CGPoint(x: -70, y: 0),
            startTime: time,
            duration: spring.duration,
            progress: spring.progress,
            initialVelocity: velocity,
        )
        #expect(abs(second.position(at: time).x - first.position(at: time).x) < 0.0001)
        #expect(abs(second.velocity(at: time).x - velocity.x) < abs(velocity.x) * 0.01)
        #expect(abs(second.velocity(at: time).y) < 0.0001)
        // It keeps going right for a moment before it turns back.
        #expect(second.position(at: time + 0.02).x > second.position(at: time).x)
        #expect(abs(second.position(at: second.endTime - 0.000001).x + 70) < 0.01)
        #expect(second.position(at: second.endTime).x == -70)
        #expect(abs(second.velocity(at: second.endTime - 0.001).x) < 0.5)

        let still = LiquidLensPositionSegment(
            from: first.position(at: time),
            to: CGPoint(x: -70, y: 0),
            startTime: time,
            duration: spring.duration,
            progress: spring.progress,
        )
        #expect(still.position(at: time + 0.02).x < still.position(at: time).x)
    }

    @Test func carriedVelocityIsMirrored() {
        let right = LiquidLensPositionSegment(
            from: CGPoint(x: 200, y: 31),
            to: CGPoint(x: 260, y: 31),
            startTime: 1,
            duration: spring.duration,
            progress: spring.progress,
            initialVelocity: CGPoint(x: -500, y: 0),
        )
        let left = LiquidLensPositionSegment(
            from: CGPoint(x: 200, y: 31),
            to: CGPoint(x: 140, y: 31),
            startTime: 1,
            duration: spring.duration,
            progress: spring.progress,
            initialVelocity: CGPoint(x: 500, y: 0),
        )
        for frame in 0...48 {
            let time = 1 + Double(frame) / 120
            #expect(abs((right.position(at: time).x - 200) - (200 - left.position(at: time).x)) < 0.0001)
        }
    }

    @Test func restingInactivePlanIsEmpty() {
        let plan = LiquidLensMotionPlan(
            start: LiquidLensMotionState(time: 5),
            segment: .resting(at: CGPoint(x: 1, y: 2), time: 5),
            isFlexActive: false,
            size: size,
        )
        #expect(plan.states.count == 1)
        #expect(!plan.hasFlex)
        #expect(plan.positionKeyframes.isEmpty)
    }

    private func smoothStep(_ t: Double) -> CGFloat {
        let t = CGFloat(min(1, max(0, t)))
        return t * t * (3 - 2 * t)
    }
}

// MARK: - LiquidLensPunchoutTests

/// The punch-out that cuts the plain tabs where the lens is (so that what lies under the glass shows only as the lens's
/// lifted content) must cover exactly the glass. UIKit's own punch-out follows the lens layer's rect, which a size
/// change
/// snapped while the glass inside kept animating. Ported from Telegram 13.2's `LiquidLensPunchoutTests`.
@MainActor struct LiquidLensPunchoutTests {
    @MainActor private struct Strip {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 364, height: 34))
        let liftedContent = UIView(frame: CGRect(x: 0, y: 0, width: 364, height: 34))
        let content = UIView(frame: CGRect(x: 0, y: 0, width: 364, height: 34))
        let liftedContainer = UIView(frame: CGRect(x: -100, y: -100, width: 564, height: 234))
        let lens: LiquidLens

        var punchouts: [UIView] {
            container.subviews.filter { ($0.layer.compositingFilter as? String) == "destOut" && !$0.isHidden }
        }

        init() throws {
            liftedContainer.addSubview(container)
            container.addSubview(liftedContent)
            container.addSubview(content)
            self.lens = try #require(LiquidLens(
                liftedContainer: liftedContainer,
                liftedContent: liftedContent,
                content: content,
            ))
            lens.place(CGRect(x: 0, y: 0, width: 48, height: 34), isLifted: false, springDuration: nil)
        }
    }

    @Test func onePunchoutAboveTheContent() throws {
        let strip = try Strip()
        let punchouts = strip.punchouts
        #expect(punchouts.count == 1)
        let punchout = try #require(punchouts.first)
        let subviews = strip.container.subviews
        #expect((subviews.firstIndex(of: punchout) ?? -1) > (subviews.firstIndex(of: strip.content) ?? .max))
        #expect(punchout.bounds == strip.lens.view.bounds)
        #expect(punchout.center == strip.lens.view.center)
    }

    /// A move to a tab of another width while the lens rests: the lens and its glass grow along the move, and the
    /// punch-out with them.
    @Test func punchoutFollowsTheLensThroughASizeChange() throws {
        let strip = try Strip()
        strip.lens.place(CGRect(x: 47, y: 0, width: 160, height: 34), isLifted: false, springDuration: 0.4)

        let lens = strip.lens.view
        let punchout = try #require(strip.punchouts.first)
        #expect(lens.bounds.size == CGSize(width: 160, height: 34))
        #expect(punchout.bounds == lens.bounds)
        #expect(punchout.center == lens.center)

        // The lens animates its size, as the glass UIKit lays out inside it does, rather than snapping to it (UIKit
        // animates the change additively, from the old size minus the new one).
        let sizeAnimation = try #require(lens.layer.animation(forKey: "bounds.size") as? CABasicAnimation)
        #expect(sizeAnimation.isAdditive)
        #expect(abs(((sizeAnimation.fromValue as? NSValue)?.cgSizeValue.width ?? 0) - (48 - 160)) < 0.001)
        #expect(lens.layer.animation(forKey: "liquidLensPosition") != nil)
        for key in ["bounds.size", "liquidLensPosition", "liquidLensFlex"] {
            expectSameAnimation(key, lens.layer, punchout.layer)
        }
    }

    /// The same while the lens is lifted (a tab tapped during the previous move): the lifted lens changes size too.
    @Test func punchoutFollowsTheLiftedLensThroughASizeChange() throws {
        let strip = try Strip()
        // Lifted at once: UIKit's animated lift needs the lens in a window.
        strip.lens.place(CGRect(x: 206, y: 0, width: 159, height: 34), isLifted: true, springDuration: nil)
        strip.lens.place(CGRect(x: 0, y: 0, width: 48, height: 34), isLifted: true, springDuration: 0.4)

        let lens = strip.lens.view
        let punchout = try #require(strip.punchouts.first)
        let outset = LiquidLens.liftedOutset
        #expect(lens.bounds.size == CGSize(width: 48 + 2 * outset, height: 34 + 2 * outset))
        #expect(punchout.bounds == lens.bounds)
        #expect(punchout.center == lens.center)
        #expect(lens.layer.animation(forKey: "bounds.size") != nil)
        for key in ["bounds.size", "liquidLensPosition", "liquidLensFlex"] {
            expectSameAnimation(key, lens.layer, punchout.layer)
        }
    }

    /// Both layers have the animation for `key` with the same timing and values, or neither has it.
    private func expectSameAnimation(_ key: String, _ lhs: CALayer, _ rhs: CALayer) {
        guard let lhsAnimation = lhs.animation(forKey: key), let rhsAnimation = rhs.animation(forKey: key) else {
            #expect((lhs.animation(forKey: key) != nil) == (rhs.animation(forKey: key) != nil), "\(key)")
            return
        }
        #expect(abs(lhsAnimation.duration - rhsAnimation.duration) < 0.0001, "\(key)")
        #expect(abs(lhsAnimation.beginTime - rhsAnimation.beginTime) < 0.0001, "\(key)")
        #expect(lhsAnimation.speed == rhsAnimation.speed, "\(key)")
        if let lhsAnimation = lhsAnimation as? CAKeyframeAnimation,
           let rhsAnimation = rhsAnimation as? CAKeyframeAnimation
        {
            #expect(lhsAnimation.values as? [NSValue] == rhsAnimation.values as? [NSValue], "\(key)")
            #expect(lhsAnimation.keyTimes == rhsAnimation.keyTimes, "\(key)")
        } else if let lhsAnimation = lhsAnimation as? CABasicAnimation,
                  let rhsAnimation = rhsAnimation as? CABasicAnimation
        {
            #expect(lhsAnimation.fromValue as? NSValue == rhsAnimation.fromValue as? NSValue, "\(key)")
            #expect(lhsAnimation.toValue as? NSValue == rhsAnimation.toValue as? NSValue, "\(key)")
            #expect(lhsAnimation.isAdditive == rhsAnimation.isAdditive, "\(key)")
        } else {
            Issue.record("\(key): \(type(of: lhsAnimation)) vs \(type(of: rhsAnimation))")
        }
    }
}

// MARK: - LiquidLensHangTimeTests

/// UIKit keeps a lens lifted for its hang time (0.22 s) after an unlift is asked for, so that a tap shows the lift;
/// `LiquidLens` times it itself.
@MainActor struct LiquidLensHangTimeTests {
    @MainActor private final class Strip {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 364, height: 34))
        let liftedContent = UIView(frame: CGRect(x: 0, y: 0, width: 364, height: 34))
        let content = UIView(frame: CGRect(x: 0, y: 0, width: 364, height: 34))
        let liftedContainer = UIView(frame: CGRect(x: -100, y: -100, width: 564, height: 234))
        let sleep = ManualSleep()
        let lens: LiquidLens

        init() throws {
            liftedContainer.addSubview(container)
            container.addSubview(liftedContent)
            container.addSubview(content)
            let sleep = sleep
            self.lens = try #require(LiquidLens(
                liftedContainer: liftedContainer,
                liftedContent: liftedContent,
                content: content,
                sleep: { _ in await sleep.sleep() },
            ))
            lens.place(LiquidLensHangTimeTests.narrow, isLifted: false, springDuration: nil)
        }

        func awaitWaiting(_ count: Int) async {
            for _ in 0..<200 where sleep.waitingCount < count {
                await Task.yield()
            }
        }
    }

    private static let narrow = CGRect(x: 0, y: 0, width: 48, height: 34)
    private static let wide = CGRect(x: 47, y: 0, width: 160, height: 34)
    private static let outset = LiquidLens.liftedOutset

    /// A tap lifts the lens and lowers it at once; the lens stays lifted until the hang time has passed.
    @Test func anUnliftWaitsForTheHangTime() async throws {
        let strip = try Strip()
        strip.lens.place(Self.wide, isLifted: true, springDuration: 0.4)
        strip.lens.place(Self.wide, isLifted: false, springDuration: 0.4)
        await strip.awaitWaiting(1)
        #expect(strip.sleep.waitingCount == 1)
        #expect(strip.lens.view.bounds.size == CGSize(width: 160 + 2 * Self.outset, height: 34 + 2 * Self.outset))

        strip.sleep.elapse()
        for _ in 0..<200 where strip.lens.view.bounds.height != 34 {
            await Task.yield()
        }
        #expect(strip.lens.view.bounds.size == Self.wide.size)
    }

    /// A tap while the last tap's hang time runs carries the lens across the strip again, so the hang time starts
    /// over: the lens does not lower mid-move. Ported from ArtWorkout's `aLiftWithinTheHangTimeRestartsIt`.
    @Test func aLiftWithinTheHangTimeRestartsIt() async throws {
        let strip = try Strip()
        strip.lens.place(Self.narrow, isLifted: true, springDuration: 0.4)
        strip.lens.place(Self.narrow, isLifted: false, springDuration: 0.4)
        await strip.awaitWaiting(1)
        // The first tap's hang time passes while its unlift still waits.
        try await Task.sleep(for: .milliseconds(250))

        strip.lens.place(Self.wide, isLifted: true, springDuration: 0.4)
        strip.lens.place(Self.wide, isLifted: false, springDuration: 0.4)
        #expect(strip.lens.view.bounds.size == CGSize(width: 160 + 2 * Self.outset, height: 34 + 2 * Self.outset))
        // The cancelled first unlift still waits beside the new one.
        await strip.awaitWaiting(2)
        #expect(strip.sleep.waitingCount == 2)

        strip.sleep.elapse()
        for _ in 0..<200 where strip.lens.view.bounds.height != 34 {
            await Task.yield()
        }
        #expect(strip.lens.view.bounds.size == Self.wide.size)
    }
}

// MARK: - ManualSleep

/// Holds the lens lifted until the test lets its hang time pass.
@MainActor private final class ManualSleep {
    private var waiting = [UnsafeContinuation<Void, Never>]()

    var waitingCount: Int { waiting.count }

    func sleep() async {
        await withUnsafeContinuation { waiting.append($0) }
    }

    func elapse() {
        let resumed = waiting
        waiting.removeAll()
        resumed.forEach { $0.resume() }
    }
}

// MARK: - Run

private struct Run {
    let size: CGSize
    var motion = LiquidLensMotion()
    var animator = LiquidLensFlexAnimator()
    var timestamp: Double?
    var peakStretch: CGFloat = 1

    init(size: CGSize) {
        self.size = size
    }

    mutating func add(position: CGPoint, timestamp: Double, isActive: Bool) {
        let deltaTime = self.timestamp.map { timestamp - $0 } ?? 0
        self.timestamp = timestamp
        var target = LiquidLensFlex.identity
        if isActive {
            motion.add(position: position, timestamp: timestamp)
            target = LiquidLensFlex.target(size: size, velocity: motion.velocity, acceleration: motion.acceleration)
        }
        animator.step(toward: target, size: size, isTracking: isActive, deltaTime: deltaTime)
        peakStretch = max(peakStretch, animator.flex.scaleX, animator.flex.scaleY)
    }
}
