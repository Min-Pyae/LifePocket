//
//  LPFocusAlarmSound.swift
//  LifePocket
//

import AVFoundation
import UserNotifications

/// Focus timer completion alarm (`Resources/Sounds/beep-alarm`).
enum LPFocusAlarmSound {
    private static let resourceName = "beep-alarm"
    private static let subdirectory = "Resources/Sounds"

    /// `.caf` variant for local notifications (iOS does not use `.mp3` here).
    static let notificationFileName = "\(resourceName).caf"

    private static let player = AlarmLoopPlayer()

    /// Whether the alarm has been asked to play. Audio itself starts asynchronously.
    private(set) static var isLooping = false

    static var notificationSound: UNNotificationSound {
        guard Bundle.main.url(forResource: resourceName, withExtension: "caf") != nil else {
            return .default
        }
        return UNNotificationSound(named: UNNotificationSoundName(notificationFileName))
    }

    /// Loops the beep until `stopAlarmLoop()` — used when focus ends (needs `audio` background mode).
    static func startAlarmLoop() {
        guard !isLooping else { return }
        guard let url = bundleURL(extension: "mp3") ?? bundleURL(extension: "caf") else { return }

        isLooping = true
        player.start(url: url) {
            Task { @MainActor in isLooping = false }
        }
    }

    static func stopAlarmLoop() {
        guard isLooping else { return }
        isLooping = false
        player.stop()
    }

    static func stop() {
        stopAlarmLoop()
    }

    private static func bundleURL(extension ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: resourceName, withExtension: ext, subdirectory: subdirectory) {
            return url
        }
        return Bundle.main.url(forResource: resourceName, withExtension: ext)
    }
}

/// Runs audio session and playback work off the main thread, since those calls can block.
/// A single serial queue keeps start and stop in order.
private nonisolated final class AlarmLoopPlayer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "lp.focus.alarmAudio", qos: .userInitiated)
    private var player: AVAudioPlayer?

    func start(url: URL, onFailure: @escaping @Sendable () -> Void) {
        queue.async {
            guard self.player == nil else { return }
            let session = AVAudioSession.sharedInstance()
            do {
                try session.setCategory(.playback, mode: .default, options: [.duckOthers])
                try session.setActive(true)

                let audio = try AVAudioPlayer(contentsOf: url)
                audio.numberOfLoops = -1
                audio.prepareToPlay()
                audio.play()
                self.player = audio
            } catch {
                try? session.setActive(false, options: .notifyOthersOnDeactivation)
                onFailure()
            }
        }
    }

    func stop() {
        queue.async {
            guard let audio = self.player else { return }
            audio.stop()
            self.player = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
