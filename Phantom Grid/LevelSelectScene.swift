//
//  LevelSelectScene.swift
//  PhantomGrid
//
//  5x3 grid of level buttons showing level number, name, best score, and stars.
//

import SpriteKit
import UIKit

class LevelSelectScene: SKScene {

    var theme: Theme = .phantomGrid
    var unlockedLevel: Int = 1

    override func didMove(to view: SKView) {
        loadTheme()
        backgroundColor = theme.skyColor
        buildLayout()
    }

    func loadTheme() {
        theme = .phantomGrid
        let raw = UserDefaults.standard.integer(forKey: "pg_unlocked")
        unlockedLevel = max(1, raw)
    }

    func starsForLevel(_ levelNum: Int) -> Int {
        let best = UserDefaults.standard.integer(forKey: "pg_best_L\(levelNum)")
        if best <= 0 { return 0 }
        if best >= 2000 { return 3 }
        if best >= 1000 { return 2 }
        return 1
    }

    func buildLayout() {
        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "SELECT LEVEL"
        title.fontSize = 22
        title.fontColor = theme.ladderColor
        title.position = CGPoint(x: frame.midX, y: frame.height - safeTop - 50)
        addChild(title)

        // Back button
        let backBtn = SKNode()
        backBtn.name = "btn_back"
        backBtn.position = CGPoint(x: 50, y: frame.height - safeTop - 50)

        let backLabel = SKLabelNode(fontNamed: "Courier-Bold")
        backLabel.text = "< BACK"
        backLabel.fontSize = 14
        backLabel.fontColor = theme.goldColor
        backLabel.horizontalAlignmentMode = .left
        backLabel.verticalAlignmentMode = .center
        backBtn.addChild(backLabel)
        addChild(backBtn)

        // 5 columns x 3 rows grid of level buttons
        let gridCols = 5
        let btnSize: CGFloat = min((frame.width - 60) / CGFloat(gridCols), 80)
        let btnGap: CGFloat = 8
        let totalGridW = CGFloat(gridCols) * btnSize + CGFloat(gridCols - 1) * btnGap
        let startX = (frame.width - totalGridW) / 2 + btnSize / 2
        let startY = frame.height - safeTop - 110

        for i in 0..<15 {
            let col = i % gridCols
            let row = i / gridCols
            let levelNum = i + 1
            let isUnlocked = levelNum <= unlockedLevel
            let isCurrent = levelNum == unlockedLevel

            let x = startX + CGFloat(col) * (btnSize + btnGap)
            let y = startY - CGFloat(row) * (btnSize + 30 + btnGap)

            let btn = makeLevelButton(
                levelNum: levelNum,
                btnSize: btnSize,
                isUnlocked: isUnlocked,
                isCurrent: isCurrent
            )
            btn.position = CGPoint(x: x, y: y)
            btn.name = isUnlocked ? "level_\(levelNum)" : "locked_\(levelNum)"
            addChild(btn)
        }
    }

    func makeLevelButton(levelNum: Int, btnSize: CGFloat, isUnlocked: Bool, isCurrent: Bool) -> SKNode {
        let container = SKNode()

        let bg = SKShapeNode(rectOf: CGSize(width: btnSize, height: btnSize + 30), cornerRadius: 8)
        if isUnlocked {
            bg.fillColor = UIColor(hex: "#0f172a")
            bg.strokeColor = isCurrent ? theme.goldColor : theme.ladderColor
            bg.lineWidth = isCurrent ? 2.5 : 1.5
        } else {
            bg.fillColor = UIColor(hex: "#0a0f1a")
            bg.strokeColor = theme.goldColor.withAlphaComponent(0.2)
            bg.lineWidth = 1
        }
        container.addChild(bg)

        if isUnlocked {
            // Level number
            let numLabel = SKLabelNode(fontNamed: "Courier-Bold")
            numLabel.text = "\(levelNum)"
            numLabel.fontSize = isCurrent ? 22 : 20
            numLabel.fontColor = isCurrent ? theme.goldColor : theme.ladderColor
            numLabel.verticalAlignmentMode = .center
            numLabel.position = CGPoint(x: 0, y: 10)
            container.addChild(numLabel)

            // Level name
            let nameLabel = SKLabelNode(fontNamed: "Courier-Bold")
            let nameIdx = (levelNum - 1) % levelNames.count
            nameLabel.text = levelNames[nameIdx]
            nameLabel.fontSize = 6
            nameLabel.fontColor = theme.goldColor.withAlphaComponent(0.5)
            nameLabel.verticalAlignmentMode = .center
            nameLabel.position = CGPoint(x: 0, y: -8)
            container.addChild(nameLabel)

            // Best score
            let best = UserDefaults.standard.integer(forKey: "pg_best_L\(levelNum)")
            if best > 0 {
                let bestLabel = SKLabelNode(fontNamed: "Courier-Bold")
                bestLabel.text = "\(best)"
                bestLabel.fontSize = 7
                bestLabel.fontColor = theme.goldColor.withAlphaComponent(0.4)
                bestLabel.verticalAlignmentMode = .center
                bestLabel.position = CGPoint(x: 0, y: -20)
                container.addChild(bestLabel)
            }

            // Stars
            let stars = starsForLevel(levelNum)
            if stars > 0 {
                let starText = String(repeating: "★", count: stars) + String(repeating: "☆", count: 3 - stars)
                let starLabel = SKLabelNode(fontNamed: "Courier-Bold")
                starLabel.text = starText
                starLabel.fontSize = 8
                starLabel.fontColor = theme.goldColor
                starLabel.verticalAlignmentMode = .center
                starLabel.position = CGPoint(x: 0, y: -(btnSize / 2 + 8))
                container.addChild(starLabel)
            }
        } else {
            // Locked
            let lockLabel = SKLabelNode(fontNamed: "Courier-Bold")
            lockLabel.text = "LOCKED"
            lockLabel.fontSize = 8
            lockLabel.fontColor = theme.goldColor.withAlphaComponent(0.3)
            lockLabel.verticalAlignmentMode = .center
            container.addChild(lockLabel)
        }

        return container
    }

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let touchedNodes = nodes(at: location)

        for node in touchedNodes {
            let name = node.name ?? node.parent?.name ?? ""

            if name == "btn_back" {
                HapticManager.shared.buttonTap()
                goToMainMenu()
                return
            }

            if name.hasPrefix("level_") {
                if let num = Int(name.replacingOccurrences(of: "level_", with: "")) {
                    HapticManager.shared.buttonTap()
                    startGame(fromLevel: num - 1)
                    return
                }
            }
        }
    }

    func goToMainMenu() {
        guard let view = self.view else { return }
        let menu = MainMenuScene(size: view.bounds.size)
        menu.scaleMode = .resizeFill
        view.presentScene(menu, transition: SKTransition.fade(withDuration: 0.4))
    }

    func startGame(fromLevel level: Int) {
        guard let view = self.view else { return }
        let game = GameScene(size: view.bounds.size)
        game.scaleMode = .resizeFill
        game.currentLevel = level
        view.presentScene(game, transition: SKTransition.fade(withDuration: 0.4))
    }
}
