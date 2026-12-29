//
//  LPHaptics.swift
//  LifePocket
//

import UIKit

enum LPHaptics {
    static func success() {
        guard PreferencesStore.hapticsEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    static func lightTap() {
        guard PreferencesStore.hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
}