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
    private var lastHoldHapticAt: CFTimeInterval = 0
    private var lastDiffusionInRangeHapticAt: CFTimeInterval = 0
    private var lastCMPScrubHapticAt: CFTimeInterval = 0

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

    func triggerHoldStartHaptic() {
        let now = CACurrentMediaTime()
        guard now - lastHoldHapticAt >= 0.08 else { return }
        lastHoldHapticAt = now
        let feedback = UIImpactFeedbackGenerator(style: .soft)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.24)
    }

    func triggerHoldCompletedHaptic() {
        let feedback = UIImpactFeedbackGenerator(style: .light)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.4)
    }

    func triggerDiffusionInRangeHaptic() {
        let now = CACurrentMediaTime()
        guard now - lastDiffusionInRangeHapticAt >= 0.11 else { return }
        lastDiffusionInRangeHapticAt = now
        let feedback = UIImpactFeedbackGenerator(style: .soft)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.28)
    }

    func triggerCMPScrubHaptic() {
        let now = CACurrentMediaTime()
        guard now - lastCMPScrubHapticAt >= 0.028 else { return }
        lastCMPScrubHapticAt = now
        let feedback = UIImpactFeedbackGenerator(style: .rigid)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.23)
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
