//
//  TutorialOverlay.swift
//  PhantomGrid
//
//  Interactive 6-step tutorial overlay shown on the first play of Level 1.
//  Sits on top of GameScene as an SKNode child, pausing gameplay while active.
//

import SpriteKit

class TutorialOverlay: SKNode {

    weak var gameScene: GameScene?

    var currentStep = 0
    var dimOverlay: SKSpriteNode?
    var calloutNode: SKNode?
    var skipButton: SKNode?

    private let totalSteps = 6

    // MARK: - Show / Complete

    func show() {
        guard let scene = gameScene else { return }
        scene.isPaused2 = true
        zPosition = 100
        buildSkipButton()
        showStep(0)
    }

    func complete() {
        UserDefaults.standard.set(true, forKey: "pg_tutorial_seen")
        removeAllChildren()
        gameScene?.isPaused2 = false
        gameScene?.lastUpdateTime = 0
        removeFromParent()
    }

    // MARK: - Skip Button

    func buildSkipButton() {
        guard let scene = gameScene else { return }
        let btn = SKNode()
        btn.name = "btn_tutorial_skip"
        btn.zPosition = 100

        let safeTop: CGFloat = scene.view?.safeAreaInsets.top ?? 54
        btn.position = CGPoint(x: scene.frame.width - 60, y: scene.frame.height - safeTop - 24)

        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = "SKIP >"
        label.fontSize = 12
        label.fontColor = UIColor(hex: "#94a3b8")
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center
        btn.addChild(label)

        addChild(btn)
        skipButton = btn
    }

    // MARK: - Step Display

