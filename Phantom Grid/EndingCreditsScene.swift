//
//  EndingCreditsScene.swift
//  Phantom Grid
//
//  Star Wars-style scrolling credits shown after beating Level 15.
//

import SpriteKit

class EndingCreditsScene: SKScene {

    private var theme: Theme { .phantomGrid }

    private var creditsNode: SKNode!
    private var didSkip = false
    private let scrollSpeed: CGFloat = 100 // points per second

    // Final score passed from GameScene
    var finalScore: Int = 0
    // When true, skip/complete goes to MainMenuScene
    var returnToMenu: Bool = false

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(hex: "#020617")
        buildCredits()
        // Start credits music with a brief delay for fade transition
        MusicManager.shared.stopAll(fadeOut: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            MusicManager.shared.playCredits()
        }
    }

    // MARK: - Build Credits

    private func buildCredits() {
        creditsNode = SKNode()
        creditsNode.position = CGPoint(x: frame.midX, y: -20)
        addChild(creditsNode)

        var y: CGFloat = 0
        let lineGap: CGFloat = 28
        let sectionGap: CGFloat = 50

        // --- CONGRATULATIONS ---
        y += addLine("CONGRATULATIONS", fontSize: 28, color: theme.goldColor, y: y, bold: true)
        y += lineGap
        y += addLine("YOU CONQUERED THE PHANTOM GRID", fontSize: 14, color: .white, y: y)
        y += lineGap * 0.5
        y += addLine("FINAL SCORE: \(finalScore)", fontSize: 16, color: theme.goldColor, y: y, bold: true)

        y += sectionGap

        // --- LEVELS ---
        y += addLine("— 15 LEVELS —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        for (i, name) in levelNames.enumerated() {
            y += addLine("LEVEL \(i + 1): \(name)", fontSize: 12, color: .white, y: y)
            y += lineGap * 0.6
        }

        y += sectionGap

        // --- CREATIVE ---
        y += addLine("— CREATIVE —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        y += addLine("GAME DESIGNER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)
        y += lineGap
        y += addLine("LEVEL DESIGNER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)
        y += lineGap
        y += addLine("ART DIRECTOR", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)

        y += sectionGap

        // --- ENGINEERING ---
        y += addLine("— ENGINEERING —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        y += addLine("LEAD PROGRAMMER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)
        y += lineGap
        y += addLine("GAMEPLAY ENGINEER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)
        y += lineGap
        y += addLine("UI / UX ENGINEER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)

        y += sectionGap

        // --- AUDIO ---
        y += addLine("— AUDIO —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        y += addLine("SOUND DESIGN", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)
        y += lineGap
        y += addLine("MUSIC", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)

        y += sectionGap

        // --- PRODUCT ---
        y += addLine("— PRODUCT —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        y += addLine("PRODUCER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)
        y += lineGap
        y += addLine("QA TESTER", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)

        y += sectionGap

        // --- BRAND ---
        y += addLine("— BRAND —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        y += addLine("MARKETING", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.7), y: y)
        y += lineGap * 0.6
        y += addLine("JAAMI HASAN", fontSize: 16, color: .white, y: y, bold: true)

        y += sectionGap

        // --- BUILT WITH ---
        y += addLine("— BUILT WITH —", fontSize: 18, color: theme.ladderColor, y: y, bold: true)
        y += lineGap
        y += addLine("SWIFT & SPRITEKIT", fontSize: 14, color: .white, y: y)
        y += lineGap * 0.6
        y += addLine("XCODE", fontSize: 14, color: .white, y: y)

        y += sectionGap

        y += addLine("A COMPLETE ONE-PERSON STUDIO", fontSize: 14, color: theme.goldColor, y: y, bold: true)

        y += sectionGap

        y += addLine("AND TO EVERYONE WHO PLAYED.", fontSize: 12, color: .white, y: y)
        y += lineGap * 0.6
        y += addLine("THANK YOU.", fontSize: 16, color: theme.goldColor, y: y, bold: true)

        y += sectionGap * 1.5

        // --- PHANTOM GRID logo at end ---
        y += addLine("P H A N T O M   G R I D", fontSize: 22, color: theme.goldColor, y: y, bold: true)
        y += lineGap
        y += addLine("v1.0", fontSize: 12, color: theme.goldColor.withAlphaComponent(0.5), y: y)

        y += sectionGap * 2

        // Add "TAP TO CONTINUE" at the very end
        let tapLabel = SKLabelNode(fontNamed: "Courier-Bold")
        tapLabel.text = "TAP TO CONTINUE"
        tapLabel.fontSize = 14
        tapLabel.fontColor = theme.ladderColor
        tapLabel.position = CGPoint(x: 0, y: -y)
        tapLabel.name = "tap_continue"
        creditsNode.addChild(tapLabel)

        // Pulse the tap label
        let pulse = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.3, duration: 0.8),
            SKAction.fadeAlpha(to: 1.0, duration: 0.8)
        ])
        tapLabel.run(SKAction.repeatForever(pulse))

        y += 60

        // Start scrolling
        let totalDistance = y + frame.height
        let duration = TimeInterval(totalDistance / scrollSpeed)
        let scrollUp = SKAction.moveBy(x: 0, y: totalDistance, duration: duration)
        creditsNode.run(scrollUp, withKey: "scroll")

        // Add SKIP button at top-right
        let skipBtn = SKLabelNode(fontNamed: "Courier-Bold")
        skipBtn.text = "SKIP ▸"
        skipBtn.fontSize = 14
        skipBtn.fontColor = theme.ladderColor.withAlphaComponent(0.6)
        skipBtn.horizontalAlignmentMode = .right
        skipBtn.position = CGPoint(x: frame.maxX - 20, y: frame.maxY - 40)
        skipBtn.name = "btn_skip"
        skipBtn.zPosition = 10
        addChild(skipBtn)
    }

    @discardableResult
    private func addLine(_ text: String, fontSize: CGFloat, color: UIColor, y: CGFloat, bold: Bool = false) -> CGFloat {
        let label = SKLabelNode(fontNamed: bold ? "Courier-Bold" : "Courier")
        label.text = text
        label.fontSize = fontSize
        label.fontColor = color
        label.horizontalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: -y)
        creditsNode.addChild(label)
        return fontSize + 4
    }

    // MARK: - Touch

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let nodes = self.nodes(at: location)

        for node in nodes {
            if node.name == "btn_skip" {
                goToMainMenu()
                return
            }
            if node.name == "tap_continue" {
                goToMainMenu()
                return
            }
        }
    }

    // MARK: - Navigation

    private func goToMainMenu() {
        guard !didSkip else { return }
        didSkip = true

        guard let view = self.view else { return }
        MusicManager.shared.stopAll(fadeOut: true)
        let menu = MainMenuScene(size: view.bounds.size)
        menu.scaleMode = .resizeFill
        view.presentScene(menu, transition: SKTransition.fade(withDuration: 0.5))
    }
}
