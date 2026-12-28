//
//  LeaderboardScene.swift
//  PhantomGrid
//
//  Shows top 5 scores per level with a row of level tabs at the top.
//

import SpriteKit
import UIKit

// MARK: - Score Entry Model

struct ScoreEntry: Codable {
    let name: String
    let score: Int
    let time: Double
}

class LeaderboardScene: SKScene {

    var theme: Theme = .phantomGrid
    var selectedLevel: Int = 1
    var contentNode: SKNode!

    override func didMove(to view: SKView) {
        loadTheme()
        backgroundColor = theme.skyColor
        contentNode = SKNode()
        addChild(contentNode)
        buildLayout()
    }

    func loadTheme() {
        theme = .phantomGrid
    }

    func buildLayout() {
        contentNode.removeAllChildren()

        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "LEADERBOARD"
        title.fontSize = 22
        title.fontColor = theme.ladderColor
        title.position = CGPoint(x: frame.midX, y: frame.height - safeTop - 50)
        contentNode.addChild(title)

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
        contentNode.addChild(backBtn)

        // Level tab row
        let tabY = frame.height - safeTop - 90
        let tabWidth: CGFloat = max(20, (frame.width - 30) / 15)

        for i in 1...15 {
            let tab = SKNode()
            tab.name = "tab_\(i)"
            let x = 15 + CGFloat(i - 1) * tabWidth + tabWidth / 2
            tab.position = CGPoint(x: x, y: tabY)

            let bg = SKShapeNode(rectOf: CGSize(width: tabWidth - 2, height: 24), cornerRadius: 4)
            bg.fillColor = i == selectedLevel ? theme.ladderColor : UIColor(hex: "#1e293b")
            bg.strokeColor = .clear
            tab.addChild(bg)

            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = "\(i)"
            label.fontSize = 10
            label.fontColor = i == selectedLevel ? UIColor(hex: "#020617") : theme.goldColor.withAlphaComponent(0.5)
            label.verticalAlignmentMode = .center
            tab.addChild(label)

            contentNode.addChild(tab)
        }

        // Level name
        let levelNameLabel = SKLabelNode(fontNamed: "Courier-Bold")
        let nameIdx = (selectedLevel - 1) % levelNames.count
        levelNameLabel.text = "LEVEL \(selectedLevel) — \(levelNames[nameIdx])"
        levelNameLabel.fontSize = 13
        levelNameLabel.fontColor = theme.goldColor
        levelNameLabel.position = CGPoint(x: frame.midX, y: tabY - 30)
        contentNode.addChild(levelNameLabel)

        // Load scores
        let scores = loadScores(forLevel: selectedLevel)

        if scores.isEmpty {
            let emptyLabel = SKLabelNode(fontNamed: "Courier-Bold")
            emptyLabel.text = "NO SCORES YET"
            emptyLabel.fontSize = 14
            emptyLabel.fontColor = theme.goldColor.withAlphaComponent(0.4)
            emptyLabel.position = CGPoint(x: frame.midX, y: frame.midY)
            contentNode.addChild(emptyLabel)

            let subLabel = SKLabelNode(fontNamed: "Courier-Bold")
            subLabel.text = "BE THE FIRST"
            subLabel.fontSize = 11
            subLabel.fontColor = theme.goldColor.withAlphaComponent(0.3)
            subLabel.position = CGPoint(x: frame.midX, y: frame.midY - 25)
            contentNode.addChild(subLabel)
        } else {
            // Header
            let headerY = tabY - 60
            let headers = ["#", "NAME", "SCORE", "TIME"]
            let headerXs: [CGFloat] = [40, 90, 180, 280]

            for (i, text) in headers.enumerated() {
                let h = SKLabelNode(fontNamed: "Courier-Bold")
                h.text = text
                h.fontSize = 10
                h.fontColor = theme.goldColor.withAlphaComponent(0.4)
                h.horizontalAlignmentMode = .left
                h.position = CGPoint(x: headerXs[i], y: headerY)
                contentNode.addChild(h)
            }

            // Score rows
            for (index, entry) in scores.enumerated() {
                let rowY = headerY - CGFloat(index + 1) * 30
                let isGold = index == 0
                let color: UIColor = isGold ? theme.goldColor : .white

                let rank = SKLabelNode(fontNamed: "Courier-Bold")
                rank.text = "#\(index + 1)"
                rank.fontSize = 13
                rank.fontColor = color
                rank.horizontalAlignmentMode = .left
                rank.position = CGPoint(x: headerXs[0], y: rowY)
                contentNode.addChild(rank)

                let name = SKLabelNode(fontNamed: "Courier-Bold")
                name.text = entry.name
                name.fontSize = 13
                name.fontColor = color
                name.horizontalAlignmentMode = .left
                name.position = CGPoint(x: headerXs[1], y: rowY)
                contentNode.addChild(name)

                let scoreLabel = SKLabelNode(fontNamed: "Courier-Bold")
                scoreLabel.text = "\(entry.score)"
                scoreLabel.fontSize = 13
                scoreLabel.fontColor = color
                scoreLabel.horizontalAlignmentMode = .left
                scoreLabel.position = CGPoint(x: headerXs[2], y: rowY)
                contentNode.addChild(scoreLabel)

                let timeLabel = SKLabelNode(fontNamed: "Courier-Bold")
                timeLabel.text = String(format: "%.1fs", entry.time)
                timeLabel.fontSize = 13
                timeLabel.fontColor = color.withAlphaComponent(0.6)
                timeLabel.horizontalAlignmentMode = .left
                timeLabel.position = CGPoint(x: headerXs[3], y: rowY)
                contentNode.addChild(timeLabel)
            }
        }
    }

    // MARK: - Score Storage

    static func loadScores(forLevel level: Int) -> [ScoreEntry] {
        guard let data = UserDefaults.standard.data(forKey: "pg_scores_L\(level)") else { return [] }
        return (try? JSONDecoder().decode([ScoreEntry].self, from: data)) ?? []
    }

    func loadScores(forLevel level: Int) -> [ScoreEntry] {
        return LeaderboardScene.loadScores(forLevel: level)
    }

    static func saveScores(_ scores: [ScoreEntry], forLevel level: Int) {
        let sorted = scores.sorted { $0.score > $1.score }
        let top5 = Array(sorted.prefix(5))
        if let data = try? JSONEncoder().encode(top5) {
            UserDefaults.standard.set(data, forKey: "pg_scores_L\(level)")
        }
    }

    static func qualifiesForLeaderboard(score: Int, forLevel level: Int) -> Bool {
        let existing = loadScores(forLevel: level)
        if existing.count < 5 { return true }
        return score > (existing.last?.score ?? 0)
    }

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let touchedNodes = nodes(at: location)

        for node in touchedNodes {
            let name = node.name ?? node.parent?.name ?? ""

            if name == "btn_back" {
                goToMainMenu()
                return
            }

            if name.hasPrefix("tab_") {
                if let num = Int(name.replacingOccurrences(of: "tab_", with: "")) {
                    selectedLevel = num
                    buildLayout()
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
}
