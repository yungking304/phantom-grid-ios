//
//  ObjectiveSlidesScene.swift
//  Phantom Grid
//
//  Shows 4 animated objective slides after the tutorial completes.
//  Each slide demonstrates a core game mechanic with looping animations.
//

import SpriteKit

class ObjectiveSlidesScene: SKScene {
    let theme = Theme.phantomGrid
    var currentSlide = 0
    let totalSlides = 4
    var slideNode: SKNode?

    // Tile size for demo animations (scaled down)
    let demoTileSize: CGFloat = 18

    override func didMove(to view: SKView) {
        backgroundColor = theme.skyColor
        showSlide(0)
    }

    // MARK: - Navigation

    func showSlide(_ index: Int) {
        currentSlide = index
        slideNode?.removeFromParent()

        let node = SKNode()
        node.alpha = 0

        switch index {
        case 0: buildSlide0(node)
        case 1: buildSlide1(node)
        case 2: buildSlide2(node)
        case 3: buildSlide3(node)
        default: startGame()
        }

        // Add progress dots
        addProgressDots(to: node)

        // Add skip button
        addSkipButton(to: node)

        // Add "TAP TO CONTINUE" on slides 0-2
        if index < totalSlides - 1 {
            addTapToContinue(to: node)
        }

        addChild(node)
        slideNode = node
        node.run(SKAction.fadeIn(withDuration: 0.3))
    }

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = self.nodes(at: location)

        for node in tappedNodes {
            let name = node.name ?? node.parent?.name ?? ""
            if name == "btn_skip" {
                startGame()
                return
            }
            if name == "btn_start" {
                startGame()
                return
            }
        }

