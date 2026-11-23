// LiquidLensMotionPlan.swift

import CoreGraphics
import Foundation
import QuartzCore

// MARK: - LiquidLensSpringCurve

/// The part of a move done at a fraction of its duration, as `UIView.animate(springDuration:bounce:)` draws it: the
/// step response of the `CASpringAnimation` UIKit makes for that duration and bounce, from rest. `duration` is the
/// spring's settling duration, after which the move is done.
struct LiquidLensSpringCurve {
    let duration: Double
    let progress: (Double) -> CGFloat

    init(springDuration: TimeInterval, bounce: CGFloat) {
        let spring = CASpringAnimation(perceptualDuration: springDuration, bounce: bounce)
        let duration = spring.settlingDuration
        let omega = sqrt(Double(spring.stiffness / spring.mass))
        let zeta = Double(spring.damping) / (2 * sqrt(Double(spring.stiffness * spring.mass)))
        let position: (Double) -> Double
        if zeta < 1 {
            let damped = omega * sqrt(1 - zeta * zeta)
            position = { time in
                1 - exp(-zeta * omega * time) * (cos(damped * time) + zeta * omega / damped * sin(damped * time))
            }
        } else if zeta == 1 {
            position = { time in 1 - exp(-omega * time) * (1 + omega * time) }
        } else {
            let root = omega * sqrt(zeta * zeta - 1)
            let fast = -zeta * omega - root
            let slow = -zeta * omega + root
            position = { time in 1 + (fast * exp(slow * time) - slow * exp(fast * time)) / (slow - fast) }
        }
        // The spring is off its end by about 0.05% at its settling duration and still moving a little; a cubic in the
        // fraction takes that out, so a move lands exactly, at rest, instead of snapping its last fraction of a point.
        let endOffset = 1 - position(duration)
        let endSlope = -(position(duration + 1.0e-6) - position(duration - 1.0e-6)) / 2.0e-6 * duration
        let a = 3 * endOffset - endSlope
        let b = endSlope - 2 * endOffset
        self.duration = duration
        self.progress = { fraction in
            guard fraction > 0 else { return 0 }
            guard fraction < 1 else { return 1 }
            return CGFloat(position(fraction * duration) + a * fraction * fraction + b * fraction * fraction * fraction)
        }
    }
}

// MARK: - LiquidLensPositionSegment

/// Where the lens's glass is: moving from `from` at `startTime` to `to` over `duration`, along `progress` (the part of
/// the move done at a fraction of `duration`), or resting at `to` when `duration` is 0. Times are
/// `CACurrentMediaTime()`.
///
/// A move that starts while the lens is already moving keeps its velocity: on top of the curve it carries the
/// difference
/// between that velocity and the curve's own at its start, decaying like a critically damped spring that settles within
/// the move, and gone exactly at its end. The lens leaves with its momentum and still lands on time.
struct LiquidLensPositionSegment {
    /// How fast the carried velocity decays: a critically damped spring at this many radians per second of the move's
    /// duration settles (to 0.1%) within it.
    static let velocityDecayFactor: Double = 7

    let from: CGPoint
    let to: CGPoint
    let startTime: Double
    let duration: Double
    let progress: (Double) -> CGFloat
    /// The velocity at `startTime`, in points per second.
    let initialVelocity: CGPoint

    private let carriedVelocity: CGPoint
    private let velocityDecay: Double

    var endTime: Double { startTime + duration }

    init(
        from: CGPoint,
        to: CGPoint,
        startTime: Double,
        duration: Double,
        progress: @escaping (Double) -> CGFloat,
        initialVelocity: CGPoint = .zero,
    ) {
        self.from = from
        self.to = to
        self.startTime = startTime
        self.duration = max(0, duration)
        self.progress = progress
        self.initialVelocity = initialVelocity
        if self.duration > 0 {
            let fraction = 1.0e-4
            let slope = Double(progress(fraction) - progress(0)) / fraction / self.duration
            let curveVelocity = CGPoint(x: (to.x - from.x) * CGFloat(slope), y: (to.y - from.y) * CGFloat(slope))
            self.carriedVelocity = CGPoint(
                x: initialVelocity.x - curveVelocity.x,
                y: initialVelocity.y - curveVelocity.y,
            )
            self.velocityDecay = Self.velocityDecayFactor / self.duration
        } else {
            self.carriedVelocity = .zero
            self.velocityDecay = 0
        }
    }

    static func resting(at position: CGPoint, time: Double) -> LiquidLensPositionSegment {
        LiquidLensPositionSegment(from: position, to: position, startTime: time, duration: 0, progress: { _ in 1 })
    }

    func position(at time: Double) -> CGPoint {
        if duration <= 0 || time >= endTime { return to }
        if time <= startTime { return from }
        let elapsed = time - startTime
        let progress = progress(elapsed / duration)
        let carried = CGFloat(carriedDisplacement(elapsed: elapsed))
        return CGPoint(
            x: from.x + (to.x - from.x) * progress + carriedVelocity.x * carried,
            y: from.y + (to.y - from.y) * progress + carriedVelocity.y * carried,
        )
    }