    func showStep(_ step: Int) {
        currentStep = step
        guard let scene = gameScene else { return }

        // Remove previous callout and dim
        calloutNode?.removeFromParent()
        dimOverlay?.removeFromParent()

        if step >= totalSteps {
            complete()
            return
        }

        // Step 6 (index 5) = "GO!" — no dim or callout card
        if step == 5 {
            showGoStep()
            return
        }

        // Dim overlay
        let dim = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.55),
                                size: scene.frame.size)
        dim.position = CGPoint(x: scene.frame.midX, y: scene.frame.midY)
        dim.zPosition = 90
        addChild(dim)
        dimOverlay = dim

        // Build callout card
        let card = buildCalloutCard(for: step)
        card.zPosition = 95
        card.alpha = 0
        card.setScale(0.85)
        addChild(card)
        calloutNode = card

        // Animate card in
        let fadeIn = SKAction.fadeAlpha(to: 1.0, duration: 0.2)
        let scaleUp = SKAction.scale(to: 1.0, duration: 0.2)
        scaleUp.timingMode = .easeOut
        let appear = SKAction.group([fadeIn, scaleUp])

        let durations: [Double] = [3.0, 3.0, 3.0, 4.0, 3.0]
        let holdTime = durations[step]

        let hold = SKAction.wait(forDuration: holdTime)
        let fadeOut = SKAction.fadeOut(withDuration: 0.15)
        let advance = SKAction.run { [weak self] in
            self?.showStep(step + 1)
        }
        card.run(SKAction.sequence([appear, hold, fadeOut, advance]), withKey: "tutorialStep")
    }

    // MARK: - Callout Card Builder

    func buildCalloutCard(for step: Int) -> SKNode {
        guard let scene = gameScene else { return SKNode() }

        let container = SKNode()
        let cardW: CGFloat = 320
        let cardH: CGFloat = 130

        // Card position based on step
        let centerX = scene.frame.midX
        let centerY = scene.frame.midY

        switch step {
        case 1: // CLIMB — near top
            container.position = CGPoint(x: centerX, y: centerY + 60)
        case 2: // COLLECT — slightly above center
            container.position = CGPoint(x: centerX, y: centerY + 40)
        case 4: // ENEMIES — slightly below center
            container.position = CGPoint(x: centerX, y: centerY - 20)
        default: // MOVE, DIG — center
            container.position = CGPoint(x: centerX, y: centerY)
        }

        // Background panel
        let bg = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 12)
        bg.fillColor = UIColor(hex: "#0a1628").withAlphaComponent(0.95)
        bg.strokeColor = UIColor(hex: "#2dd4bf")
        bg.lineWidth = 1.5
        container.addChild(bg)

        // Content based on step
        let titles = ["MOVE", "CLIMB", "COLLECT", "DIG", "ENEMIES"]
        let bodies = [
            "Hold and drag anywhere\non screen to move",
            "Swipe up or down\non ladders to climb",
            "Grab all orbs to\ncomplete the level",
            "Double tap LEFT to dig left\nDouble tap RIGHT to dig right",
            "Avoid them — or dig\nholes to trap them"
        ]

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = titles[step]
        title.fontSize = 18
        title.fontColor = UIColor(hex: "#2dd4bf")
        title.position = CGPoint(x: 0, y: cardH / 2 - 32)
        title.horizontalAlignmentMode = .center
        container.addChild(title)

        // Body text (multiline)
        let bodyLines = bodies[step].split(separator: "\n")
        for (i, line) in bodyLines.enumerated() {
            let bodyLabel = SKLabelNode(fontNamed: "Courier")
            bodyLabel.text = String(line)
            bodyLabel.fontSize = 13
            bodyLabel.fontColor = UIColor(hex: "#94a3b8")
            bodyLabel.position = CGPoint(x: 0, y: cardH / 2 - 55 - CGFloat(i) * 18)
            bodyLabel.horizontalAlignmentMode = .center
            container.addChild(bodyLabel)
        }

        // Step-specific icon/animation
        addIconForStep(step, to: container, cardW: cardW, cardH: cardH)

        // Step indicator dots
        let dotY = -cardH / 2 + 14
        let dotSpacing: CGFloat = 14
        let totalDotsW = CGFloat(totalSteps - 1) * dotSpacing
        let dotStartX = -totalDotsW / 2
        for i in 0..<(totalSteps - 1) {
            let dot = SKShapeNode(circleOfRadius: 3)
            dot.fillColor = i == step ? UIColor(hex: "#2dd4bf") : UIColor(hex: "#94a3b8").withAlphaComponent(0.3)
            dot.strokeColor = .clear
            dot.position = CGPoint(x: dotStartX + CGFloat(i) * dotSpacing, y: dotY)
            container.addChild(dot)
        }

        return container
    }

    // MARK: - Step Icons

    func addIconForStep(_ step: Int, to container: SKNode, cardW: CGFloat, cardH: CGFloat) {
        switch step {
        case 0:
            // MOVE — hand swipe arc icon
            let hand = SKLabelNode(fontNamed: "Courier-Bold")
            hand.text = "☞"
            hand.fontSize = 28
            hand.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.6)
            hand.position = CGPoint(x: -cardW / 2 + 40, y: -10)
            container.addChild(hand)

            let moveRight = SKAction.moveBy(x: 60, y: 0, duration: 0.8)
            moveRight.timingMode = .easeInEaseOut
            let moveLeft = SKAction.moveBy(x: -60, y: 0, duration: 0.8)
            moveLeft.timingMode = .easeInEaseOut
            hand.run(SKAction.repeatForever(SKAction.sequence([moveRight, moveLeft])))

        case 1:
            // CLIMB — upward arrow
            let arrow = SKLabelNode(fontNamed: "Courier-Bold")
            arrow.text = "▲"
            arrow.fontSize = 22
            arrow.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.7)
            arrow.position = CGPoint(x: cardW / 2 - 40, y: -5)
            container.addChild(arrow)

            let bob = SKAction.moveBy(x: 0, y: 8, duration: 0.5)
            bob.timingMode = .easeInEaseOut
            let bobDown = SKAction.moveBy(x: 0, y: -8, duration: 0.5)
            bobDown.timingMode = .easeInEaseOut
            arrow.run(SKAction.repeatForever(SKAction.sequence([bob, bobDown])))

        case 2:
            // COLLECT — gold orb pulsing
            let orb = SKShapeNode(circleOfRadius: 12)
            orb.fillColor = UIColor(hex: "#fde68a")
            orb.strokeColor = .clear
            orb.position = CGPoint(x: cardW / 2 - 40, y: -5)
            container.addChild(orb)

            let scaleUp = SKAction.scale(to: 1.3, duration: 0.4)
            scaleUp.timingMode = .easeInEaseOut
            let scaleDown = SKAction.scale(to: 1.0, duration: 0.4)
            scaleDown.timingMode = .easeInEaseOut
            orb.run(SKAction.repeatForever(SKAction.sequence([scaleUp, scaleDown])))

        case 3:
            // DIG — left/right zone indicators
            let leftZone = SKShapeNode(rectOf: CGSize(width: cardW / 2 - 20, height: 20), cornerRadius: 4)
            leftZone.fillColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.12)
            leftZone.strokeColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.3)
            leftZone.lineWidth = 1
            leftZone.position = CGPoint(x: -cardW / 4 + 5, y: -cardH / 2 + 35)
            container.addChild(leftZone)

            let leftArrow = SKLabelNode(fontNamed: "Courier-Bold")
            leftArrow.text = "◄ LEFT"
            leftArrow.fontSize = 9
            leftArrow.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.6)
            leftArrow.position = CGPoint(x: -cardW / 4 + 5, y: -cardH / 2 + 32)
            leftArrow.verticalAlignmentMode = .center
            container.addChild(leftArrow)

            let rightZone = SKShapeNode(rectOf: CGSize(width: cardW / 2 - 20, height: 20), cornerRadius: 4)
            rightZone.fillColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.12)
            rightZone.strokeColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.3)
            rightZone.lineWidth = 1
            rightZone.position = CGPoint(x: cardW / 4 - 5, y: -cardH / 2 + 35)
            container.addChild(rightZone)

            let rightArrow = SKLabelNode(fontNamed: "Courier-Bold")
            rightArrow.text = "RIGHT ►"
            rightArrow.fontSize = 9
            rightArrow.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.6)
            rightArrow.position = CGPoint(x: cardW / 4 - 5, y: -cardH / 2 + 32)
            rightArrow.verticalAlignmentMode = .center
            container.addChild(rightArrow)

        case 4:
            // ENEMIES — purple square flashing
            let enemy = SKSpriteNode(color: UIColor(hex: "#7c3aed"),
                                      size: CGSize(width: 22, height: 22))
            enemy.position = CGPoint(x: -cardW / 2 + 40, y: -5)
            container.addChild(enemy)

            let toRed = SKAction.colorize(with: UIColor(hex: "#ef4444"), colorBlendFactor: 1.0, duration: 0.4)
            let toPurple = SKAction.colorize(with: UIColor(hex: "#7c3aed"), colorBlendFactor: 1.0, duration: 0.4)
            enemy.run(SKAction.repeatForever(SKAction.sequence([toRed, toPurple])))

        default:
            break
        }
    }

    // MARK: - GO! Step (Step 6 / index 5)

    func showGoStep() {
        guard let scene = gameScene else { return }

        // Remove dim
        dimOverlay?.removeFromParent()
        dimOverlay = nil

        let goLabel = SKLabelNode(fontNamed: "Courier-Bold")
        goLabel.text = "GO!"
        goLabel.fontSize = 64
        goLabel.fontColor = UIColor(hex: "#2dd4bf")
        goLabel.position = CGPoint(x: scene.frame.midX, y: scene.frame.midY)
        goLabel.zPosition = 98
        goLabel.setScale(0.5)
        goLabel.alpha = 1.0
        addChild(goLabel)
        calloutNode = goLabel

        // Hide skip button during GO
        skipButton?.isHidden = true

        let scaleUp = SKAction.scale(to: 1.2, duration: 0.2)
        scaleUp.timingMode = .easeOut
        let scaleSettle = SKAction.scale(to: 1.0, duration: 0.15)
        scaleSettle.timingMode = .easeInEaseOut
        let hold = SKAction.wait(forDuration: 0.8)
        let fadeOut = SKAction.fadeOut(withDuration: 0.35)
        let done = SKAction.run { [weak self] in
            self?.complete()
        }

        goLabel.run(SKAction.sequence([scaleUp, scaleSettle, hold, fadeOut, done]))
    }

    // MARK: - Touch Handling

    func handleTouch(at location: CGPoint) -> Bool {
        let touchedNodes = nodes(at: location)
        for node in touchedNodes {
            let name = node.name ?? node.parent?.name ?? ""
            if name == "btn_tutorial_skip" {
                complete()
                return true
            }
        }
        // Tap anywhere advances to next step (cancel current animation)
        calloutNode?.removeAllActions()
        calloutNode?.removeFromParent()
        calloutNode = nil
        showStep(currentStep + 1)
        return true
    }
}
