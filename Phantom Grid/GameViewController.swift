//
//  GameViewController.swift
//  PhantomGrid
//
//  Manages the game screen. Sets up the SpriteKit view and audio session,
//  then hands control to GameScene.
//

import UIKit
import SpriteKit
import AVFoundation

class GameViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        // Configure audio session — ambient mode with mix so it doesn't
        // interrupt music the player is already playing
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .ambient, mode: .default,
                options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
        SoundManager.shared.setUp()

        // Handle audio interruptions (phone calls, Siri, etc.)
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main) { notification in
            let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            if type == AVAudioSession.InterruptionType.began.rawValue {
                MusicManager.shared.handleInterruption(began: true)
            } else {
                MusicManager.shared.handleInterruption(began: false)
            }
        }

        guard let skView = view as? SKView else {
            fatalError("View is not an SKView — check your storyboard setup")
        }

        // FPS and node count off by default
        // Toggle via Dev Mode in settings
        let showFPS = UserDefaults.standard.object(forKey: "pg_show_fps") != nil
            ? UserDefaults.standard.bool(forKey: "pg_show_fps")
            : false
        skView.showsFPS = showFPS
        skView.showsNodeCount = showFPS

        skView.ignoresSiblingOrder = true
        skView.isMultipleTouchEnabled = true

        // Initialize unlock default if not set
        if UserDefaults.standard.integer(forKey: "pg_unlocked") == 0 {
            UserDefaults.standard.set(1, forKey: "pg_unlocked")
        }

        let scene = SplashScene(size: skView.bounds.size)
        scene.scaleMode = .resizeFill

        skView.presentScene(scene)
    }

    override var prefersStatusBarHidden: Bool { return true }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }
}
