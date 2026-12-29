//
//  FocusWorkCompletionOverlay.swift
//  LifePocket
//

import SwiftUI

struct FocusWorkCompletionOverlay: View {
    let nextPhase: FocusPhaseKind
    let onContinue: () -> Void

    private var breakTitle: String {
        switch nextPhase {
        case .shortBreak: "Short break"
        case .longBreak: "Long break"
        case .work: "Focus"
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(LPColor.brand)
                    .symbolEffect(.bounce, value: nextPhase)

                Text("Focus session complete")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(LPColor.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Nice work. Tap below when you're ready for your \(breakTitle.lowercased()).")
                    .font(.subheadline)
                    .foregroundStyle(LPColor.textSecondary)
                    .multilineTextAlignment(.center)

                Button {
                    onContinue()
                } label: {
                    Text("Start \(breakTitle.lowercased())")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(LPColor.brand)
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