//
//  MusicManager.swift
//  PhantomGrid
//
//  Manages background music playback with fade transitions.
//  Uses a single AVAudioPlayer for simplicity and reliability.
//

import AVFoundation

class MusicManager {
    static let shared = MusicManager()
    private init() {}

    private var player: AVAudioPlayer?
    private var currentTrack: String = ""

    var isMusicEnabled: Bool {
        if UserDefaults.standard.object(forKey: "pg_music_enabled") == nil {
            return true  // Default ON
        }
        return UserDefaults.standard.bool(forKey: "pg_music_enabled")
    }

    func play(track: String) {
        // Don't restart if same track already playing
        if currentTrack == track && player?.isPlaying == true { return }

        // Stop current
        player?.stop()
        player = nil
        currentTrack = ""

        guard isMusicEnabled else { return }

        // Find audio file
        var url: URL? = nil
        for ext in ["mp3", "wav", "m4a"] {
            if let u = Bundle.main.url(forResource: track, withExtension: ext) {
                url = u
                break
            }
        }

        guard let audioURL = url else {
            print("MusicManager: \(track) not found in bundle")
            return
        }

        do {
            player = try AVAudioPlayer(contentsOf: audioURL)
            player?.numberOfLoops = -1  // loop forever
            player?.volume = 0
            player?.prepareToPlay()
            player?.play()
            // Fade in
            let targetVolume: Float = track == "music_credits" ? 0.75 : 0.35
            player?.setVolume(targetVolume, fadeDuration: 1.5)
            currentTrack = track
        } catch {
            print("MusicManager play error: \(error)")
        }
    }

    func playMenu() { play(track: "music_menu") }
    func playGame() { play(track: "music_game") }
    func playCredits() { play(track: "music_credits") }

    func pauseMusic() {
        player?.pause()
    }

    func resumeMusic() {
        guard isMusicEnabled else { return }
        if player?.isPlaying == false {
            player?.play()
        }
    }

    func stopAll(fadeOut: Bool = false) {
        if fadeOut {
            player?.setVolume(0, fadeDuration: 0.8)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                self?.player?.stop()
                self?.player = nil
                self?.currentTrack = ""
            }
        } else {
            player?.stop()
            player = nil
            currentTrack = ""
        }
    }

    func setMusicEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: "pg_music_enabled")
        if enabled {
            // Resume if we have a track loaded
            player?.play()
        } else {
            player?.pause()
        }
    }

    /// Handle audio session interruptions (phone calls, Siri, etc.)
    func handleInterruption(began: Bool) {
        if began {
            player?.pause()
        } else if isMusicEnabled {
            try? AVAudioSession.sharedInstance().setActive(true)
            player?.play()
        }
    }
}
