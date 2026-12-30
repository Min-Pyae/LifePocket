//
//  LPFocusAlarmSound.swift
//  LifePocket
//

import AVFoundation
import UIKit
import UserNotifications

/// Completion alarm for the focus and meditation timers (`Resources/Sounds/beep-alarm`).
enum LPFocusAlarmSound {
    private static let resourceName = "beep-alarm"
    private static let subdirectory = "Resources/Sounds"

    /// A longer copy of the alarm for notifications, which must be under 30 seconds.
    static let notificationFileName = "\(resourceName)-long.caf"

    private static let player = AlarmPlayer()

    /// Whether the alarm has been asked to ring. Audio itself starts asynchronously.
    private(set) static var isLooping = false
    /// Whether the audio session is held open during a countdown so iOS doesn't suspend the app.
    private(set) static var isArmed = false
    private static var backgroundLimit: Timer?

    static var notificationSound: UNNotificationSound {
        guard Bundle.main.url(forResource: "\(resourceName)-long", withExtension: "caf") != nil else {
            return .default
        }
        return UNNotificationSound(named: UNNotificationSoundName(notificationFileName))
    }

    /// A silent sound, attached only so iOS vibrates for the notification.
    static var vibrationOnlyNotificationSound: UNNotificationSound? {
        guard PreferencesStore.hapticsEnabled else { return nil }
        return UNNotificationSound(named: UNNotificationSoundName("silence.wav"))
    }

    private static var url: URL? {
        bundleURL(extension: "mp3") ?? bundleURL(extension: "caf")
    }

    /// Keeps the alarm loaded and playing silently while a timer counts down.
    static func setArmed(_ armed: Bool) {
        guard armed != isArmed else { return }
        isArmed = armed
        if armed, let url {
            player.arm(url: url) {
                Task { @MainActor in isArmed = false }
            }
        } else if !isLooping {
            player.stop()
        }
    }

    /// Loops the alarm and vibration until `stopAlarmLoop()`.
    static func startAlarmLoop() {
        guard !isLooping, let url else { return }
        isLooping = true
        LPHaptics.startFocusEndPulses()
        player.ring(url: url) {
            Task { @MainActor in
                isLooping = false
                isArmed = false
                LPHaptics.pauseFocusEndPulses()
            }
        }
        limitBackgroundRinging()
    }

    static func stopAlarmLoop() {
        guard isLooping else { return }
        isLooping = false
        LPHaptics.pauseFocusEndPulses()
        backgroundLimit?.invalidate()
        backgroundLimit = nil
        if isArmed {
            player.silence()
        } else {
            player.stop()
        }
    }

    /// Stops ringing after a minute in the background. Returning to the app rings again.
    static func limitBackgroundRinging() {
        backgroundLimit?.invalidate()
        backgroundLimit = nil
        guard isLooping, UIApplication.shared.applicationState == .background else { return }
        backgroundLimit = Timer.scheduledTimer(withTimeInterval: 60, repeats: false) { _ in
            MainActor.assumeIsolated { stopAlarmLoop() }
        }
    }

    private static func bundleURL(extension ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: resourceName, withExtension: ext, subdirectory: subdirectory) {
            return url
        }
        return Bundle.main.url(forResource: resourceName, withExtension: ext)
    }
}

/// Runs audio session and playback work off the main thread, since those calls can block.
/// A single serial queue keeps commands in order.
private nonisolated final class AlarmPlayer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "lp.focus.alarmAudio", qos: .userInitiated)
    private var player: AVAudioPlayer?
    private var isRinging = false

    init() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: nil
        ) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
            self?.resume()
        }
    }

    func arm(url: URL, onFailure: @escaping @Sendable () -> Void) {
        queue.async {
            guard self.player == nil else { return }
            self.isRinging = false
            do { try self.load(url: url) } catch { onFailure() }
        }
    }

    func ring(url: URL, onFailure: @escaping @Sendable () -> Void) {
        queue.async {
            self.isRinging = true
            do {
                if let audio = self.player {
                    // The session is already active, so this works from the background.
                    audio.currentTime = 0
                    audio.volume = 1
                    if !audio.isPlaying {
                        try AVAudioSession.sharedInstance().setActive(true)
                        guard audio.play() else { throw CocoaError(.fileReadUnknown) }
                    }
                } else {
                    try self.load(url: url)
                }
            } catch {
                self.tearDown()
                onFailure()
            }
        }
    }

    func silence() {
        queue.async {
            self.isRinging = false
            self.player?.volume = 0
        }
    }

    func stop() {
        queue.async { self.tearDown() }
    }

    private func resume() {
        queue.async {
            guard let audio = self.player else { return }
            try? AVAudioSession.sharedInstance().setActive(true)
            audio.play()
        }
    }

    private func load(url: URL) throws {
        let session = AVAudioSession.sharedInstance()
        // Mixing leaves the user's music or podcasts playing.
        try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try session.setActive(true)
        let audio = try AVAudioPlayer(contentsOf: url)
        audio.numberOfLoops = -1
        audio.volume = isRinging ? 1 : 0
        audio.prepareToPlay()
        guard audio.play() else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw CocoaError(.fileReadUnknown)
        }
        player = audio
    }

    private func tearDown() {
        isRinging = false
        guard let audio = player else { return }
        audio.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
