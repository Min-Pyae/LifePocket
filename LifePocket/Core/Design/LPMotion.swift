//
//  LPMotion.swift
//  LifePocket
//

import SwiftUI

enum LPMotion {
    static let spring = Animation.spring(response: 0.46, dampingFraction: 0.78, blendDuration: 0.12)
    static let snappy = Animation.spring(response: 0.34, dampingFraction: 0.72, blendDuration: 0.1)
    static let gentle = Animation.easeOut(duration: 0.38)
    static let focusPulse = Animation.easeInOut(duration: 1.25).repeatForever(autoreverses: true)

    static func staggerDelay(index: Int) -> Double {
        min(0.05 * Double(index), 0.45)
    }
}

// MARK: - Appear & layout

private struct LPStaggeredAppearModifier: ViewModifier {
    let index: Int
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : (reduceMotion ? 0 : 16))
            .scaleEffect(visible ? 1 : (reduceMotion ? 1 : 0.96))
            .onAppear {
                if reduceMotion {
                    visible = true
                    return
                }
                withAnimation(LPMotion.spring.delay(LPMotion.staggerDelay(index: index))) {
                    visible = true
                }
            }
    }
}

extension View {
    func lpStaggeredAppear(index: Int) -> some View {
        modifier(LPStaggeredAppearModifier(index: index))
    }
}

// MARK: - Press feedback

struct LPPressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .brightness(configuration.isPressed ? -0.02 : 0)
            .animation(LPMotion.snappy, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == LPPressableButtonStyle {
    static var lpPressable: LPPressableButtonStyle { LPPressableButtonStyle() }
}

// MARK: - Checkmark

struct LPAnimatedCheckmark: View {
    let isOn: Bool
    var tint: Color = LPColor.brand
    var size: Font = .title3

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
            .font(size)
            .foregroundStyle(isOn ? tint : LPColor.textSecondary)
            .symbolEffect(.bounce, value: isOn)
            .contentTransition(.interpolate)
            .scaleEffect(isOn && !reduceMotion ? 1.05 : 1)
            .animation(LPMotion.snappy, value: isOn)
    }
}

// MARK: - Habit day dot

struct LPHabitDayDot: View {
    let done: Bool
    let isToday: Bool
    let color: Color
    var isLocked = false
    let action: () -> Void

    @State private var pop = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            action()
            guard !reduceMotion else { return }
            pop = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                pop = false
            }
        } label: {
            Circle()
                .fill(done ? color : (isLocked ? LPColor.cardStroke.opacity(0.5) : color.opacity(0.16)))
                .frame(width: 28, height: 28)
                .overlay {
                    if done {
                        Image(systemName: "checkmark")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .overlay {
                    if isToday {
                        Circle().stroke(color.opacity(0.55), lineWidth: 2)
                    }
                }
                .scaleEffect(pop ? 1.18 : 1)
                .animation(LPMotion.snappy, value: done)
                .animation(LPMotion.snappy, value: pop)
        }
        .buttonStyle(.plain)
        .disabled(isLocked)
    }
}

// MARK: - Focus ring

struct LPFocusTimerRing: View {
    let phaseColor: Color
    let isRunning: Bool
    let transitionCount: Int
    let displayTime: String
    let status: String
    /// Fraction elapsed (0...1) at a given moment.
    let progress: (Date) -> Double

    @State private var arc = ArcSmoother()
    @State private var isSettling = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle()
                .fill(LPColor.card)
                .shadow(color: phaseColor.opacity(isRunning ? 0.18 : 0.08), radius: isRunning ? 28 : 16, y: 8)

            FocusGlow(color: phaseColor, isActive: isRunning && !reduceMotion)
                .padding(lineWidth)

            Circle()
                .stroke(phaseColor.opacity(0.12), lineWidth: lineWidth)

            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isRunning && !isSettling)) { _ in
                // A paused timeline can report a stale date, so read the clock directly.
                let now = Date()
                let target = progress(now)
                let shown = arc.value(target: target, transition: transitionCount, at: now, animated: !reduceMotion)
                FocusArc(remaining: 1 - shown, color: phaseColor, lineWidth: lineWidth)
            }

            VStack(spacing: 6) {
                Text(displayTime)
                    .font(.system(size: 56, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .foregroundStyle(LPColor.textPrimary)
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                    .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: displayTime)

                Text(status)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(LPColor.textSecondary)
                    .contentTransition(.opacity)
            }
            .padding(.horizontal, 32)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 280, maxHeight: 280)
        .animation(reduceMotion ? nil : .smooth(duration: 0.5), value: isRunning)
        .animation(reduceMotion ? nil : .smooth(duration: 0.5), value: phaseColor)
        .task(id: transitionCount) {
            guard !reduceMotion else { return }
            isSettling = true
            try? await Task.sleep(for: .seconds(ArcSmoother.duration + 0.1))
            if !Task.isCancelled { isSettling = false }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(displayTime) remaining, \(status)")
    }
}

/// Eases the arc across jumps such as reset or skip, and follows the timer exactly otherwise.
private final class ArcSmoother {
    static let duration: TimeInterval = 0.6

    private var transition: Int?
    private var last: Double = 0
    private var from: Double = 0
    private var start: Date?

    func value(target: Double, transition newValue: Int, at date: Date, animated: Bool) -> Double {
        if let transition, transition != newValue, animated {
            from = last
            start = date
        }
        transition = newValue

        var result = target
        if let start {
            let t = min(1, max(0, date.timeIntervalSince(start) / Self.duration))
            let eased = t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
            result = from + (target - from) * eased
            if t >= 1 { self.start = nil }
        }
        last = result
        return result
    }
}

private struct FocusArc: View {
    let remaining: Double
    let color: Color
    let lineWidth: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let radius = min(proxy.size.width, proxy.size.height) / 2
            let angle = Angle.degrees(360 * remaining - 90)

            ZStack {
                Circle()
                    .trim(from: 0, to: remaining)
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Circle()
                    .fill(LPColor.card)
                    .frame(width: lineWidth - 6, height: lineWidth - 6)
                    .offset(x: radius * cos(angle.radians), y: radius * sin(angle.radians))
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

/// Slow, soft breathing light inside the ring while the timer runs.
private struct FocusGlow: View {
    let color: Color
    let isActive: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: !isActive)) { timeline in
            // One full breath every 6 seconds.
            let phase = timeline.date.timeIntervalSinceReferenceDate / 6 * 2 * .pi
            let breath = (sin(phase) + 1) / 2

            Circle()
                .fill(RadialGradient(
                    colors: [color.opacity(0.16), color.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: 140
                ))
                .scaleEffect(0.85 + 0.15 * breath)
                .opacity(0.6 + 0.4 * breath)
        }
        .clipShape(Circle())
        .opacity(isActive ? 1 : 0)
        .animation(.easeInOut(duration: 0.8), value: isActive)
    }
}

// MARK: - Floating empty state

struct LPAnimatedEmptyIcon: View {
    let symbol: String
    let tint: Color

    @State private var float = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 44))
            .foregroundStyle(tint)
            .offset(y: float && !reduceMotion ? -6 : 0)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(LPMotion.focusPulse) {
                    float = true
                }
            }
    }
}