//
//  LPTimerControls.swift
//  LifePocket
//

import SwiftUI

/// A timer button with its caption underneath. Equal-width columns keep the middle button centered.
struct LPTimerControlColumn<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 8) {
            content
                .frame(width: 80, height: 80)
            Text(title)
                .font(.caption.weight(.medium))
                .lpWallpaperText(LPColor.textSecondary)
                .contentTransition(.opacity)
                .accessibilityHidden(true)
        }
    }
}

struct LPTimerPrimaryControl: View {
    let title: String
    let isRunning: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        LPTimerControlColumn(title: title) {
            Button {
                LPHaptics.lightTap()
                action()
            } label: {
                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
                    .offset(x: isRunning ? 0 : 2)
                    .foregroundStyle(LPColor.card)
                    .frame(width: 80, height: 80)
                    .background(color, in: Circle())
                    .shadow(color: color.opacity(0.3), radius: 12, y: 6)
                    .contentShape(Circle())
            }
            .buttonStyle(LPTimerControlStyle())
            .accessibilityLabel(title)
        }
    }
}

struct LPTimerSecondaryControl: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        LPTimerControlColumn(title: title) {
            Button {
                LPHaptics.lightTap()
                action()
            } label: {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(LPColor.textPrimary)
                    .frame(width: 56, height: 56)
                    .background(LPColor.card, in: Circle())
                    .overlay { Circle().strokeBorder(LPColor.cardStroke, lineWidth: 1) }
                    .contentShape(Circle())
            }
            .buttonStyle(LPTimerControlStyle())
            .accessibilityLabel(title)
        }
    }
}

struct LPTimerControlStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