    /// The velocity at `time`, in points per second; zero when not moving.
    func velocity(at time: Double) -> CGPoint {
        guard duration > 0, time < endTime, time >= startTime else { return .zero }
        let step = min(1.0e-4, duration * 0.25)
        let lower = max(startTime, time - step)
        let upper = min(endTime, time + step)
        guard upper > lower else { return .zero }
        let a = position(at: lower)
        let b = position(at: upper)
        return CGPoint(x: (b.x - a.x) / CGFloat(upper - lower), y: (b.y - a.y) / CGFloat(upper - lower))
    }

    /// The displacement per unit of carried velocity after `elapsed` seconds: `t·e^(−ωt)`, a critically damped spring
    /// released from rest with unit velocity, less the small cubic that takes out what is left of it at the end of the
    /// move, so that it starts with a slope of 1 and ends at 0 with a slope of 0.
    private func carriedDisplacement(elapsed: Double) -> Double {
        guard carriedVelocity != .zero else { return 0 }
        let endValue = duration * exp(-velocityDecay * duration)
        let endSlope = exp(-velocityDecay * duration) * (1 - velocityDecay * duration)
        let a = (3 * endValue - endSlope * duration) / (duration * duration)
        let b = (endSlope - 2 * endValue / duration) / (duration * duration)
        return elapsed * exp(-velocityDecay * elapsed) - (a * elapsed * elapsed + b * elapsed * elapsed * elapsed)
    }
}

// MARK: - LiquidLensMotionState

/// The flex's state at an instant: the motion estimate and the springs.
struct LiquidLensMotionState {
    var time: Double
    var motion = LiquidLensMotion()
    var animator = LiquidLensFlexAnimator()

    /// One frame of the flex, as `_UIFlexInteraction` runs one per `UIUpdateLink` tick: while it is active it samples
    /// where the lens is and retargets its springs to the flex of that motion; otherwise its springs settle back.
    mutating func advance(to time: Double, segment: LiquidLensPositionSegment, isFlexActive: Bool, size: CGSize) {
        let deltaTime = time - self.time
        guard deltaTime > 0 else { return }
        var target = LiquidLensFlex.identity
        if isFlexActive {
            motion.add(position: segment.position(at: time), timestamp: time)
            target = LiquidLensFlex.target(size: size, velocity: motion.velocity, acceleration: motion.acceleration)
        }
        animator.step(toward: target, size: size, isTracking: isFlexActive, deltaTime: deltaTime)
        self.time = time
    }
}

// MARK: - LiquidLensMotionPlan

/// The lens's motion worked out in advance, for Core Animation to play as keyframes: the position along `segment` and
/// the flex it produces, every 1/120 s from `start` until both are at rest. A change in the middle replaces the plan
/// with one that starts from `state(at:)` of this one, so the flex carries on where it is.
struct LiquidLensMotionPlan {
    static let frameDuration = 1.0 / 120.0
    /// A flex that keeps moving (the lens dragged around) is worked out this far ahead; the next change replans it.
    static let maxDuration: Double = 3

    let segment: LiquidLensPositionSegment
    let isFlexActive: Bool
    let size: CGSize
    /// The flex at `startTime` and every frame after it.
    let states: [LiquidLensMotionState]

    var startTime: Double { states[0].time }
    var endTime: Double { states[states.count - 1].time }

    /// Whether the lens flexes at all during the plan.
    var hasFlex: Bool { states.contains { $0.animator.flex != .identity } }

    /// The glass's positions from `startTime` to the end of the move, a frame apart, with their times from
    /// `startTime`; empty when it is not moving.
    var positionKeyframes: [(time: Double, position: CGPoint)] {
        let duration = segment.endTime - startTime
        guard duration > 0 else { return [] }
        let count = Int(ceil(duration / Self.frameDuration))
        return (0...count).map { frame in
            let time = min(duration, Double(frame) * Self.frameDuration)
            return (time, segment.position(at: startTime + time))
        }
    }

    init(start: LiquidLensMotionState, segment: LiquidLensPositionSegment, isFlexActive: Bool, size: CGSize) {
        self.segment = segment
        self.isFlexActive = isFlexActive
        self.size = size
        var states = [start]
        // An inactive flex does not follow the lens: once it has settled, nothing is left to animate.
        if isFlexActive || !start.animator.isSettled {
            var state = start
            let maxFrames = Int(Self.maxDuration / Self.frameDuration)
            for frame in 1...maxFrames {
                let time = start.time + Double(frame) * Self.frameDuration
                state.advance(to: time, segment: segment, isFlexActive: isFlexActive, size: size)
                states.append(state)
                if time >= segment.endTime || !isFlexActive, state.animator.isSettled,
                   abs(state.motion.velocity.x) < 1, abs(state.motion.velocity.y) < 1
                {
                    break
                }
            }
        }
        self.states = states
    }

    /// The flex as this plan has it at `time`: the frame before it, run on to `time`.
    func state(at time: Double) -> LiquidLensMotionState {
        guard time > startTime else { return states[0] }
        let index = min(states.count - 1, Int((time - startTime) / Self.frameDuration))
        var state = states[index]
        state.advance(to: time, segment: segment, isFlexActive: isFlexActive, size: size)
        return state
    }
}
