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

    private static var player: AVAudioPlayer?

    static var notificationSound: UNNotificationSound {
        UNNotificationSound(named: UNNotificationSoundName(notificationFileName))
    }

    static func play() {
        guard player?.isPlaying != true else { return }
        guard let url = bundleURL(extension: "mp3") else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let audio = try AVAudioPlayer(contentsOf: url)
            audio.prepareToPlay()
            audio.play()
            player = audio
        } catch {
            player = nil
        }
    }

    static func stop() {
        player?.stop()
        player = nil
    }

    private static func bundleURL(extension ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: resourceName, withExtension: ext, subdirectory: subdirectory) {
            return url
        }
        return Bundle.main.url(forResource: resourceName, withExtension: ext)
    }
}