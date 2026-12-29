//
//  LPHaptics.swift
//  LifePocket
//

import AudioToolbox
import UIKit

enum LPHaptics {
    private static var focusEndPulseTimer: Timer?

    static func success() {
        guard PreferencesStore.hapticsEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    /// A full vibration for the end of a timer.
    static func timerEnded() {
        LPFocusAlarmSound.play()
        guard PreferencesStore.hapticsEnabled else { return }
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }

    /// Repeats the timer-ended vibration until `stopFocusEndPulses()`.
    static func startFocusEndPulses(interval: TimeInterval = 1.2) {
        guard PreferencesStore.hapticsEnabled else { return }
        stopFocusEndPulses()
        timerEnded()
        let timer = Timer(timeInterval: interval, repeats: true) { _ in
            timerEnded()
        }
        RunLoop.main.add(timer, forMode: .common)
        focusEndPulseTimer = timer
    }

    static func stopFocusEndPulses() {
        focusEndPulseTimer?.invalidate()
        focusEndPulseTimer = nil
        LPFocusAlarmSound.stop()
    }

    static func lightTap() {
        guard PreferencesStore.hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
}