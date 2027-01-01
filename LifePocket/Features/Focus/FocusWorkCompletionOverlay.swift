//
//  FocusWorkCompletionOverlay.swift
//  LifePocket
//

import SwiftUI

struct FocusWorkCompletionOverlay: View {
    let title: String
    let message: String
    let actionTitle: String
    let color: Color
    let onContinue: () -> Void

    init(nextPhase: FocusPhaseKind, onContinue: @escaping () -> Void) {
        switch nextPhase {
        case .work:
            title = "Break is over"
            message = "Ready for your next focus session?"
            actionTitle = "Start focus"
            color = LPColor.brand
        case .shortBreak, .longBreak:
            let breakTitle = nextPhase == .longBreak ? "long break" : "short break"
            title = "Focus session complete"
            message = "Nice work. Tap below when you're ready for your \(breakTitle)."
            actionTitle = "Start \(breakTitle)"
            color = LPColor.brand
        }
        self.onContinue = onContinue
    }

    init(meditationMinutes: Int, onContinue: @escaping () -> Void) {
        title = "Meditation complete"
        message = "You spent \(meditationMinutes) min in stillness. Carry that calm into your day."
        actionTitle = "Done"
        color = LPArea.mental.accent
        self.onContinue = onContinue
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(color)

                Text(title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(LPColor.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .multilineTextAlignment(.center)

                Button {
                    onContinue()
                } label: {
                    Text(actionTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(color)
            }
            .padding(28)
            .background(LPColor.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(LPColor.cardStroke, lineWidth: 1)
            }
            .padding(.horizontal, 32)
            .shadow(color: .black.opacity(0.15), radius: 24, y: 12)
        }
        .accessibilityAddTraits(.isModal)
    }
}