        // Tap anywhere advances on slides 0-2
        if currentSlide < totalSlides - 1 {
            showSlide(currentSlide + 1)
        }
    }

    // MARK: - Start Game

    func startGame() {
        UserDefaults.standard.set(true, forKey: "pg_objectives_seen")
        guard let view = self.view else { return }
        let game = GameScene(size: view.bounds.size)
        game.scaleMode = .resizeFill
        game.currentLevel = 0
        MusicManager.shared.playGame()
        view.presentScene(game, transition: SKTransition.fade(withDuration: 0.5))
    }

    // MARK: - Common UI Helpers

    func addProgressDots(to node: SKNode) {
        let safeBottom = view?.safeAreaInsets.bottom ?? 0
        let dotY = safeBottom + 24
        let dotSpacing: CGFloat = 18
        let totalW = CGFloat(totalSlides) * dotSpacing
        let startX = frame.midX - totalW / 2

        for i in 0..<totalSlides {
            let dot = SKShapeNode(circleOfRadius: 4)
            dot.fillColor = i == currentSlide ? UIColor(hex: "#2dd4bf") : UIColor(hex: "#334155")
            dot.strokeColor = .clear
            dot.position = CGPoint(x: startX + CGFloat(i) * dotSpacing, y: dotY)
            node.addChild(dot)
        }
    }

    func addSkipButton(to node: SKNode) {
        let safeTop = view?.safeAreaInsets.top ?? 54
        let skip = SKLabelNode(fontNamed: "Courier-Bold")
        skip.text = "SKIP"
        skip.fontSize = 13
        skip.fontColor = UIColor(hex: "#475569")
        skip.horizontalAlignmentMode = .right
        skip.position = CGPoint(x: frame.width - 20, y: frame.height - safeTop - 20)
        skip.name = "btn_skip"
        node.addChild(skip)
    }

    func addTapToContinue(to node: SKNode) {
        let safeBottom = view?.safeAreaInsets.bottom ?? 0
        let label = SKLabelNode(fontNamed: "Courier")
        label.text = "TAP TO CONTINUE"
        label.fontSize = 12
        label.fontColor = UIColor(hex: "#475569")
        label.position = CGPoint(x: frame.midX, y: safeBottom + 48)
        node.addChild(label)
    }

    /// Creates the animation area box: dark bg with teal border
    func makeAnimationBox() -> (container: SKNode, boxWidth: CGFloat, boxHeight: CGFloat) {
        let boxWidth: CGFloat = 300
        let boxHeight: CGFloat = 140
        let container = SKNode()
        container.position = CGPoint(x: frame.midX, y: frame.midY + 10)

        let bg = SKShapeNode(rectOf: CGSize(width: boxWidth, height: boxHeight), cornerRadius: 8)
        bg.fillColor = UIColor(hex: "#0f172a")
        bg.strokeColor = UIColor(hex: "#2dd4bf")
        bg.lineWidth = 1
        container.addChild(bg)

        return (container, boxWidth, boxHeight)
    }

    // MARK: - SLIDE 0: Collect All Gems

    func buildSlide0(_ node: SKNode) {
        let safeTop = view?.safeAreaInsets.top ?? 54

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "COLLECT ALL GEMS"
        title.fontSize = 26
        title.fontColor = UIColor(hex: "#fde68a")
        title.position = CGPoint(x: frame.midX, y: frame.height - safeTop - 60)
        node.addChild(title)

        // Animation box
        let (container, boxWidth, boxHeight) = makeAnimationBox()
        node.addChild(container)

        // Platform: 12 bricks across center
        let tileCount = 12
        let platformY: CGFloat = -boxHeight / 2 + demoTileSize / 2 + 10
        let platformStartX: CGFloat = -CGFloat(tileCount) * demoTileSize / 2 + demoTileSize / 2

        for i in 0..<tileCount {
            let brick = makeTileNode(tile: .brick, theme: theme, tileSize: demoTileSize)
            brick.position = CGPoint(x: platformStartX + CGFloat(i) * demoTileSize, y: platformY)
            container.addChild(brick)
        }

        // 5 gold orbs evenly across platform
        let goldPositions: [Int] = [2, 4, 6, 8, 10]
        let goldY = platformY + demoTileSize
        var goldNodes: [SKNode] = []
        for idx in goldPositions {
            let gold = makeTileNode(tile: .gold, theme: theme, tileSize: demoTileSize)
            gold.position = CGPoint(x: platformStartX + CGFloat(idx) * demoTileSize, y: goldY)
            gold.name = "gold_\(idx)"
            container.addChild(gold)
            goldNodes.append(gold)
        }

        // Player
        let player = makePlayerSprite(theme: theme, tileSize: demoTileSize)
        player.setScale(0.8)
        let playerStartX = platformStartX
        player.position = CGPoint(x: playerStartX, y: goldY)
        container.addChild(player)

        // Score label top-right of box
        let scoreLabel = SKLabelNode(fontNamed: "Courier-Bold")
        scoreLabel.text = "0"
        scoreLabel.fontSize = 12
        scoreLabel.fontColor = UIColor(hex: "#fde68a")
        scoreLabel.horizontalAlignmentMode = .right
        scoreLabel.position = CGPoint(x: boxWidth / 2 - 10, y: boxHeight / 2 - 20)
        container.addChild(scoreLabel)

        // Level clear label (hidden initially)
        let clearLabel = SKLabelNode(fontNamed: "Courier-Bold")
        clearLabel.text = "LEVEL CLEAR!"
        clearLabel.fontSize = 14
        clearLabel.fontColor = UIColor(hex: "#fde68a")
        clearLabel.alpha = 0
        clearLabel.position = CGPoint(x: 0, y: 10)
        clearLabel.name = "clearLabel"
        container.addChild(clearLabel)

        // Build the animation sequence
        let moveSpeed: TimeInterval = 0.4
        var actions: [SKAction] = []
        var runningScore = 0

        for (i, goldIdx) in goldPositions.enumerated() {
            let targetX = platformStartX + CGFloat(goldIdx) * demoTileSize
            let moveAction = SKAction.moveTo(x: targetX, duration: moveSpeed)
            moveAction.timingMode = .easeInEaseOut

            let collectAction = SKAction.run { [weak self] in
                guard self != nil else { return }
                runningScore += 100
                scoreLabel.text = "\(runningScore)"
                let gn = goldNodes[i]
                gn.run(SKAction.group([
                    SKAction.scale(to: 1.5, duration: 0.15),
                    SKAction.fadeOut(withDuration: 0.15)
                ])) {
                    gn.removeFromParent()
                }
            }
            actions.append(moveAction)
            actions.append(collectAction)
            actions.append(SKAction.wait(forDuration: 0.15))
        }

        // Level clear flash
        actions.append(SKAction.run {
            clearLabel.alpha = 1
            clearLabel.setScale(0.5)
            clearLabel.run(SKAction.scale(to: 1.0, duration: 0.3))
        })
        actions.append(SKAction.wait(forDuration: 1.0))
        actions.append(SKAction.run {
            clearLabel.alpha = 0
        })
        actions.append(SKAction.wait(forDuration: 0.5))

        // Reset
        actions.append(SKAction.run { [weak self] in
            guard let self = self else { return }
            runningScore = 0
            scoreLabel.text = "0"
            player.position = CGPoint(x: playerStartX, y: goldY)
            // Re-add gold nodes
            goldNodes.removeAll()
            for idx in goldPositions {
                let gold = makeTileNode(tile: .gold, theme: self.theme, tileSize: self.demoTileSize)
                gold.position = CGPoint(x: platformStartX + CGFloat(idx) * self.demoTileSize, y: goldY)
                container.addChild(gold)
                goldNodes.append(gold)
            }
        })
        actions.append(SKAction.wait(forDuration: 1.0))

        player.run(SKAction.repeatForever(SKAction.sequence(actions)))

        // Description text below box
        let desc1 = SKLabelNode(fontNamed: "Courier")
        desc1.text = "Walk over every gold orb"
        desc1.fontSize = 16
        desc1.fontColor = UIColor(hex: "#f8fafc")
        desc1.position = CGPoint(x: frame.midX, y: frame.midY - 100)
        node.addChild(desc1)

        let desc2 = SKLabelNode(fontNamed: "Courier")
        desc2.text = "Collect ALL of them to advance!"
        desc2.fontSize = 16
        desc2.fontColor = UIColor(hex: "#2dd4bf")
        desc2.position = CGPoint(x: frame.midX, y: frame.midY - 125)
        node.addChild(desc2)
    }

    // MARK: - SLIDE 1: Trap Enemies

    func buildSlide1(_ node: SKNode) {
        let safeTop = view?.safeAreaInsets.top ?? 54

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "TRAP ENEMIES!"
        title.fontSize = 24
        title.fontColor = UIColor(hex: "#2dd4bf")
        title.position = CGPoint(x: frame.midX, y: frame.height - safeTop - 60)
        node.addChild(title)

        // Animation box
        let (container, _, boxHeight) = makeAnimationBox()
        node.addChild(container)

        // Platform across center
        let tileCount = 14
        let platformY: CGFloat = -boxHeight / 2 + demoTileSize / 2 + 20
        let platformStartX: CGFloat = -CGFloat(tileCount) * demoTileSize / 2 + demoTileSize / 2

        // Build platform bricks (we need to track the dig target)
        let digBrickIndex = 5 // brick below+right of player that will be dug
        var brickNodes: [SKNode] = []
        for i in 0..<tileCount {
            let brick = makeTileNode(tile: .brick, theme: theme, tileSize: demoTileSize)
            brick.position = CGPoint(x: platformStartX + CGFloat(i) * demoTileSize, y: platformY)
            container.addChild(brick)
            brickNodes.append(brick)
        }

        // Player on left side
        let playerNode = makePlayerSprite(theme: theme, tileSize: demoTileSize)
        playerNode.setScale(0.8)
        let playerStartX = platformStartX + 3 * demoTileSize
        let entityY = platformY + demoTileSize
        playerNode.position = CGPoint(x: playerStartX, y: entityY)
        container.addChild(playerNode)

        // Enemy on right side
        let enemyNode = makeEnemySprite(theme: theme, tileSize: demoTileSize)
        enemyNode.setScale(0.8)
        let enemyStartX = platformStartX + 11 * demoTileSize
        enemyNode.position = CGPoint(x: enemyStartX, y: entityY)
        container.addChild(enemyNode)

        let digBrickX = platformStartX + CGFloat(digBrickIndex) * demoTileSize
        let holeY = platformY - demoTileSize / 2

        // Animation sequence
        var actions: [SKAction] = []

        // Enemy walks toward player
        actions.append(SKAction.run {
            enemyNode.run(SKAction.moveTo(x: digBrickX + self.demoTileSize * 2, duration: 1.5))
        })
        actions.append(SKAction.wait(forDuration: 0.5))

        // Player digs - brick disappears
        actions.append(SKAction.run {
            let brick = brickNodes[digBrickIndex]
            brick.run(SKAction.sequence([
                SKAction.scale(to: 0, duration: 0.2),
                SKAction.run { brick.isHidden = true }
            ]))
        })
        actions.append(SKAction.wait(forDuration: 1.2))

        // Enemy walks into hole and falls
        actions.append(SKAction.run {
            enemyNode.run(SKAction.sequence([
                SKAction.moveTo(x: digBrickX, duration: 0.4),
                SKAction.moveTo(y: holeY, duration: 0.2)
            ]))
        })
        actions.append(SKAction.wait(forDuration: 0.8))

        // Player walks over the trapped enemy
        actions.append(SKAction.run {
            playerNode.run(SKAction.sequence([
                SKAction.moveTo(x: digBrickX, duration: 0.5),
                SKAction.moveTo(x: digBrickX + self.demoTileSize * 2, duration: 0.5)
            ]))
        })

        // +200 popup
        actions.append(SKAction.wait(forDuration: 0.3))
        actions.append(SKAction.run {
            let popup = SKLabelNode(fontNamed: "Courier-Bold")
            popup.text = "+200"
            popup.fontSize = 14
            popup.fontColor = UIColor(hex: "#fde68a")
            popup.position = CGPoint(x: digBrickX, y: entityY + self.demoTileSize)
            popup.setScale(0.5)
            container.addChild(popup)
            popup.run(SKAction.sequence([
                SKAction.group([
                    SKAction.scale(to: 1.0, duration: 0.2),
                    SKAction.moveBy(x: 0, y: 20, duration: 0.8),
                    SKAction.sequence([
                        SKAction.wait(forDuration: 0.5),
                        SKAction.fadeOut(withDuration: 0.3)
                    ])
                ]),
                SKAction.removeFromParent()
            ]))
        })
        actions.append(SKAction.wait(forDuration: 1.5))

        // Reset
        actions.append(SKAction.run {
            playerNode.position = CGPoint(x: playerStartX, y: entityY)
            enemyNode.position = CGPoint(x: enemyStartX, y: entityY)
            let brick = brickNodes[digBrickIndex]
            brick.isHidden = false
            brick.setScale(1.0)
        })
        actions.append(SKAction.wait(forDuration: 1.0))

        container.run(SKAction.repeatForever(SKAction.sequence(actions)))

        // Description text below box
        let desc1 = SKLabelNode(fontNamed: "Courier")
        desc1.text = "Dig holes to trap enemies"
        desc1.fontSize = 16
        desc1.fontColor = UIColor(hex: "#f8fafc")
        desc1.position = CGPoint(x: frame.midX, y: frame.midY - 100)
        node.addChild(desc1)

        let desc2 = SKLabelNode(fontNamed: "Courier")
        desc2.text = "Walk OVER trapped enemies!"
        desc2.fontSize = 16
        desc2.fontColor = UIColor(hex: "#fde68a")
        desc2.position = CGPoint(x: frame.midX, y: frame.midY - 125)
        node.addChild(desc2)

        let desc3 = SKLabelNode(fontNamed: "Courier")
        desc3.text = "Don't touch free enemies!"
        desc3.fontSize = 14
        desc3.fontColor = UIColor(hex: "#f87171")
        desc3.position = CGPoint(x: frame.midX, y: frame.midY - 148)
        node.addChild(desc3)
    }

    // MARK: - SLIDE 2: Ladder Assist

    func buildSlide2(_ node: SKNode) {
        let safeTop = view?.safeAreaInsets.top ?? 54

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "LADDER ASSIST"
        title.fontSize = 24
        title.fontColor = UIColor(hex: "#2dd4bf")
        title.position = CGPoint(x: frame.midX, y: frame.height - safeTop - 60)
        node.addChild(title)

        // Animation box
        let (container, _, boxHeight) = makeAnimationBox()
        node.addChild(container)

        // Platform row across bottom of box
        let tileCount = 14
        let platformY: CGFloat = -boxHeight / 2 + demoTileSize / 2 + 10
        let platformStartX: CGFloat = -CGFloat(tileCount) * demoTileSize / 2 + demoTileSize / 2

        for i in 0..<tileCount {
            let brick = makeTileNode(tile: .brick, theme: theme, tileSize: demoTileSize)
            brick.position = CGPoint(x: platformStartX + CGFloat(i) * demoTileSize, y: platformY)
            container.addChild(brick)
        }

        // Ladder of 4 tiles in center
        let ladderX: CGFloat = 0
        let ladderBaseY = platformY + demoTileSize
        for i in 0..<4 {
            let ladderTile = makeTileNode(tile: .ladder, theme: theme, tileSize: demoTileSize)
            ladderTile.position = CGPoint(x: ladderX, y: ladderBaseY + CGFloat(i) * demoTileSize)
            container.addChild(ladderTile)
        }

        // Player starts 1 tile left of ladder
        let playerNode = makePlayerSprite(theme: theme, tileSize: demoTileSize)
        playerNode.setScale(0.8)
        let playerStartX = ladderX - demoTileSize * 2
        let playerStartY = platformY + demoTileSize
        playerNode.position = CGPoint(x: playerStartX, y: playerStartY)
        container.addChild(playerNode)

        // UP arrow indicator (pulsing)
        let arrowLabel = SKLabelNode(fontNamed: "Courier-Bold")
        arrowLabel.text = "UP"
        arrowLabel.fontSize = 11
        arrowLabel.fontColor = UIColor(hex: "#2dd4bf")
        arrowLabel.alpha = 0
        arrowLabel.position = CGPoint(x: ladderX, y: ladderBaseY + 4 * demoTileSize + 8)
        container.addChild(arrowLabel)

        // "ASSIST!" label
        let assistLabel = SKLabelNode(fontNamed: "Courier-Bold")
        assistLabel.text = "ASSIST!"
        assistLabel.fontSize = 14
        assistLabel.fontColor = UIColor(hex: "#2dd4bf")
        assistLabel.alpha = 0
        assistLabel.position = CGPoint(x: ladderX + demoTileSize * 4, y: ladderBaseY + 2 * demoTileSize)
        container.addChild(assistLabel)

        let ladderTopY = ladderBaseY + 3 * demoTileSize

        // Animation sequence
        var actions: [SKAction] = []

        // Show UP arrow pulsing
        actions.append(SKAction.run {
            arrowLabel.alpha = 1
            arrowLabel.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.3, duration: 0.4),
                SKAction.fadeAlpha(to: 1.0, duration: 0.4)
            ])), withKey: "pulse")
        })
        actions.append(SKAction.wait(forDuration: 0.5))

        // Player snaps to ladder column
        actions.append(SKAction.run {
            playerNode.run(SKAction.moveTo(x: ladderX, duration: 0.3))
        })
        actions.append(SKAction.wait(forDuration: 0.4))

        // Show ASSIST! label
        actions.append(SKAction.run {
            assistLabel.alpha = 1
            assistLabel.run(SKAction.sequence([
                SKAction.wait(forDuration: 0.8),
                SKAction.fadeOut(withDuration: 0.3)
            ]))
        })

        // Player climbs up
        actions.append(SKAction.run {
            playerNode.run(SKAction.moveTo(y: ladderTopY, duration: 1.0))
        })
        actions.append(SKAction.wait(forDuration: 1.2))

        // Hide arrow
        actions.append(SKAction.run {
            arrowLabel.removeAction(forKey: "pulse")
            arrowLabel.alpha = 0
        })
        actions.append(SKAction.wait(forDuration: 0.8))

        // Reset
        actions.append(SKAction.run {
            playerNode.position = CGPoint(x: playerStartX, y: playerStartY)
        })
        actions.append(SKAction.wait(forDuration: 1.0))

        container.run(SKAction.repeatForever(SKAction.sequence(actions)))

        // Description text below box
        let desc1 = SKLabelNode(fontNamed: "Courier")
        desc1.text = "Nearby ladders? Just press UP!"
        desc1.fontSize = 16
        desc1.fontColor = UIColor(hex: "#f8fafc")
        desc1.position = CGPoint(x: frame.midX, y: frame.midY - 100)
        node.addChild(desc1)

        let desc2 = SKLabelNode(fontNamed: "Courier")
        desc2.text = "Turn off in Settings for precise control"
        desc2.fontSize = 14
        desc2.fontColor = UIColor(hex: "#94a3b8")
        desc2.position = CGPoint(x: frame.midX, y: frame.midY - 125)
        node.addChild(desc2)
    }

    // MARK: - SLIDE 3: Clear the Stage

    func buildSlide3(_ node: SKNode) {
        let safeTop = view?.safeAreaInsets.top ?? 54

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "CLEAR THE STAGE!"
        title.fontSize = 28
        title.fontColor = UIColor(hex: "#2dd4bf")
        title.position = CGPoint(x: frame.midX, y: frame.height - safeTop - 60)
        node.addChild(title)

        // Animation box
        let (container, boxWidth, boxHeight) = makeAnimationBox()
        node.addChild(container)

        // Two platform rows (top and bottom of box)
        let tileCount = 14
        let bottomPlatformY: CGFloat = -boxHeight / 2 + demoTileSize / 2 + 10
        let topPlatformY: CGFloat = boxHeight / 2 - demoTileSize / 2 - 20
        let platformStartX: CGFloat = -CGFloat(tileCount) * demoTileSize / 2 + demoTileSize / 2

        // Bottom platform
        for i in 0..<tileCount {
            let brick = makeTileNode(tile: .brick, theme: theme, tileSize: demoTileSize)
            brick.position = CGPoint(x: platformStartX + CGFloat(i) * demoTileSize, y: bottomPlatformY)
            container.addChild(brick)
        }

        // Top platform
        for i in 0..<tileCount {
            let brick = makeTileNode(tile: .brick, theme: theme, tileSize: demoTileSize)
            brick.position = CGPoint(x: platformStartX + CGFloat(i) * demoTileSize, y: topPlatformY)
            container.addChild(brick)
        }

        // Two ladders connecting the platforms
        let ladder1X = platformStartX + 4 * demoTileSize
        let ladder2X = platformStartX + 10 * demoTileSize
        let ladderStartY = bottomPlatformY + demoTileSize
        let ladderTileCount = Int((topPlatformY - bottomPlatformY) / demoTileSize) - 1

        for i in 0..<ladderTileCount {
            let l1 = makeTileNode(tile: .ladder, theme: theme, tileSize: demoTileSize)
            l1.position = CGPoint(x: ladder1X, y: ladderStartY + CGFloat(i) * demoTileSize)
            container.addChild(l1)

            let l2 = makeTileNode(tile: .ladder, theme: theme, tileSize: demoTileSize)
            l2.position = CGPoint(x: ladder2X, y: ladderStartY + CGFloat(i) * demoTileSize)
            container.addChild(l2)
        }

        // 4 gold orbs scattered on platforms
        let goldPositions: [(x: CGFloat, y: CGFloat)] = [
            (platformStartX + 2 * demoTileSize, bottomPlatformY + demoTileSize),
            (platformStartX + 8 * demoTileSize, bottomPlatformY + demoTileSize),
            (platformStartX + 6 * demoTileSize, topPlatformY + demoTileSize),
            (platformStartX + 12 * demoTileSize, topPlatformY + demoTileSize)
        ]

        var goldNodes: [SKNode] = []
        for pos in goldPositions {
            let gold = makeTileNode(tile: .gold, theme: theme, tileSize: demoTileSize)
            gold.position = CGPoint(x: pos.x, y: pos.y)
            container.addChild(gold)
            goldNodes.append(gold)
        }

        // Counter label
        let counterLabel = SKLabelNode(fontNamed: "Courier-Bold")
        counterLabel.text = "0/4"
        counterLabel.fontSize = 12
        counterLabel.fontColor = UIColor(hex: "#f8fafc")
        counterLabel.horizontalAlignmentMode = .right
        counterLabel.position = CGPoint(x: boxWidth / 2 - 10, y: boxHeight / 2 - 20)
        container.addChild(counterLabel)

        // Stage clear label (hidden)
        let clearLabel = SKLabelNode(fontNamed: "Courier-Bold")
        clearLabel.text = "STAGE CLEAR!"
        clearLabel.fontSize = 14
        clearLabel.fontColor = UIColor(hex: "#fde68a")
        clearLabel.alpha = 0
        clearLabel.position = CGPoint(x: 0, y: 0)
        container.addChild(clearLabel)

        // Level 2 label (hidden)
        let nextLabel = SKLabelNode(fontNamed: "Courier-Bold")
        nextLabel.text = "LEVEL 2 →"
        nextLabel.fontSize = 12
        nextLabel.fontColor = UIColor(hex: "#2dd4bf")
        nextLabel.alpha = 0
        nextLabel.position = CGPoint(x: 0, y: -18)
        container.addChild(nextLabel)

        // White flash overlay (hidden)
        let flashOverlay = SKShapeNode(rectOf: CGSize(width: boxWidth, height: boxHeight), cornerRadius: 8)
        flashOverlay.fillColor = .white
        flashOverlay.strokeColor = .clear
        flashOverlay.alpha = 0
        flashOverlay.zPosition = 10
        container.addChild(flashOverlay)

        // Player
        let playerNode = makePlayerSprite(theme: theme, tileSize: demoTileSize)
        playerNode.setScale(0.8)
        let playerStartX = platformStartX + 1 * demoTileSize
        let bottomEntityY = bottomPlatformY + demoTileSize
        let topEntityY = topPlatformY + demoTileSize
        playerNode.position = CGPoint(x: playerStartX, y: bottomEntityY)
        playerNode.zPosition = 5
        container.addChild(playerNode)

        // Build animation
        var actions: [SKAction] = []

        // Collect gold 0 (bottom-left)
        actions.append(SKAction.run {
            playerNode.run(SKAction.moveTo(x: goldPositions[0].x, duration: 0.4))
        })
        actions.append(SKAction.wait(forDuration: 0.5))
        actions.append(SKAction.run {
            goldNodes[0].run(SKAction.group([
                SKAction.scale(to: 1.5, duration: 0.15),
                SKAction.fadeOut(withDuration: 0.15)
            ]))
            counterLabel.text = "1/4"
        })
        actions.append(SKAction.wait(forDuration: 0.3))

        // Move to ladder 1 and climb up
        actions.append(SKAction.run {
            playerNode.run(SKAction.sequence([
                SKAction.moveTo(x: ladder1X, duration: 0.4),
                SKAction.moveTo(y: topEntityY, duration: 0.6)
            ]))
        })
        actions.append(SKAction.wait(forDuration: 1.2))

        // Collect gold 2 (top-center)
        actions.append(SKAction.run {
            playerNode.run(SKAction.moveTo(x: goldPositions[2].x, duration: 0.4))
        })
        actions.append(SKAction.wait(forDuration: 0.5))
        actions.append(SKAction.run {
            goldNodes[2].run(SKAction.group([
                SKAction.scale(to: 1.5, duration: 0.15),
                SKAction.fadeOut(withDuration: 0.15)
            ]))
            counterLabel.text = "2/4"
        })
        actions.append(SKAction.wait(forDuration: 0.3))

        // Move to ladder 2 and climb down
        actions.append(SKAction.run {
            playerNode.run(SKAction.sequence([
                SKAction.moveTo(x: ladder2X, duration: 0.5),
                SKAction.moveTo(y: bottomEntityY, duration: 0.6)
            ]))
        })
        actions.append(SKAction.wait(forDuration: 1.3))

        // Collect gold 1 (bottom-right)
        actions.append(SKAction.run {
            playerNode.run(SKAction.moveTo(x: goldPositions[1].x, duration: 0.5))
        })
        actions.append(SKAction.wait(forDuration: 0.6))
        actions.append(SKAction.run {
            goldNodes[1].run(SKAction.group([
                SKAction.scale(to: 1.5, duration: 0.15),
                SKAction.fadeOut(withDuration: 0.15)
            ]))
            counterLabel.text = "3/4"
        })
        actions.append(SKAction.wait(forDuration: 0.3))

        // Move back up ladder 2 and collect gold 3 (top-right)
        actions.append(SKAction.run {
            playerNode.run(SKAction.sequence([
                SKAction.moveTo(x: ladder2X, duration: 0.4),
                SKAction.moveTo(y: topEntityY, duration: 0.6)
            ]))
        })
        actions.append(SKAction.wait(forDuration: 1.2))

        actions.append(SKAction.run {
            playerNode.run(SKAction.moveTo(x: goldPositions[3].x, duration: 0.4))
        })
        actions.append(SKAction.wait(forDuration: 0.5))
        actions.append(SKAction.run {
            goldNodes[3].run(SKAction.group([
                SKAction.scale(to: 1.5, duration: 0.15),
                SKAction.fadeOut(withDuration: 0.15)
            ]))
            counterLabel.text = "4/4"
        })
        actions.append(SKAction.wait(forDuration: 0.3))

        // Stage clear flash
        actions.append(SKAction.run {
            flashOverlay.run(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.4, duration: 0.1),
                SKAction.fadeAlpha(to: 0.0, duration: 0.3)
            ]))
            clearLabel.alpha = 1
            clearLabel.setScale(0.5)
            clearLabel.zPosition = 11
            clearLabel.run(SKAction.scale(to: 1.0, duration: 0.3))
        })
        actions.append(SKAction.wait(forDuration: 0.8))

        // Show "LEVEL 2 →"
        actions.append(SKAction.run {
            nextLabel.alpha = 1
            nextLabel.zPosition = 11
        })
        actions.append(SKAction.wait(forDuration: 1.2))

        // Reset
        actions.append(SKAction.run { [weak self] in
            guard let self = self else { return }
            clearLabel.alpha = 0
            nextLabel.alpha = 0
            counterLabel.text = "0/4"
            playerNode.position = CGPoint(x: playerStartX, y: bottomEntityY)

            // Re-add gold nodes
            for gn in goldNodes { gn.removeFromParent() }
            goldNodes.removeAll()
            for pos in goldPositions {
                let gold = makeTileNode(tile: .gold, theme: self.theme, tileSize: self.demoTileSize)
                gold.position = CGPoint(x: pos.x, y: pos.y)
                container.addChild(gold)
                goldNodes.append(gold)
            }
        })
        actions.append(SKAction.wait(forDuration: 1.0))

        container.run(SKAction.repeatForever(SKAction.sequence(actions)))

        // Description text below box
        let desc1 = SKLabelNode(fontNamed: "Courier")
        desc1.text = "Collect every orb FAST"
        desc1.fontSize = 16
        desc1.fontColor = UIColor(hex: "#f8fafc")
        desc1.position = CGPoint(x: frame.midX, y: frame.midY - 100)
        node.addChild(desc1)

        let desc2 = SKLabelNode(fontNamed: "Courier")
        desc2.text = "Faster = bigger speed bonus!"
        desc2.fontSize = 16
        desc2.fontColor = UIColor(hex: "#fde68a")
        desc2.position = CGPoint(x: frame.midX, y: frame.midY - 125)
        node.addChild(desc2)

        let desc3 = SKLabelNode(fontNamed: "Courier")
        desc3.text = "15 levels await..."
        desc3.fontSize = 14
        desc3.fontColor = UIColor(hex: "#0d9488")
        desc3.position = CGPoint(x: frame.midX, y: frame.midY - 148)
        node.addChild(desc3)

        // START PLAYING button
        let safeBottom = view?.safeAreaInsets.bottom ?? 0
        let btnWidth = frame.width - 48
        let btnHeight: CGFloat = 52
        let btnY = safeBottom + 80

        let btnBg = SKShapeNode(rectOf: CGSize(width: btnWidth, height: btnHeight), cornerRadius: 10)
        btnBg.fillColor = UIColor(hex: "#2dd4bf")
        btnBg.strokeColor = .clear
        btnBg.position = CGPoint(x: frame.midX, y: btnY)
        btnBg.name = "btn_start"
        node.addChild(btnBg)

        let btnLabel = SKLabelNode(fontNamed: "Courier-Bold")
        btnLabel.text = "START PLAYING!"
        btnLabel.fontSize = 16
        btnLabel.fontColor = UIColor(hex: "#020617")
        btnLabel.verticalAlignmentMode = .center
        btnLabel.position = CGPoint(x: 0, y: 0)
        btnLabel.name = "btn_start"
        btnBg.addChild(btnLabel)
    }
}
