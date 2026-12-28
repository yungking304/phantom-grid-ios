//
//  SplashScene.swift
//  PhantomGrid
//
//  Splash screen — shows the splash image with a fade-in / hold / fade-out
//  sequence, then transitions to the main menu. Tap anywhere to skip.
//

import SpriteKit

class SplashScene: SKScene {

    var splashNode: SKSpriteNode?
    var didSkip = false

    // MARK: - Scene Setup

    override func didMove(to view: SKView) {
        setupBackground()
        setupSplashImage()
        runSplashSequence()
        MusicManager.shared.playMenu()
    }

    func setupBackground() {
        backgroundColor = UIColor(hex: "#020617")
    }

    func setupSplashImage() {
        let texture = SKTexture(imageNamed: "splash_screen")
        let node = SKSpriteNode(texture: texture)
        node.position = CGPoint(x: frame.midX, y: frame.midY)

        // Scale to fill the screen while maintaining aspect ratio
        let scaleX = frame.width / texture.size().width
        let scaleY = frame.height / texture.size().height
        let scale = max(scaleX, scaleY)
        node.setScale(scale)

        node.alpha = 0
        node.zPosition = 1
        addChild(node)
        splashNode = node
    }

    func runSplashSequence() {
        guard let node = splashNode else { return }

        // Fade in over 0.6s
        let fadeIn = SKAction.fadeAlpha(to: 1.0, duration: 0.6)

        // Subtle teal glow pulse during hold: scale 1.0 -> 1.02 -> 1.0 over 0.8s
        let pulseUp = SKAction.scale(by: 1.02, duration: 0.4)
        pulseUp.timingMode = .easeInEaseOut
        let pulseDown = SKAction.scale(by: 1.0 / 1.02, duration: 0.4)
        pulseDown.timingMode = .easeInEaseOut
        let pulse = SKAction.sequence([pulseUp, pulseDown])

        // Hold for 1.8s total (pulse fills 0.8s, wait fills 1.0s)
        let hold = SKAction.group([
            SKAction.wait(forDuration: 1.8),
            SKAction.sequence([SKAction.wait(forDuration: 0.5), pulse])
        ])

        // Fade out over 0.5s
        let fadeOut = SKAction.fadeOut(withDuration: 0.5)

        // Transition to main menu
        let transition = SKAction.run { [weak self] in
            self?.goToMainMenu()
        }

        let sequence = SKAction.sequence([fadeIn, hold, fadeOut, transition])
        node.run(sequence, withKey: "splashSequence")
    }

    // MARK: - Navigation

    func goToMainMenu() {
        guard !didSkip else { return }
        didSkip = true

        guard let view = self.view else { return }
        let menu = MainMenuScene(size: view.bounds.size)
        menu.scaleMode = .resizeFill
        view.presentScene(menu, transition: SKTransition.fade(withDuration: 0.3))
    }

    // MARK: - Tap to Skip

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        splashNode?.removeAllActions()
        goToMainMenu()
    }
}
