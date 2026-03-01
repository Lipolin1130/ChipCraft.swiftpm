import AudioToolbox
import AVFoundation
import Foundation
import QuartzCore
import UIKit

@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    private var completePlayer: AVAudioPlayer?
    private var completeSystemSoundID: SystemSoundID = 0
    private var lastTypingHapticAt: CFTimeInterval = 0

    private init() {}

    func playRoundComplete() {
        configureAudioSessionIfNeeded()
        play(resource: "complete", fileExtension: "m4a", player: &completePlayer)
        triggerCompletionHaptic()
    }

    func triggerTypingHaptic() {
        let now = CACurrentMediaTime()
        guard now - lastTypingHapticAt >= 0.035 else { return }
        lastTypingHapticAt = now
        let feedback = UIImpactFeedbackGenerator(style: .soft)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.22)
    }

    private func play(resource: String, fileExtension: String, player: inout AVAudioPlayer?) {
        let primary =
            Bundle.main.url(forResource: resource, withExtension: fileExtension, subdirectory: "Audio")
            ?? Bundle.main.url(forResource: resource, withExtension: fileExtension)
            ?? Bundle.main.resourceURL?.appendingPathComponent("Audio/\(resource).\(fileExtension)")
        let fallbackExts = ["wav", "mp3", "caf"]
        let fallback = fallbackExts.lazy.compactMap { ext in
            Bundle.main.url(forResource: resource, withExtension: ext, subdirectory: "Audio")
                ?? Bundle.main.url(forResource: resource, withExtension: ext)
                ?? Bundle.main.resourceURL?.appendingPathComponent("Audio/\(resource).\(ext)")
        }.first
        guard let url = primary ?? fallback else {
            print("[SoundPlayer] missing resource: \(resource).\(fileExtension)")
            return
        }

        do {
            if player?.url != url {
                player = try AVAudioPlayer(contentsOf: url)
                player?.prepareToPlay()
                player?.volume = 1.0
            }
            player?.currentTime = 0
            let started = player?.play() ?? false
            let isPlaying = player?.isPlaying == true
            if !started || !isPlaying {
                playSystemSoundFallback(url: url)
            }
        } catch {
            playSystemSoundFallback(url: url)
        }
    }

    private func configureAudioSessionIfNeeded() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            print("[SoundPlayer] audio session setup failed: \(error)")
        }
    }

    private func triggerCompletionHaptic() {
        let feedback = UIImpactFeedbackGenerator(style: .light)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.6)
    }

    private func playSystemSoundFallback(url: URL) {
        if completeSystemSoundID != 0 {
            AudioServicesPlaySystemSound(completeSystemSoundID)
            return
        }

        var soundID: SystemSoundID = 0
        let status = AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
        if status == kAudioServicesNoError {
            completeSystemSoundID = soundID
            AudioServicesPlaySystemSound(soundID)
        } else {
            print("[SoundPlayer] fallback SystemSound create failed status=\(status)")
        }
    }
}
