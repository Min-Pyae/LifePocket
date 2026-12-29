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
    let progress: Double
    let displayTime: String
    let phaseColor: Color
    let isRunning: Bool

    @State private var breathe = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if isRunning, !reduceMotion {
                Circle()
                    .stroke(phaseColor.opacity(0.18), lineWidth: 22)
                    .scaleEffect(breathe ? 1.06 : 0.94)
                    .animation(LPMotion.focusPulse, value: breathe)
            }

            Circle()
                .stroke(LPColor.cardStroke, lineWidth: 14)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    phaseColor,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: phaseColor.opacity(isRunning ? 0.35 : 0), radius: 8)
                .animation(reduceMotion ? nil : .linear(duration: 0.9), value: progress)

            Text(displayTime)
                .font(.system(size: 48, weight: .light, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(LPColor.textPrimary)
                .contentTransition(.numericText())
                .animation(LPMotion.gentle, value: displayTime)
        }
        .frame(width: 260, height: 260)
        .onChange(of: isRunning) { _, running in
            breathe = running && !reduceMotion
        }
        .onAppear {
            breathe = isRunning && !reduceMotion
        }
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