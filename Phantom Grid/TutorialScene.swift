//
//  TutorialScene.swift
//  Phantom Grid
//
//  Dedicated interactive tutorial level with 6 guided steps.
//  Uses TileRenderer.swift for identical visuals to GameScene.
//  Each step includes visual highlights and animated demonstrations.
//

import SpriteKit

class TutorialScene: SKScene {

    // MARK: - Properties

    var theme: Theme { .phantomGrid }

    // Grid — same constants as GameScene
    let COLS = 22
    let ROWS = 14

    // Tile sizing — matches GameScene exactly
    var tileSize: CGFloat = 28.0
    var gridOffsetX: CGFloat = 0.0
    var gridOffsetY: CGFloat = 0.0
    var grid: [[TileType]] = []

    // Layers
    var tileLayer = SKNode()
    var entityLayer = SKNode()
    var uiLayer = SKNode()
    var demoLayer = SKNode() // for visual highlights/demos

    // Player
    var playerCol = 10
    var playerRow = 12
    var playerNode: SKNode?
    var playerFacing = 1

    // Tutorial state
    var currentStep = 0
    let totalSteps = 7  // Step 0 = control tryout, Steps 1-5 = original, Step 6 = GO
    var stepCompleted = false

    // Movement (drag-to-move)
    var dragStart: CGPoint?
    var moveDir: (dx: Int, dy: Int) = (0, 0)
    var moveTimer: Int = 0
    let moveSpeed = 8

    // Callout
    var calloutNode: SKNode?
    var dimNode: SKSpriteNode?

    // Track actions for step completion
    var hasMoved = false
    var hasClimbed = false
    var goldCollected = 0
    var hasDug = false
    var hasTrapped = false

    // Whether launched from menu (shows "← BACK" instead of "✕ EXIT")
    var launchedFromMenu = false

    // Step 0: Control tryout state
    enum TryoutPhase { case intro, trying, choosing, touchOptions }
    var tryoutPhase: TryoutPhase = .intro
    var tryoutSchemeIndex: Int = 0
    var tryoutTimer: Int = 0
    let tryoutDuration: Int = 480  // 8 seconds at 60fps
    var tryoutOverlay: SKNode?
    var tryoutProgressBar: SKSpriteNode?
    var tryoutSelectedScheme: ControlScheme = .dragAnywhere
    var tryoutChooseNode: SKNode?
    var tryoutCountdownBar: SKSpriteNode?

    // Tutorial uses the actual Level 1 (THE GATE) data for identical visuals
    var tutorialLayout: [String] { return levelData[0] }

    // Enemy (for step 4 — trap tutorial)
    var enemyCol = 0
    var enemyRow = 12
    var enemyNode: SKNode?
    var enemyActive = false
    var enemyMoveTimer: Int = 0
    var enemyFallTimer: Int = 0
    let enemyWalkSpeed = 14
    let enemyFallSpeed = 5

    // Double-tap dig detection
    private var lastTapTime: TimeInterval = 0
    private var lastTapLocation: CGPoint = .zero
    private let doubleTapInterval: TimeInterval = 0.3
    private let doubleTapMaxDist: CGFloat = 80

    // Control scheme state for tryout
    var activeScheme: ControlScheme = .dragAnywhere
    var inputLeft = false
    var inputRight = false
    var inputUp = false
    var inputDown = false

    // Tap Zone enum (used by D-Pad)
    enum TapZone { case none, left, right, up, down }
    var currentTapZone: TapZone = .none

    // Follow Finger state
    var followActive = false
    var followStart: CGPoint = .zero
    var followMoving = false
    var followGlowNode: SKShapeNode?
    var followTouch: UITouch? = nil

    // Drag Anywhere state
    var schemeDragTouch: UITouch? = nil
    var schemeDragOrigin: CGPoint = .zero
    let schemeDragThreshold: CGFloat = 20.0

    // Virtual Joystick state
    var joystickNode: SKNode?
    var joystickBase: SKShapeNode?
    var joystickThumb: SKShapeNode?
    var joystickActive = false
    var joystickOrigin: CGPoint = .zero
    let joystickBaseRadius: CGFloat = 54
    let joystickThumbRadius: CGFloat = 22
    let joystickMaxDist: CGFloat = 38
    let joystickDeadZone: CGFloat = 10
    var joystickDir: CGVector = .zero
    var joystickTouch: UITouch? = nil

    // D-Pad state
    var dpadNode: SKNode?
    var dpadActiveDir: TapZone = .none
    var dpadTouch: UITouch? = nil
    var dpadDigLeftNode: SKNode?
    var dpadDigRightNode: SKNode?

    // Tryout time tracking (count UP, not countdown)
    var tryoutElapsedFrames: Int = 0
    var tryoutTimerLabel: SKLabelNode?

    // Player spawn position for reset between schemes
    let spawnCol = 10
    let spawnRow = 12

    // Hole tracking
    struct HoleInfo {
        var col: Int
        var row: Int
        var timer: Int
    }
    var holes: [HoleInfo] = []

    // Game loop
    var lastUpdateTime: TimeInterval = 0
    var accumulator: TimeInterval = 0
    let fixedDt: TimeInterval = 1.0 / 60.0

    // MARK: - Scene Setup

    override func didMove(to view: SKView) {
        backgroundColor = theme.skyColor

        let tileSizeByWidth = frame.width / CGFloat(COLS)
        let tileSizeByHeight = frame.height / CGFloat(ROWS)
        tileSize = min(tileSizeByWidth, tileSizeByHeight)

        gridOffsetX = (frame.width - tileSize * CGFloat(COLS)) / 2
        gridOffsetY = (frame.height - tileSize * CGFloat(ROWS)) / 2

        tileLayer.zPosition = 0
        entityLayer.zPosition = 10
        demoLayer.zPosition = 50
        uiLayer.zPosition = 100
        addChild(tileLayer)
        addChild(entityLayer)
        addChild(demoLayer)
        addChild(uiLayer)

        buildGrid()
        spawnPlayer()
        addExitButton()
        showStep(0)
    }

    override func willMove(from view: SKView) {
        // No gesture recognizers to clean up — double-tap detection is touch-based
    }

    // MARK: - Exit Button

    func addExitButton() {
        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54
        let safeLeft: CGFloat = view?.safeAreaInsets.left ?? 0

        let exitBtn = SKLabelNode(fontNamed: "Courier-Bold")
        exitBtn.text = launchedFromMenu ? "← BACK" : "✕ EXIT"
        exitBtn.fontSize = 13
        exitBtn.fontColor = UIColor(hex: "#64748b")
        exitBtn.horizontalAlignmentMode = .left
        exitBtn.position = CGPoint(x: safeLeft + 16, y: frame.height - safeTop - 44)
        exitBtn.zPosition = 150
        exitBtn.name = "tutorial_exit"
        addChild(exitBtn)

        // Show pause button hint in the same position as the real game
        addPauseHint()
    }

    func addPauseHint() {
        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54
        let padding: CGFloat = 12
        let labelY = frame.height - safeTop - 30

        let pauseHint = SKNode()
        pauseHint.name = "pause_hint"
        pauseHint.zPosition = 150
        pauseHint.position = CGPoint(x: frame.width - padding - 30, y: labelY)

        // Background pill (matches real game pause button)
        let bgShape = SKShapeNode(rectOf: CGSize(width: 52, height: 34), cornerRadius: 6)
        bgShape.fillColor = UIColor(hex: "#0f172a")
        bgShape.strokeColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.5)
        bgShape.lineWidth = 1.5
        pauseHint.addChild(bgShape)

        // Two bars (II)
        let bar1 = SKSpriteNode(color: UIColor(hex: "#2dd4bf").withAlphaComponent(0.5),
                                  size: CGSize(width: 4, height: 14))
        bar1.position = CGPoint(x: -5, y: 0)
        pauseHint.addChild(bar1)

        let bar2 = SKSpriteNode(color: UIColor(hex: "#2dd4bf").withAlphaComponent(0.5),
                                  size: CGSize(width: 4, height: 14))
        bar2.position = CGPoint(x: 5, y: 0)
        pauseHint.addChild(bar2)

        // "PAUSE" label below
        let pauseLabel = SKLabelNode(fontNamed: "Courier-Bold")
        pauseLabel.text = "PAUSE"
        pauseLabel.fontSize = 8
        pauseLabel.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.5)
        pauseLabel.position = CGPoint(x: 0, y: -24)
        pauseHint.addChild(pauseLabel)

        // Arrow pointing at it
        let arrow = SKLabelNode(fontNamed: "Courier-Bold")
        arrow.text = "↑"
        arrow.fontSize = 14
        arrow.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.6)
        arrow.position = CGPoint(x: 0, y: -38)
        pauseHint.addChild(arrow)

        // Gentle pulse to draw attention
        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.4, duration: 1.2),
            SKAction.fadeAlpha(to: 1.0, duration: 1.2)
        ]))
        pauseHint.run(pulse)

        addChild(pauseHint)
    }

    // MARK: - Coordinate System (matches GameScene)

    func gridToScreen(col: Int, row: Int) -> CGPoint {
        let x = gridOffsetX + CGFloat(col) * tileSize + tileSize / 2
        let y = frame.height - gridOffsetY - CGFloat(row) * tileSize - tileSize / 2
        return CGPoint(x: x, y: y)
    }

    // MARK: - Grid

    func buildGrid() {
        tileLayer.removeAllChildren()
        grid = parseLevel(tutorialLayout)

        for r in 0..<ROWS {
            for c in 0..<COLS {
                let tile = grid[r][c]
                if tile != .empty {
                    addTileNode(tile: tile, col: c, row: r)
                }
            }
        }
    }

    func addTileNode(tile: TileType, col: Int, row: Int) {
        let node = makeTileNode(tile: tile, theme: theme, tileSize: tileSize)
        node.position = gridToScreen(col: col, row: row)
        node.name = "tile_\(col)_\(row)"
        tileLayer.addChild(node)
    }

    func removeTileNode(col: Int, row: Int) {
        tileLayer.childNode(withName: "tile_\(col)_\(row)")?.removeFromParent()
    }

    func tileAt(col: Int, row: Int) -> TileType {
        guard col >= 0, col < COLS, row >= 0, row < ROWS else { return .solid }
        return grid[row][col]
    }

    func isPassable(col: Int, row: Int) -> Bool {
        let t = tileAt(col: col, row: row)
        return t == .empty || t == .ladder || t == .bar || t == .gold
    }

    func isSolid(col: Int, row: Int) -> Bool {
        let t = tileAt(col: col, row: row)
        return t == .brick || t == .solid
    }

    func isActiveHole(col: Int, row: Int) -> Bool {
        return holes.contains { $0.col == col && $0.row == row }
    }

    // MARK: - Player

    func spawnPlayer() {
        entityLayer.childNode(withName: "player")?.removeFromParent()
        let node = makePlayerSprite(theme: theme, tileSize: tileSize)
        node.name = "player"
        node.position = gridToScreen(col: playerCol, row: playerRow)
        entityLayer.addChild(node)
        playerNode = node
    }

    func updatePlayerPosition() {
        playerNode?.position = gridToScreen(col: playerCol, row: playerRow)
        playerNode?.xScale = CGFloat(playerFacing)
    }

    // MARK: - Enemy

    func spawnEnemy() {
        guard enemyNode == nil else { return }
        enemyCol = 3
        enemyRow = 12
        let node = makeEnemySprite(theme: theme, tileSize: tileSize)
        node.name = "enemy"
        entityLayer.addChild(node)
        enemyNode = node
        enemyActive = true
        updateEnemyPosition()
    }

    func updateEnemyPosition() {
        enemyNode?.position = gridToScreen(col: enemyCol, row: enemyRow)
    }

    func stepEnemy() {
        guard enemyActive else { return }

        let c = enemyCol, r = enemyRow
        let onLadder = tileAt(col: c, row: r) == .ladder
        let onBar    = tileAt(col: c, row: r) == .bar
        let onGround = isSolid(col: c, row: r + 1) || r >= ROWS - 1 || onLadder

        // Gravity — runs on its own fast timer, separate from walking
        if !onGround && !onBar {
            enemyFallTimer += 1
            if enemyFallTimer >= enemyFallSpeed {
                enemyFallTimer = 0
                if r + 1 < ROWS && isPassable(col: c, row: r + 1) {
                    enemyRow += 1
                    checkEnemyInHole()
                }
            }
            updateEnemyPosition()
            return
        }
        enemyFallTimer = 0

        // Walking — chase the player (mirrors GameScene AI)
        enemyMoveTimer += 1
        guard enemyMoveTimer >= enemyWalkSpeed else { return }
        enemyMoveTimer = 0

        let rd = playerRow - r   // positive = player is below
        let cd = playerCol - c   // positive = player is to the right
        var moved = false

        // 1. If on a ladder and player is above/below, climb toward them
        if onLadder && rd != 0 {
            let nr = r + (rd > 0 ? 1 : -1)
            if nr >= 0 && nr < ROWS && isPassable(col: c, row: nr) {
                enemyRow = nr
                moved = true
            }
        }

        // 2. If player is below and there's a ladder below, descend into it
        if !moved && rd > 0 && onGround && tileAt(col: c, row: r + 1) == .ladder {
            enemyRow += 1
            moved = true
        }

        // 3. Move horizontally toward the player
        if !moved && cd != 0 {
            let hd = cd > 0 ? 1 : -1
            let nc = c + hd
            if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) {
                enemyCol = nc
                moved = true
            }
        }

        // 4. If can't move directly, look for a nearby ladder to reach the player's row
        if !moved && onGround && rd != 0 {
            let hd = cd >= 0 ? 1 : -1
            for dc in 1...6 {
                let lc = c + hd * dc
                guard lc >= 0 && lc < COLS else { break }
                if tileAt(col: lc, row: r) == .ladder || tileAt(col: lc, row: r + 1) == .ladder {
                    let nc = c + hd
                    if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) {
                        enemyCol = nc
                        moved = true
                    }
                    break
                }
                if !isPassable(col: lc, row: r) { break }
            }
        }

        checkEnemyInHole()
        updateEnemyPosition()

        if enemyCol == playerCol && enemyRow == playerRow {
            playerCol = 10
            playerRow = 12
            updatePlayerPosition()
            HapticManager.shared.playerDeath()
        }
    }

    func checkEnemyInHole() {
        guard enemyActive else { return }
        if holes.contains(where: { $0.col == enemyCol && $0.row == enemyRow }) {
            enemyActive = false
            enemyNode?.removeFromParent()
            enemyNode = nil
            hasTrapped = true
            HapticManager.shared.trapEnemy()
            SoundManager.shared.playTrap()
            checkStepCompletion()
        }
    }

    // MARK: - Holes

    func digHole(direction: Int) {
        let digCol = playerCol + direction
        let digRow = playerRow + 1
        guard digCol >= 0, digCol < COLS, digRow < ROWS else { return }
        guard tileAt(col: digCol, row: digRow) == .brick else { return }
        guard tileAt(col: digCol, row: playerRow) == .empty ||
              tileAt(col: digCol, row: playerRow) == .gold else { return }

        grid[digRow][digCol] = .empty
        removeTileNode(col: digCol, row: digRow)

        let holeNode = SKSpriteNode(color: theme.holeColor,
                                     size: CGSize(width: tileSize, height: tileSize))
        holeNode.position = gridToScreen(col: digCol, row: digRow)
        holeNode.name = "hole_\(digCol)_\(digRow)"
        tileLayer.addChild(holeNode)

        holes.append(HoleInfo(col: digCol, row: digRow, timer: 300))
        hasDug = true
        HapticManager.shared.dig()
        SoundManager.shared.playDig()
        checkStepCompletion()
    }

    func stepHoles() {
        var refilled: [Int] = []
        for i in holes.indices {
            holes[i].timer -= 1
            if holes[i].timer <= 0 {
                let h = holes[i]
                grid[h.row][h.col] = .brick
                tileLayer.childNode(withName: "hole_\(h.col)_\(h.row)")?.removeFromParent()
                addTileNode(tile: .brick, col: h.col, row: h.row)
                refilled.append(i)
            }
        }
        for i in refilled.reversed() {
            holes.remove(at: i)
        }
    }

    // MARK: - Tap Indicator (reusable)

    func makeTapIndicator() -> SKNode {
        let container = SKNode()
        container.name = "tap_indicator"

        let innerDot = SKShapeNode(circleOfRadius: 8)
        innerDot.fillColor = UIColor(hex: "#2dd4bf")
        innerDot.strokeColor = .clear
        container.addChild(innerDot)

        let outerRing = SKShapeNode(circleOfRadius: 28)
        outerRing.fillColor = .clear
        outerRing.strokeColor = UIColor(hex: "#2dd4bf")
        outerRing.lineWidth = 2

        let ringPulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.4, duration: 0.6),
                SKAction.fadeAlpha(to: 0, duration: 0.6)
            ]),
            SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.0),
                SKAction.fadeAlpha(to: 1.0, duration: 0.0)
            ]),
            SKAction.wait(forDuration: 0.6)
        ]))
        outerRing.run(ringPulse)
        container.addChild(outerRing)

        return container
    }

    // MARK: - Demo Highlights (cleared on each step)

    func clearDemoLayer() {
        demoLayer.removeAllChildren()
        demoLayer.removeAllActions()
    }

    // MARK: - Step 0: MOVE highlights

    func showMoveDemo() {
        let teal = UIColor(hex: "#2dd4bf")

        // Left half overlay
        let leftOverlay = SKSpriteNode(color: teal.withAlphaComponent(0.08),
                                        size: CGSize(width: frame.width / 2, height: frame.height))
        leftOverlay.position = CGPoint(x: frame.width * 0.25, y: frame.midY)
        leftOverlay.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        demoLayer.addChild(leftOverlay)

        let leftLabel = SKLabelNode(fontNamed: "Courier-Bold")
        leftLabel.text = "◀ SWIPE"
        leftLabel.fontSize = 14
        leftLabel.fontColor = teal.withAlphaComponent(0.5)
        leftLabel.position = CGPoint(x: frame.width * 0.25, y: frame.midY - 60)
        demoLayer.addChild(leftLabel)

        // Right half overlay
        let rightOverlay = SKSpriteNode(color: teal.withAlphaComponent(0.08),
                                         size: CGSize(width: frame.width / 2, height: frame.height))
        rightOverlay.position = CGPoint(x: frame.width * 0.75, y: frame.midY)
        rightOverlay.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        demoLayer.addChild(rightOverlay)

        let rightLabel = SKLabelNode(fontNamed: "Courier-Bold")
        rightLabel.text = "SWIPE ▶"
        rightLabel.fontSize = 14
        rightLabel.fontColor = teal.withAlphaComponent(0.5)
        rightLabel.position = CGPoint(x: frame.width * 0.75, y: frame.midY - 60)
        demoLayer.addChild(rightLabel)

        // Animated finger sliding left then right
        let finger = makeTapIndicator()
        finger.position = CGPoint(x: frame.midX, y: frame.midY - 100)
        finger.alpha = 0
        demoLayer.addChild(finger)

        let slideLoop = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.7, duration: 0.15),
            SKAction.moveTo(x: frame.midX - 80, duration: 1.0),
            SKAction.fadeAlpha(to: 0, duration: 0.15),
            SKAction.moveTo(x: frame.midX, duration: 0.0),
            SKAction.wait(forDuration: 0.3),
            SKAction.fadeAlpha(to: 0.7, duration: 0.15),
            SKAction.moveTo(x: frame.midX + 80, duration: 1.0),
            SKAction.fadeAlpha(to: 0, duration: 0.15),
            SKAction.moveTo(x: frame.midX, duration: 0.0),
            SKAction.wait(forDuration: 0.3)
        ]))
        finger.run(slideLoop)
    }

    // MARK: - Step 1: CLIMB highlights

    func showClimbDemo() {
        let teal = UIColor(hex: "#2dd4bf")

        // Highlight the ladder at col 8 (nearest to player at col 10)
        let ladderCol = 8
        // Find ladder rows — rows 0-2 above row 3, rows 4-5 between rows 3 and 6
        // Highlight the full ladder column span
        let topPos = gridToScreen(col: ladderCol, row: 0)
        let botPos = gridToScreen(col: ladderCol, row: 12)
        let ladderH = topPos.y - botPos.y + tileSize
        let ladderCenterY = (topPos.y + botPos.y) / 2

        let ladderGlow = SKSpriteNode(color: teal.withAlphaComponent(0.15),
                                       size: CGSize(width: tileSize, height: ladderH))
        ladderGlow.position = CGPoint(x: topPos.x, y: ladderCenterY)
        demoLayer.addChild(ladderGlow)

        let glowPulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.25, duration: 0.75),
            SKAction.fadeAlpha(to: 0.1, duration: 0.75)
        ]))
        ladderGlow.run(glowPulse)

        // Animated finger sliding upward along ladder
        let finger = makeTapIndicator()
        finger.setScale(0.6)
        let startY = gridToScreen(col: ladderCol, row: 11).y
        let endY = gridToScreen(col: ladderCol, row: 4).y
        finger.position = CGPoint(x: topPos.x, y: startY)
        finger.alpha = 0
        demoLayer.addChild(finger)

        let climbLoop = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.7, duration: 0.15),
            SKAction.moveTo(y: endY, duration: 1.0),
            SKAction.fadeAlpha(to: 0, duration: 0.15),
            SKAction.moveTo(y: startY, duration: 0.0),
            SKAction.wait(forDuration: 0.5)
        ]))
        finger.run(climbLoop)
    }

    // MARK: - Step 2: COLLECT highlights

    func showCollectDemo() {
        let gold = theme.goldColor

        // Pulse all visible gold orbs
        for r in 0..<ROWS {
            for c in 0..<COLS {
                if grid[r][c] == .gold {
                    if let tileNode = tileLayer.childNode(withName: "tile_\(c)_\(r)") {
                        let orbPulse = SKAction.repeatForever(SKAction.sequence([
                            SKAction.scale(to: 1.4, duration: 0.5),
                            SKAction.scale(to: 1.0, duration: 0.5)
                        ]))
                        tileNode.run(orbPulse, withKey: "orb_pulse")
                    }

                    // Add starburst lines around each orb
                    let pos = gridToScreen(col: c, row: r)
                    let starburst = SKNode()
                    starburst.name = "starburst"
                    starburst.position = pos
                    for angle in stride(from: 0.0, to: 360.0, by: 90.0) {
                        let line = SKSpriteNode(color: UIColor(hex: "#2dd4bf").withAlphaComponent(0.5),
                                                size: CGSize(width: 1.5, height: 10))
                        line.anchorPoint = CGPoint(x: 0.5, y: 0)
                        line.zRotation = CGFloat(angle) * .pi / 180
                        line.position = .zero
                        starburst.addChild(line)
                    }
                    let rotate = SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 4.0))
                    starburst.run(rotate)
                    demoLayer.addChild(starburst)
                }
            }
        }

        // Finger moves toward nearest gold (col 4, row 5)
        let finger = makeTapIndicator()
        finger.setScale(0.6)
        let playerPos = gridToScreen(col: playerCol, row: playerRow)
        let goldPos = gridToScreen(col: 4, row: 9)
        finger.position = playerPos
        finger.alpha = 0
        demoLayer.addChild(finger)

        let moveLoop = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.7, duration: 0.15),
            SKAction.move(to: goldPos, duration: 1.2),
            SKAction.fadeAlpha(to: 0, duration: 0.2),
            SKAction.move(to: playerPos, duration: 0.0),
            SKAction.wait(forDuration: 0.5)
        ]))
        finger.run(moveLoop)

        // Golden glow ring at each gold position
        for r in 0..<ROWS {
            for c in 0..<COLS {
                if grid[r][c] == .gold {
                    let ring = SKShapeNode(circleOfRadius: tileSize * 0.7)
                    ring.strokeColor = gold.withAlphaComponent(0.3)
                    ring.fillColor = .clear
                    ring.lineWidth = 2
                    ring.position = gridToScreen(col: c, row: r)
                    ring.run(SKAction.repeatForever(SKAction.sequence([
                        SKAction.fadeAlpha(to: 0.6, duration: 0.5),
                        SKAction.fadeAlpha(to: 0.15, duration: 0.5)
                    ])))
                    demoLayer.addChild(ring)
                }
            }
        }
    }

    // MARK: - Step 3: DIG highlights

    func showDigDemo() {
        let coralColor = UIColor(hex: "#f87171")
        let blueColor = UIColor(hex: "#60a5fa")

        // Left zone overlay
        let leftOverlay = SKSpriteNode(color: coralColor.withAlphaComponent(0.12),
                                        size: CGSize(width: frame.width / 2, height: frame.height))
        leftOverlay.position = CGPoint(x: frame.width * 0.25, y: frame.midY)
        demoLayer.addChild(leftOverlay)

        let leftArrow = SKLabelNode(fontNamed: "Courier-Bold")
        leftArrow.text = "◀◀"
        leftArrow.fontSize = 32
        leftArrow.fontColor = coralColor.withAlphaComponent(0.6)
        leftArrow.position = CGPoint(x: frame.width * 0.25, y: frame.midY - 40)
        demoLayer.addChild(leftArrow)

        let leftTapText = SKLabelNode(fontNamed: "Courier-Bold")
        leftTapText.text = "DOUBLE TAP"
        leftTapText.fontSize = 10
        leftTapText.fontColor = .white
        leftTapText.position = CGPoint(x: frame.width * 0.25, y: frame.midY - 70)
        demoLayer.addChild(leftTapText)

        let leftDigText = SKLabelNode(fontNamed: "Courier-Bold")
        leftDigText.text = "to dig LEFT"
        leftDigText.fontSize = 9
        leftDigText.fontColor = .white
        leftDigText.position = CGPoint(x: frame.width * 0.25, y: frame.midY - 84)
        demoLayer.addChild(leftDigText)

        // Right zone overlay
        let rightOverlay = SKSpriteNode(color: blueColor.withAlphaComponent(0.12),
                                         size: CGSize(width: frame.width / 2, height: frame.height))
        rightOverlay.position = CGPoint(x: frame.width * 0.75, y: frame.midY)
        demoLayer.addChild(rightOverlay)

        let rightArrow = SKLabelNode(fontNamed: "Courier-Bold")
        rightArrow.text = "▶▶"
        rightArrow.fontSize = 32
        rightArrow.fontColor = blueColor.withAlphaComponent(0.6)
        rightArrow.position = CGPoint(x: frame.width * 0.75, y: frame.midY - 40)
        demoLayer.addChild(rightArrow)

        let rightTapText = SKLabelNode(fontNamed: "Courier-Bold")
        rightTapText.text = "DOUBLE TAP"
        rightTapText.fontSize = 10
        rightTapText.fontColor = .white
        rightTapText.position = CGPoint(x: frame.width * 0.75, y: frame.midY - 70)
        demoLayer.addChild(rightTapText)

        let rightDigText = SKLabelNode(fontNamed: "Courier-Bold")
        rightDigText.text = "to dig RIGHT"
        rightDigText.fontSize = 9
        rightDigText.fontColor = .white
        rightDigText.position = CGPoint(x: frame.width * 0.75, y: frame.midY - 84)
        demoLayer.addChild(rightDigText)

        // Animated double-tap indicators — left side
        let leftTapPos = CGPoint(x: frame.width * 0.25, y: frame.midY - 120)
        let doubleTapLeft = makeDoubleTapAnimation(at: leftTapPos, color: coralColor)
        demoLayer.addChild(doubleTapLeft)

        // Right side — offset by 0.8s
        let rightTapPos = CGPoint(x: frame.width * 0.75, y: frame.midY - 120)
        let doubleTapRight = makeDoubleTapAnimation(at: rightTapPos, color: blueColor)
        doubleTapRight.alpha = 0
        demoLayer.addChild(doubleTapRight)
        doubleTapRight.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.8),
            SKAction.fadeAlpha(to: 1.0, duration: 0.0)
        ]))
    }

    func makeDoubleTapAnimation(at position: CGPoint, color: UIColor) -> SKNode {
        let container = SKNode()
        container.position = position

        let tapCircle = SKShapeNode(circleOfRadius: 18)
        tapCircle.fillColor = color.withAlphaComponent(0.3)
        tapCircle.strokeColor = color
        tapCircle.lineWidth = 1.5
        tapCircle.alpha = 0
        container.addChild(tapCircle)

        // Double tap: two flashes then pause
        let doubleTap = SKAction.repeatForever(SKAction.sequence([
            // First tap
            SKAction.fadeAlpha(to: 0.8, duration: 0.08),
            SKAction.fadeAlpha(to: 0, duration: 0.12),
            // Gap
            SKAction.wait(forDuration: 0.1),
            // Second tap
            SKAction.fadeAlpha(to: 0.8, duration: 0.08),
            SKAction.fadeAlpha(to: 0, duration: 0.12),
            // Pause
            SKAction.wait(forDuration: 1.0)
        ]))
        tapCircle.run(doubleTap)

        return container
    }

    // MARK: - Step 4: TRAP highlights

    func showTrapDemo() {
        let teal = UIColor(hex: "#2dd4bf")

        // Show "ENEMY" label with arrow pointing at enemy
        let enemyLabel = SKLabelNode(fontNamed: "Courier-Bold")
        enemyLabel.text = "← ENEMY"
        enemyLabel.fontSize = 11
        enemyLabel.fontColor = UIColor(hex: "#c084fc")
        let enemyScreenPos = gridToScreen(col: enemyCol, row: enemyRow)
        enemyLabel.position = CGPoint(x: enemyScreenPos.x + 50, y: enemyScreenPos.y + 20)
        enemyLabel.name = "enemy_label"
        demoLayer.addChild(enemyLabel)

        let labelPulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.4, duration: 0.6),
            SKAction.fadeAlpha(to: 1.0, duration: 0.6)
        ]))
        enemyLabel.run(labelPulse)

        // Hint text
        let hintLabel = SKLabelNode(fontNamed: "Courier-Bold")
        hintLabel.text = "DIG A HOLE AND TRAP IT!"
        hintLabel.fontSize = 12
        hintLabel.fontColor = teal
        hintLabel.position = CGPoint(x: frame.midX, y: frame.midY - 50)
        demoLayer.addChild(hintLabel)

        hintLabel.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.3, duration: 0.5),
            SKAction.fadeAlpha(to: 1.0, duration: 0.5)
        ])))
    }

    // MARK: - Step 5: GO / recap

    func showGoStep() {
        clearDemoLayer()

        // Brief recap overlays (shown for 2 seconds)
        let teal = UIColor(hex: "#2dd4bf")

        // Faint left/right drag zones
        let leftFaint = SKSpriteNode(color: teal.withAlphaComponent(0.04),
                                      size: CGSize(width: frame.width / 2, height: frame.height))
        leftFaint.position = CGPoint(x: frame.width * 0.25, y: frame.midY)
        demoLayer.addChild(leftFaint)

        let rightFaint = SKSpriteNode(color: teal.withAlphaComponent(0.04),
                                       size: CGSize(width: frame.width / 2, height: frame.height))
        rightFaint.position = CGPoint(x: frame.width * 0.75, y: frame.midY)
        demoLayer.addChild(rightFaint)

        // Pulse gold orbs briefly
        for r in 0..<ROWS {
            for c in 0..<COLS {
                if grid[r][c] == .gold {
                    if let tileNode = tileLayer.childNode(withName: "tile_\(c)_\(r)") {
                        tileNode.run(SKAction.sequence([
                            SKAction.repeatForever(SKAction.sequence([
                                SKAction.scale(to: 1.3, duration: 0.4),
                                SKAction.scale(to: 1.0, duration: 0.4)
                            ]))
                        ]), withKey: "recap_pulse")
                    }
                }
            }
        }

        // After 2 seconds, clear and show completion
        run(SKAction.sequence([
            SKAction.wait(forDuration: 2.0),
            SKAction.run { [weak self] in
                guard let self else { return }
                self.clearDemoLayer()
                // Stop orb pulses
                for r in 0..<self.ROWS {
                    for c in 0..<self.COLS {
                        if self.grid[r][c] == .gold {
                            self.tileLayer.childNode(withName: "tile_\(c)_\(r)")?.removeAction(forKey: "recap_pulse")
                            self.tileLayer.childNode(withName: "tile_\(c)_\(r)")?.setScale(1.0)
                        }
                    }
                }
                self.showCompletionText()
            }
        ]))
    }

    func showCompletionText() {
        let goLabel = SKLabelNode(fontNamed: "Courier-Bold")
        goLabel.text = "YOU'RE READY!"
        goLabel.fontSize = 28
        goLabel.fontColor = UIColor(hex: "#2dd4bf")
        goLabel.position = CGPoint(x: frame.midX, y: frame.midY + 20)
        goLabel.zPosition = 95
        goLabel.setScale(0.5)
        uiLayer.addChild(goLabel)
        calloutNode = goLabel

        let sub = SKLabelNode(fontNamed: "Courier-Bold")
        sub.text = "TAP TO CONTINUE"
        sub.fontSize = 14
        sub.fontColor = theme.goldColor
        sub.position = CGPoint(x: frame.midX, y: frame.midY - 15)
        sub.zPosition = 95
        sub.alpha = 0
        sub.name = "go_continue"
        uiLayer.addChild(sub)

        let scaleUp = SKAction.scale(to: 1.2, duration: 0.25)
        scaleUp.timingMode = .easeOut
        let settle = SKAction.scale(to: 1.0, duration: 0.15)
        goLabel.run(SKAction.sequence([scaleUp, settle]))

        sub.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.4),
            SKAction.fadeIn(withDuration: 0.3),
            SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.3, duration: 0.8),
                SKAction.fadeAlpha(to: 1.0, duration: 0.8)
            ]))
        ]))
    }

    // MARK: - Control Scheme UI

    func setupSchemeUI(for scheme: ControlScheme) {
        clearSchemeUI()
        activeScheme = scheme

        switch scheme {
        case .followFinger:  break // glow shows on tap
        case .dragAnywhere:  break
        case .virtualJoystick: setupJoystickUI()
        case .dpad:          setupDPadUI()
        }
    }

    func clearSchemeUI() {
        joystickNode?.removeFromParent(); joystickNode = nil; joystickBase = nil; joystickThumb = nil
        dpadNode?.removeFromParent(); dpadNode = nil
        dpadDigLeftNode?.removeFromParent(); dpadDigLeftNode = nil
        dpadDigRightNode?.removeFromParent(); dpadDigRightNode = nil
        followGlowNode?.removeFromParent(); followGlowNode = nil
        joystickActive = false
        followActive = false
        followMoving = false
        inputLeft = false; inputRight = false; inputUp = false; inputDown = false
        followTouch = nil
        schemeDragTouch = nil; joystickTouch = nil; dpadTouch = nil
    }

    func resetSchemeInputState() {
        inputLeft = false; inputRight = false; inputUp = false; inputDown = false
        joystickDir = .zero
        dpadActiveDir = .none
        followMoving = false
    }

    func detectTapZone(at location: CGPoint) -> TapZone {
        let leftBound = frame.width * 0.35
        let rightBound = frame.width * 0.65
        let topBound = frame.height * 0.62
        let bottomBound = frame.height * 0.38
        if location.x < leftBound { return .left }
        if location.x > rightBound { return .right }
        if location.y > topBound { return .up }
        if location.y < bottomBound { return .down }
        return .none
    }

    func setupJoystickUI() {
        let container = SKNode()
        container.zPosition = 70
        container.name = "joystick_container"
        let base = SKShapeNode(circleOfRadius: joystickBaseRadius)
        base.fillColor = UIColor(hex: "#0f172a").withAlphaComponent(0.75)
        base.strokeColor = UIColor(hex: "#2dd4bf")
        base.lineWidth = 2.0
        base.alpha = 0
        container.addChild(base)
        joystickBase = base
        let thumb = SKShapeNode(circleOfRadius: joystickThumbRadius)
        thumb.fillColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.9)
        thumb.strokeColor = .clear
        thumb.alpha = 0
        container.addChild(thumb)
        joystickThumb = thumb
        addChild(container)
        joystickNode = container
    }

    func joystickBegan(at loc: CGPoint) {
        guard let node = joystickNode else { return }
        node.position = loc
        joystickOrigin = loc
        joystickActive = true
        joystickBase?.alpha = 1
        joystickThumb?.alpha = 1
        joystickThumb?.position = .zero
        joystickDir = .zero
    }

    func joystickMoved(to loc: CGPoint) {
        guard joystickActive else { return }
        let dx = loc.x - joystickOrigin.x
        let dy = loc.y - joystickOrigin.y
        let dist = hypot(dx, dy)
        let clamped = dist > 0 ? min(dist, joystickMaxDist) / dist : 0
        joystickThumb?.position = CGPoint(x: dx * clamped, y: dy * clamped)
        if dist > joystickDeadZone {
            joystickDir = CGVector(dx: dx / dist, dy: dy / dist)
        } else {
            joystickDir = .zero
        }
    }

    func joystickEnded() {
        joystickActive = false
        joystickBase?.alpha = 0
        joystickThumb?.alpha = 0
        joystickDir = .zero
    }

    func applyJoystickInput() {
        guard joystickActive else { return }
        inputLeft = false; inputRight = false; inputUp = false; inputDown = false
        let d = joystickDir
        if abs(d.dx) > abs(d.dy) {
            if d.dx < -0.3 { inputLeft = true }
            else if d.dx > 0.3 { inputRight = true }
        } else {
            if d.dy > 0.3 { inputUp = true }
            else if d.dy < -0.3 { inputDown = true }
        }
    }

    func setupDPadUI() {
        let teal = UIColor(hex: "#2dd4bf")
        let darkBg = UIColor(hex: "#0f172a")
        let safeB = view?.safeAreaInsets.bottom ?? 0
        let container = SKNode()
        container.zPosition = 70
        container.name = "dpad_container"
        container.position = CGPoint(x: 90, y: safeB + 140)
        let pad: CGFloat = 48
        let gap: CGFloat = 4
        let directions: [(String, CGPoint, String)] = [
            ("\u{25B2}", CGPoint(x: 0, y: pad + gap), "dpad_up"),
            ("\u{25BC}", CGPoint(x: 0, y: -(pad + gap)), "dpad_down"),
            ("\u{25C0}", CGPoint(x: -(pad + gap), y: 0), "dpad_left"),
            ("\u{25B6}", CGPoint(x: pad + gap, y: 0), "dpad_right")
        ]
        for (arrow, pos, name) in directions {
            let btn = SKNode()
            btn.name = name
            btn.position = pos
            let bg = SKShapeNode(rectOf: CGSize(width: pad, height: pad), cornerRadius: 6)
            bg.fillColor = darkBg
            bg.strokeColor = teal
            bg.lineWidth = 1.5
            bg.name = name
            btn.addChild(bg)
            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = arrow
            label.fontSize = 20
            label.fontColor = teal
            label.verticalAlignmentMode = .center
            label.name = name
            btn.addChild(label)
            container.addChild(btn)
        }
        let center = SKShapeNode(rectOf: CGSize(width: pad, height: pad), cornerRadius: 6)
        center.fillColor = darkBg
        center.strokeColor = teal.withAlphaComponent(0.3)
        center.lineWidth = 1
        container.addChild(center)
        addChild(container)
        dpadNode = container
        let orangeBorder = UIColor(hex: "#ea580c")
        let orangeText = UIColor(hex: "#fed7aa")
        let orangeFill = UIColor(hex: "#ea580c").withAlphaComponent(0.15)
        let digLeft = makeDPadDigButton(text: "\u{25C0} DIG", name: "dpad_dig_left",
                                         fill: orangeFill, border: orangeBorder, textColor: orangeText)
        digLeft.position = CGPoint(x: frame.width - 130, y: safeB + 110)
        digLeft.zPosition = 70
        addChild(digLeft)
        dpadDigLeftNode = digLeft
        let digRight = makeDPadDigButton(text: "DIG \u{25B6}", name: "dpad_dig_right",
                                          fill: orangeFill, border: orangeBorder, textColor: orangeText)
        digRight.position = CGPoint(x: frame.width - 50, y: safeB + 110)
        digRight.zPosition = 70
        addChild(digRight)
        dpadDigRightNode = digRight
    }

    func makeDPadDigButton(text: String, name: String, fill: UIColor, border: UIColor, textColor: UIColor) -> SKNode {
        let btn = SKNode()
        btn.name = name
        let bg = SKShapeNode(rectOf: CGSize(width: 70, height: 52), cornerRadius: 6)
        bg.fillColor = fill
        bg.strokeColor = border
        bg.lineWidth = 1.5
        bg.name = name
        btn.addChild(bg)
        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = text
        label.fontSize = 11
        label.fontColor = textColor
        label.verticalAlignmentMode = .center
        label.name = name
        btn.addChild(label)
        return btn
    }

    func dpadZoneFromLocation(_ location: CGPoint) -> TapZone {
        guard let container = dpadNode else { return .none }
        let local = convert(location, to: container)
        let pad: CGFloat = 48
        let gap: CGFloat = 4
        let halfPad = pad / 2
        let upCenter = CGPoint(x: 0, y: pad + gap)
        let downCenter = CGPoint(x: 0, y: -(pad + gap))
        let leftCenter = CGPoint(x: -(pad + gap), y: 0)
        let rightCenter = CGPoint(x: pad + gap, y: 0)
        if abs(local.x - upCenter.x) < halfPad && abs(local.y - upCenter.y) < halfPad { return .up }
        if abs(local.x - downCenter.x) < halfPad && abs(local.y - downCenter.y) < halfPad { return .down }
        if abs(local.x - leftCenter.x) < halfPad && abs(local.y - leftCenter.y) < halfPad { return .left }
        if abs(local.x - rightCenter.x) < halfPad && abs(local.y - rightCenter.y) < halfPad { return .right }
        return .none
    }

    func highlightDPadButton(_ dir: TapZone) {
        guard let container = dpadNode else { return }
        let teal = UIColor(hex: "#2dd4bf")
        let darkBg = UIColor(hex: "#0f172a")
        let names = ["dpad_up", "dpad_down", "dpad_left", "dpad_right"]
        let dirs: [TapZone] = [.up, .down, .left, .right]
        for (i, name) in names.enumerated() {
            if let btn = container.childNode(withName: name) {
                if let bg = btn.children.first as? SKShapeNode {
                    bg.fillColor = dirs[i] == dir ? teal : darkBg
                }
                if let label = btn.children.last as? SKLabelNode {
                    label.fontColor = dirs[i] == dir ? darkBg : teal
                }
            }
        }
    }

    func showPlayerGlow() {
        followGlowNode?.removeFromParent()
        let glow = SKShapeNode(circleOfRadius: tileSize * 0.65)
        glow.strokeColor = UIColor(hex: "#2dd4bf")
        glow.fillColor = .clear
        glow.lineWidth = 2.5
        glow.zPosition = 35
        glow.name = "player_glow"
        glow.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.3, duration: 0.4),
            SKAction.fadeAlpha(to: 0.8, duration: 0.4)
        ])))
        entityLayer.addChild(glow)
        followGlowNode = glow
    }

    func hidePlayerGlow() {
        followGlowNode?.removeFromParent()
        followGlowNode = nil
    }

    func applySchemeInput() {
        switch activeScheme {
        case .virtualJoystick:
            applyJoystickInput()
        case .dpad:
            if dpadTouch != nil {
                inputLeft = false; inputRight = false; inputUp = false; inputDown = false
                switch dpadActiveDir {
                case .left:  inputLeft = true
                case .right: inputRight = true
                case .up:    inputUp = true
                case .down:  inputDown = true
                case .none:  break
                }
            }
        case .followFinger:
            if followActive { followGlowNode?.position = gridToScreen(col: playerCol, row: playerRow) }
        case .dragAnywhere:
            if schemeDragTouch == nil {
                inputLeft = false; inputRight = false; inputUp = false; inputDown = false
            }
        }
    }

    // MARK: - Step 0: Control Tryout

    func showControlTryout() {
        tryoutPhase = .intro
        showTryoutIntro()
    }

    func showTryoutIntro() {
        clearDemoLayer()
        tryoutOverlay?.removeFromParent()
        tryoutPhase = .intro

        let overlay = SKNode()
        overlay.zPosition = 140
        overlay.name = "tryout_overlay"

        // Dim background
        let dim = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7), size: frame.size)
        dim.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dim)

        let teal = UIColor(hex: "#2dd4bf")
        let darkBg = UIColor(hex: "#1e293b")

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "HOW DO YOU WANT TO PLAY?"
        title.fontSize = 16
        title.fontColor = teal
        title.position = CGPoint(x: frame.midX, y: frame.midY + 120)
        overlay.addChild(title)

        // Two cards side by side
        let cardW: CGFloat = 140
        let cardH: CGFloat = 160
        let gap: CGFloat = 16
        let leftX = frame.midX - cardW / 2 - gap / 2
        let rightX = frame.midX + cardW / 2 + gap / 2

        // --- D-PAD Card (left) ---
        let dpadCard = SKNode()
        dpadCard.name = "choose_dpad"
        dpadCard.position = CGPoint(x: leftX, y: frame.midY)

        let dpadBg = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 10)
        dpadBg.fillColor = darkBg
        dpadBg.strokeColor = teal.withAlphaComponent(0.4)
        dpadBg.lineWidth = 1.5
        dpadBg.name = "choose_dpad"
        dpadCard.addChild(dpadBg)

        let dpadTitle = SKLabelNode(fontNamed: "Courier-Bold")
        dpadTitle.text = "D-PAD"
        dpadTitle.fontSize = 16
        dpadTitle.fontColor = .white
        dpadTitle.position = CGPoint(x: 0, y: cardH / 2 - 30)
        dpadTitle.name = "choose_dpad"
        dpadCard.addChild(dpadTitle)

        let dpadSub = SKLabelNode(fontNamed: "Courier")
        dpadSub.text = "Fixed buttons"
        dpadSub.fontSize = 10
        dpadSub.fontColor = UIColor(hex: "#94a3b8")
        dpadSub.position = CGPoint(x: 0, y: cardH / 2 - 46)
        dpadSub.name = "choose_dpad"
        dpadCard.addChild(dpadSub)

        // D-PAD icon: draw a "+" shape with 4 arrow labels
        let plusSize: CGFloat = 18
        let plusGap: CGFloat = 2
        let iconY: CGFloat = -10
        let directions: [(String, CGPoint)] = [
            ("\u{25B2}", CGPoint(x: 0, y: plusSize + plusGap)),
            ("\u{25BC}", CGPoint(x: 0, y: -(plusSize + plusGap))),
            ("\u{25C0}", CGPoint(x: -(plusSize + plusGap), y: 0)),
            ("\u{25B6}", CGPoint(x: plusSize + plusGap, y: 0))
        ]
        for (arrow, pos) in directions {
            let btnBg = SKShapeNode(rectOf: CGSize(width: plusSize, height: plusSize), cornerRadius: 3)
            btnBg.fillColor = UIColor(hex: "#0f172a")
            btnBg.strokeColor = teal.withAlphaComponent(0.5)
            btnBg.lineWidth = 1
            btnBg.position = CGPoint(x: pos.x, y: iconY + pos.y)
            btnBg.name = "choose_dpad"
            dpadCard.addChild(btnBg)

            let arrowLabel = SKLabelNode(fontNamed: "Courier-Bold")
            arrowLabel.text = arrow
            arrowLabel.fontSize = 10
            arrowLabel.fontColor = teal.withAlphaComponent(0.7)
            arrowLabel.verticalAlignmentMode = .center
            arrowLabel.position = CGPoint(x: pos.x, y: iconY + pos.y)
            arrowLabel.name = "choose_dpad"
            dpadCard.addChild(arrowLabel)
        }
        // Center block of the +
        let centerBlock = SKShapeNode(rectOf: CGSize(width: plusSize, height: plusSize), cornerRadius: 3)
        centerBlock.fillColor = UIColor(hex: "#0f172a")
        centerBlock.strokeColor = teal.withAlphaComponent(0.3)
        centerBlock.lineWidth = 1
        centerBlock.position = CGPoint(x: 0, y: iconY)
        centerBlock.name = "choose_dpad"
        dpadCard.addChild(centerBlock)

        overlay.addChild(dpadCard)

        // --- TOUCH Card (right) ---
        let touchCard = SKNode()
        touchCard.name = "choose_touch"
        touchCard.position = CGPoint(x: rightX, y: frame.midY)

        let touchBg = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 10)
        touchBg.fillColor = darkBg
        touchBg.strokeColor = teal.withAlphaComponent(0.4)
        touchBg.lineWidth = 1.5
        touchBg.name = "choose_touch"
        touchCard.addChild(touchBg)

        let touchTitle = SKLabelNode(fontNamed: "Courier-Bold")
        touchTitle.text = "TOUCH"
        touchTitle.fontSize = 16
        touchTitle.fontColor = .white
        touchTitle.position = CGPoint(x: 0, y: cardH / 2 - 30)
        touchTitle.name = "choose_touch"
        touchCard.addChild(touchTitle)

        let touchSub = SKLabelNode(fontNamed: "Courier")
        touchSub.text = "Gesture controls"
        touchSub.fontSize = 10
        touchSub.fontColor = UIColor(hex: "#94a3b8")
        touchSub.position = CGPoint(x: 0, y: cardH / 2 - 46)
        touchSub.name = "choose_touch"
        touchCard.addChild(touchSub)

        // TOUCH icon: circle with an arrow (finger gesture hint)
        let iconCenterY: CGFloat = -10
        let fingerCircle = SKShapeNode(circleOfRadius: 16)
        fingerCircle.fillColor = teal.withAlphaComponent(0.15)
        fingerCircle.strokeColor = teal.withAlphaComponent(0.6)
        fingerCircle.lineWidth = 1.5
        fingerCircle.position = CGPoint(x: 0, y: iconCenterY)
        fingerCircle.name = "choose_touch"
        touchCard.addChild(fingerCircle)

        // Arrow pointing right from the circle
        let arrowLine = SKSpriteNode(color: teal.withAlphaComponent(0.7),
                                      size: CGSize(width: 24, height: 2))
        arrowLine.position = CGPoint(x: 20, y: iconCenterY)
        arrowLine.anchorPoint = CGPoint(x: 0, y: 0.5)
        arrowLine.name = "choose_touch"
        touchCard.addChild(arrowLine)

        let arrowHead = SKLabelNode(fontNamed: "Courier-Bold")
        arrowHead.text = "\u{25B6}"
        arrowHead.fontSize = 10
        arrowHead.fontColor = teal.withAlphaComponent(0.7)
        arrowHead.verticalAlignmentMode = .center
        arrowHead.position = CGPoint(x: 46, y: iconCenterY)
        arrowHead.name = "choose_touch"
        touchCard.addChild(arrowHead)

        // Inner dot (fingertip)
        let fingerDot = SKShapeNode(circleOfRadius: 5)
        fingerDot.fillColor = teal.withAlphaComponent(0.5)
        fingerDot.strokeColor = .clear
        fingerDot.position = CGPoint(x: 0, y: iconCenterY)
        fingerDot.name = "choose_touch"
        touchCard.addChild(fingerDot)

        overlay.addChild(touchCard)

        addChild(overlay)
        tryoutOverlay = overlay
    }

    func showTouchSubOptions() {
        tryoutPhase = .touchOptions
        tryoutOverlay?.removeFromParent()
        clearDemoLayer()
        clearSchemeUI()

        let overlay = SKNode()
        overlay.zPosition = 140
        overlay.name = "tryout_overlay"

        // Dim background
        let dim = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7), size: frame.size)
        dim.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dim)

        let teal = UIColor(hex: "#2dd4bf")
        let darkBg = UIColor(hex: "#1e293b")
        let activeBg = UIColor(hex: "#0d2625")

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "CHOOSE TOUCH STYLE"
        title.fontSize = 16
        title.fontColor = teal
        title.position = CGPoint(x: frame.midX, y: frame.midY + 140)
        overlay.addChild(title)

        // 3 rows, one per touch scheme
        let touchSchemes = ControlScheme.touchSchemes  // virtualJoystick, dragAnywhere, followFinger
        let rowW: CGFloat = frame.width - 40
        let rowH: CGFloat = 64
        var rowY = frame.midY + 80

        for scheme in touchSchemes {
            let isSelected = scheme == tryoutSelectedScheme
            let row = SKNode()
            row.name = "touch_choose_\(scheme.rawValue)"
            row.position = CGPoint(x: frame.midX, y: rowY)

            let bg = SKShapeNode(rectOf: CGSize(width: rowW, height: rowH), cornerRadius: 8)
            bg.fillColor = isSelected ? activeBg : darkBg.withAlphaComponent(0.3)
            bg.strokeColor = isSelected ? teal : .clear
            bg.lineWidth = isSelected ? 1.5 : 0
            bg.name = "touch_choose_\(scheme.rawValue)"
            row.addChild(bg)

            // Scheme name - left aligned, 13pt bold
            let nameLabel = SKLabelNode(fontNamed: "Courier-Bold")
            nameLabel.text = scheme.displayName
            nameLabel.fontSize = 13
            nameLabel.fontColor = isSelected ? teal : .white
            nameLabel.verticalAlignmentMode = .center
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -rowW / 2 + 16, y: 10)
            nameLabel.name = "touch_choose_\(scheme.rawValue)"
            row.addChild(nameLabel)

            // Star badge on virtualJoystick
            if scheme.isRecommended {
                let star = SKLabelNode(fontNamed: "Courier-Bold")
                star.text = "\u{2605}"
                star.fontSize = 13
                star.fontColor = UIColor(hex: "#fbbf24")
                star.verticalAlignmentMode = .center
                star.horizontalAlignmentMode = .left
                let nameWidth = nameLabel.frame.width
                star.position = CGPoint(x: -rowW / 2 + 16 + nameWidth + 6, y: 10)
                star.name = "touch_choose_\(scheme.rawValue)"
                row.addChild(star)
            }

            // Subtitle below name
            let subLabel = SKLabelNode(fontNamed: "Courier")
            subLabel.text = scheme.subtitle
            subLabel.fontSize = 10
            subLabel.fontColor = UIColor(hex: "#64748b")
            subLabel.verticalAlignmentMode = .center
            subLabel.horizontalAlignmentMode = .left
            subLabel.position = CGPoint(x: -rowW / 2 + 16, y: -12)
            subLabel.name = "touch_choose_\(scheme.rawValue)"
            row.addChild(subLabel)

            // Radio dot on right
            let dot = SKLabelNode(fontNamed: "Courier-Bold")
            dot.text = isSelected ? "\u{25CF}" : "\u{25CB}"
            dot.fontSize = 16
            dot.fontColor = isSelected ? teal : UIColor(hex: "#64748b")
            dot.verticalAlignmentMode = .center
            dot.position = CGPoint(x: rowW / 2 - 20, y: 0)
            dot.name = "touch_choose_\(scheme.rawValue)"
            row.addChild(dot)

            overlay.addChild(row)
            rowY -= rowH + 8
        }

        // [TRY IT] button — only visible when a scheme is selected
        let hasSelection = ControlScheme.touchSchemes.contains(tryoutSelectedScheme)
        if hasSelection {
            let tryBtn = SKNode()
            tryBtn.name = "tryout_try_it"
            tryBtn.position = CGPoint(x: frame.midX, y: rowY - 16)

            let tryBg = SKShapeNode(rectOf: CGSize(width: rowW, height: 48), cornerRadius: 8)
            tryBg.fillColor = teal
            tryBg.strokeColor = .clear
            tryBg.name = "tryout_try_it"
            tryBtn.addChild(tryBg)

            let tryLabel = SKLabelNode(fontNamed: "Courier-Bold")
            tryLabel.text = "TRY IT"
            tryLabel.fontSize = 14
            tryLabel.fontColor = UIColor(hex: "#020617")
            tryLabel.verticalAlignmentMode = .center
            tryLabel.name = "tryout_try_it"
            tryBtn.addChild(tryLabel)

            overlay.addChild(tryBtn)
        }

        // [BACK] button at bottom-left
        let safeB = view?.safeAreaInsets.bottom ?? 0
        let backBtn = SKNode()
        backBtn.name = "touch_back"
        backBtn.position = CGPoint(x: 66, y: safeB + 40)

        let backBg = SKShapeNode(rectOf: CGSize(width: 100, height: 44), cornerRadius: 8)
        backBg.fillColor = UIColor(hex: "#0f172a")
        backBg.strokeColor = teal
        backBg.lineWidth = 1.5
        backBg.name = "touch_back"
        backBtn.addChild(backBg)

        let backLabel = SKLabelNode(fontNamed: "Courier-Bold")
        backLabel.text = "\u{25C0} BACK"
        backLabel.fontSize = 12
        backLabel.fontColor = teal
        backLabel.verticalAlignmentMode = .center
        backLabel.name = "touch_back"
        backBtn.addChild(backLabel)

        overlay.addChild(backBtn)

        addChild(overlay)
        tryoutOverlay = overlay
    }

    // MARK: - Touch Tryout

    func startTouchTryout() {
        tryoutPhase = .trying
        tryoutElapsedFrames = 0
        tryoutOverlay?.removeFromParent()
        tryoutOverlay = nil
        tryoutTimerLabel = nil
        tryoutCountdownBar = nil
        clearDemoLayer()

        let scheme = tryoutSelectedScheme

        // Reset player to spawn
        playerCol = spawnCol
        playerRow = spawnRow
        updatePlayerPosition()

        // Setup scheme-specific UI
        clearSchemeUI()
        setupSchemeUI(for: scheme)

        // Build tryout overlay
        let overlay = SKNode()
        overlay.zPosition = 140
        overlay.name = "tryout_overlay"

        let teal = UIColor(hex: "#2dd4bf")
        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54

        // Countdown bar at top
        let barW = frame.width - 40
        let barH: CGFloat = 4
        let barY = frame.height - safeTop - 20

        let barBg = SKSpriteNode(color: UIColor(hex: "#1e293b"), size: CGSize(width: barW, height: barH))
        barBg.position = CGPoint(x: frame.midX, y: barY)
        barBg.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        overlay.addChild(barBg)

        let countdownBar = SKSpriteNode(color: teal, size: CGSize(width: barW, height: barH))
        countdownBar.position = CGPoint(x: frame.midX - barW / 2, y: barY)
        countdownBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        overlay.addChild(countdownBar)
        tryoutCountdownBar = countdownBar

        // Scheme name label below bar
        let nameLabel = SKLabelNode(fontNamed: "Courier-Bold")
        nameLabel.text = "TRYING: \(scheme.displayName)"
        nameLabel.fontSize = 11
        nameLabel.fontColor = teal
        nameLabel.position = CGPoint(x: frame.midX, y: barY - 20)
        overlay.addChild(nameLabel)

        addChild(overlay)
        tryoutOverlay = overlay
    }

    func showTryoutConfirmButtons() {
        guard let overlay = tryoutOverlay else { return }

        // Remove any existing confirm buttons
        overlay.childNode(withName: "tryout_good")?.removeFromParent()
        overlay.childNode(withName: "tryout_another")?.removeFromParent()

        let teal = UIColor(hex: "#2dd4bf")
        let safeB = view?.safeAreaInsets.bottom ?? 0
        let btnY = safeB + 40

        // "THIS IS GOOD" button (teal bg)
        let goodBtn = SKNode()
        goodBtn.name = "tryout_good"
        goodBtn.position = CGPoint(x: frame.midX + 70, y: btnY)

        let goodBg = SKShapeNode(rectOf: CGSize(width: 140, height: 48), cornerRadius: 8)
        goodBg.fillColor = teal
        goodBg.strokeColor = .clear
        goodBg.name = "tryout_good"
        goodBtn.addChild(goodBg)

        let goodLabel = SKLabelNode(fontNamed: "Courier-Bold")
        goodLabel.text = "THIS IS GOOD"
        goodLabel.fontSize = 11
        goodLabel.fontColor = UIColor(hex: "#020617")
        goodLabel.verticalAlignmentMode = .center
        goodLabel.name = "tryout_good"
        goodBtn.addChild(goodLabel)

        overlay.addChild(goodBtn)

        // "TRY ANOTHER" button (outline)
        let anotherBtn = SKNode()
        anotherBtn.name = "tryout_another"
        anotherBtn.position = CGPoint(x: frame.midX - 70, y: btnY)

        let anotherBg = SKShapeNode(rectOf: CGSize(width: 120, height: 48), cornerRadius: 8)
        anotherBg.fillColor = UIColor(hex: "#0f172a")
        anotherBg.strokeColor = teal
        anotherBg.lineWidth = 1.5
        anotherBg.name = "tryout_another"
        anotherBtn.addChild(anotherBg)

        let anotherLabel = SKLabelNode(fontNamed: "Courier-Bold")
        anotherLabel.text = "TRY ANOTHER"
        anotherLabel.fontSize = 10
        anotherLabel.fontColor = teal
        anotherLabel.verticalAlignmentMode = .center
        anotherLabel.name = "tryout_another"
        anotherBtn.addChild(anotherLabel)

        overlay.addChild(anotherBtn)
    }

    func pulseTryoutConfirmButtons() {
        guard let overlay = tryoutOverlay else { return }
        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 0.4),
            SKAction.scale(to: 1.0, duration: 0.4)
        ]))
        overlay.childNode(withName: "tryout_good")?.run(pulse, withKey: "pulse")
        overlay.childNode(withName: "tryout_another")?.run(pulse, withKey: "pulse")
    }

    func confirmControlChoice() {
        // Save the selection
        activeControlScheme = tryoutSelectedScheme
        activeScheme = tryoutSelectedScheme
        UserDefaults.standard.set(true, forKey: "pg_controls_chosen")

        // Clean up tryout UI
        tryoutOverlay?.removeFromParent()
        tryoutOverlay = nil
        tryoutCountdownBar = nil
        clearSchemeUI()
        clearDemoLayer()

        // Reset the tutorial level fully
        resetTutorialLevel()

        // Show "GET READY..." message then proceed to step 1
        let readyLabel = SKLabelNode(fontNamed: "Courier-Bold")
        readyLabel.text = "GET READY..."
        readyLabel.fontSize = 28
        readyLabel.fontColor = UIColor(hex: "#2dd4bf")
        readyLabel.position = CGPoint(x: frame.midX, y: frame.midY)
        readyLabel.zPosition = 200
        readyLabel.alpha = 0
        addChild(readyLabel)

        readyLabel.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 1.0, duration: 0.5),
            SKAction.wait(forDuration: 0.8),
            SKAction.fadeAlpha(to: 0.0, duration: 0.3),
            SKAction.removeFromParent(),
            SKAction.run { [weak self] in
                self?.showStep(1)
            }
        ]))
    }

    func startTryoutScheme(_ index: Int) {
        tryoutPhase = .trying
        tryoutSchemeIndex = index
        tryoutElapsedFrames = 0
        tryoutOverlay?.removeFromParent()
        tryoutOverlay = nil
        tryoutTimerLabel = nil
        clearDemoLayer()

        let schemes = ControlScheme.allCases
        guard index < schemes.count else {
            showTryoutChoose()
            return
        }

        let scheme = schemes[index]
        tryoutSelectedScheme = scheme

        // Reset player to spawn
        playerCol = spawnCol
        playerRow = spawnRow
        updatePlayerPosition()

        // Setup scheme-specific UI (indicators, joystick, dpad, etc.)
        clearSchemeUI()
        setupSchemeUI(for: scheme)

        // Build overlay with instruction card and nav buttons
        let overlay = SKNode()
        overlay.zPosition = 140
        overlay.name = "tryout_overlay"

        // --- Instruction Card at top ---
        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54
        let cardW: CGFloat = frame.width - 32
        let cardH: CGFloat = 100
        let cardY = frame.height - safeTop - 12 - cardH / 2

        let cardBg = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 10)
        cardBg.fillColor = UIColor(hex: "#0a1628").withAlphaComponent(0.92)
        cardBg.strokeColor = UIColor(hex: "#2dd4bf")
        cardBg.lineWidth = 1
        cardBg.position = CGPoint(x: frame.midX, y: cardY)
        overlay.addChild(cardBg)

        // Scheme-specific instruction content
        let titleText: String
        let instructionLines: [String]

        switch scheme {
        case .followFinger:
            titleText = "FOLLOW FINGER"
            instructionLines = [
                "Tap near your character, then drag to move",
                "Double-tap elsewhere to dig"
            ]
        case .dragAnywhere:
            titleText = "DRAG ANYWHERE"
            instructionLines = [
                "Press anywhere and drag in a direction to move",
                "Double-tap to dig"
            ]
        case .virtualJoystick:
            titleText = "JOYSTICK"
            instructionLines = [
                "Press lower screen \u{2014} joystick appears at touch",
                "Drag to move, double-tap to dig"
            ]
        case .dpad:
            titleText = "D-PAD"
            instructionLines = [
                "Fixed direction buttons (bottom-left)",
                "Orange DIG buttons (bottom-right)"
            ]
        }

        let teal = UIColor(hex: "#2dd4bf")
        let titleLabel = SKLabelNode(fontNamed: "Courier-Bold")
        titleLabel.text = titleText
        titleLabel.fontSize = 13
        titleLabel.fontColor = scheme.isRecommended ? UIColor(hex: "#fbbf24") : teal
        titleLabel.position = CGPoint(x: frame.midX, y: cardY + cardH / 2 - 24)
        overlay.addChild(titleLabel)

        for (i, line) in instructionLines.enumerated() {
            let instrLabel = SKLabelNode(fontNamed: "Courier")
            instrLabel.text = line
            instrLabel.fontSize = 9
            instrLabel.fontColor = UIColor(hex: "#94a3b8")
            instrLabel.position = CGPoint(x: frame.midX, y: cardY + cardH / 2 - 42 - CGFloat(i) * 16)
            overlay.addChild(instrLabel)
        }

        // --- Timer label (count-up, top-left area below card) ---
        let timerLabel = SKLabelNode(fontNamed: "Courier")
        timerLabel.text = "0:00"
        timerLabel.fontSize = 9
        timerLabel.fontColor = UIColor(hex: "#64748b")
        timerLabel.horizontalAlignmentMode = .left
        timerLabel.position = CGPoint(x: 20, y: cardY - cardH / 2 - 16)
        overlay.addChild(timerLabel)
        tryoutTimerLabel = timerLabel

        // --- NEXT button (bottom-right, teal bg, 120x52, pulse) ---
        let nextBtn = SKNode()
        nextBtn.name = "tryout_next"
        let safeB = view?.safeAreaInsets.bottom ?? 0
        nextBtn.position = CGPoint(x: frame.width - 76, y: safeB + 40)
        let nextBg = SKShapeNode(rectOf: CGSize(width: 120, height: 52), cornerRadius: 8)
        nextBg.fillColor = teal
        nextBg.strokeColor = .clear
        nextBg.name = "tryout_next"
        nextBtn.addChild(nextBg)
        let nextLabel = SKLabelNode(fontNamed: "Courier-Bold")
        nextLabel.text = index < schemes.count - 1 ? "NEXT \u{25B6}" : "CHOOSE"
        nextLabel.fontSize = 14
        nextLabel.fontColor = UIColor(hex: "#020617")
        nextLabel.verticalAlignmentMode = .center
        nextLabel.name = "tryout_next"
        nextBtn.addChild(nextLabel)
        nextBtn.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.05, duration: 0.6),
            SKAction.scale(to: 1.0, duration: 0.6)
        ])))
        overlay.addChild(nextBtn)

        // --- PREV button (bottom-left, dark bg teal border, 100x44, hidden on scheme 0) ---
        if index > 0 {
            let prevBtn = SKNode()
            prevBtn.name = "tryout_prev"
            prevBtn.position = CGPoint(x: 66, y: safeB + 40)
            let prevBg = SKShapeNode(rectOf: CGSize(width: 100, height: 44), cornerRadius: 8)
            prevBg.fillColor = UIColor(hex: "#0f172a")
            prevBg.strokeColor = teal
            prevBg.lineWidth = 1.5
            prevBg.name = "tryout_prev"
            prevBtn.addChild(prevBg)
            let prevLabel = SKLabelNode(fontNamed: "Courier-Bold")
            prevLabel.text = "\u{25C0} PREV"
            prevLabel.fontSize = 12
            prevLabel.fontColor = teal
            prevLabel.verticalAlignmentMode = .center
            prevLabel.name = "tryout_prev"
            prevBtn.addChild(prevLabel)
            overlay.addChild(prevBtn)
        }

        // --- SKIP TO CHOOSE button (top-right, muted) ---
        let skip = SKLabelNode(fontNamed: "Courier")
        skip.text = "SKIP TO CHOOSE"
        skip.fontSize = 9
        skip.fontColor = UIColor(hex: "#64748b")
        skip.horizontalAlignmentMode = .right
        skip.position = CGPoint(x: frame.width - 20, y: frame.height - safeTop - 10)
        skip.name = "tryout_skip"
        overlay.addChild(skip)

        addChild(overlay)
        tryoutOverlay = overlay

        // --- Scheme transition label ("STYLE X OF 6" fade in/out) ---
        let transLabel = SKLabelNode(fontNamed: "Courier-Bold")
        transLabel.text = "STYLE \(index + 1) OF \(ControlScheme.allCases.count)"
        transLabel.fontSize = 22
        transLabel.fontColor = teal
        transLabel.position = CGPoint(x: frame.midX, y: frame.midY)
        transLabel.zPosition = 200
        transLabel.alpha = 0
        addChild(transLabel)
        transLabel.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.9, duration: 0.2),
            SKAction.wait(forDuration: 0.6),
            SKAction.fadeAlpha(to: 0, duration: 0.3),
            SKAction.removeFromParent()
        ]))
    }

    func updateTryoutProgress() {
        guard tryoutPhase == .trying else { return }
        tryoutElapsedFrames += 1

        // Update countdown bar
        if let bar = tryoutCountdownBar {
            let progress = max(0, 1.0 - CGFloat(tryoutElapsedFrames) / CGFloat(tryoutDuration))
            let fullWidth = frame.width - 40
            bar.size.width = fullWidth * progress
        }

        // Update timer label (legacy, for old tryout flow)
        let totalSeconds = tryoutElapsedFrames / 60
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        tryoutTimerLabel?.text = "\(mins):\(String(format: "%02d", secs))"

        // Show confirm/retry buttons at halfway, pulse at end
        if tryoutElapsedFrames == tryoutDuration / 2 {
            showTryoutConfirmButtons()
        }
        if tryoutElapsedFrames == tryoutDuration {
            pulseTryoutConfirmButtons()
        }
    }

    func showTryoutChoose() {
        tryoutPhase = .choosing
        tryoutOverlay?.removeFromParent()
        clearDemoLayer()
        clearSchemeUI()

        let overlay = SKNode()
        overlay.zPosition = 140
        overlay.name = "tryout_overlay"

        // Dim
        let dim = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7), size: frame.size)
        dim.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dim)

        let tealColor = UIColor(hex: "#2dd4bf")
        let darkColor = UIColor(hex: "#1e293b")
        let activeBg = UIColor(hex: "#0d2625")

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "CHOOSE YOUR STYLE"
        title.fontSize = 18
        title.fontColor = tealColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + 200)
        overlay.addChild(title)

        // 6 rows — 60pt tall, left-aligned scheme name 13pt bold, subtitle 10pt muted, radio on right
        let rowW: CGFloat = frame.width - 24
        let rowH: CGFloat = 60
        var rowY = frame.midY + 160

        for scheme in ControlScheme.allCases {
            let isActive = scheme == tryoutSelectedScheme
            let row = SKNode()
            row.name = "choose_\(scheme.rawValue)"
            row.position = CGPoint(x: frame.midX, y: rowY)

            let bg = SKShapeNode(rectOf: CGSize(width: rowW, height: rowH), cornerRadius: 6)
            bg.fillColor = isActive ? activeBg : darkColor.withAlphaComponent(0.3)
            bg.strokeColor = .clear
            bg.name = "choose_\(scheme.rawValue)"
            row.addChild(bg)

            // Active left border accent
            if isActive {
                let leftBorder = SKSpriteNode(color: tealColor, size: CGSize(width: 3, height: rowH))
                leftBorder.position = CGPoint(x: -rowW / 2 + 1.5, y: 0)
                leftBorder.name = "choose_\(scheme.rawValue)"
                row.addChild(leftBorder)
            }

            // Scheme name — left aligned, 13pt bold
            let nameLabel = SKLabelNode(fontNamed: "Courier-Bold")
            nameLabel.text = scheme.displayName
            nameLabel.fontSize = 13
            nameLabel.fontColor = isActive ? tealColor : .white
            nameLabel.verticalAlignmentMode = .center
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -rowW / 2 + 16, y: 8)
            nameLabel.name = "choose_\(scheme.rawValue)"
            row.addChild(nameLabel)

            // Gold star for TAP ZONES
            if scheme.isRecommended {
                let star = SKLabelNode(fontNamed: "Courier-Bold")
                star.text = "\u{2605}"
                star.fontSize = 13
                star.fontColor = UIColor(hex: "#fbbf24")
                star.verticalAlignmentMode = .center
                star.horizontalAlignmentMode = .left
                let nameWidth = nameLabel.frame.width
                star.position = CGPoint(x: -rowW / 2 + 16 + nameWidth + 6, y: 8)
                star.name = "choose_\(scheme.rawValue)"
                row.addChild(star)
            }

            // Subtitle — 10pt muted below name
            let subLabel = SKLabelNode(fontNamed: "Courier")
            subLabel.text = scheme.subtitle
            subLabel.fontSize = 10
            subLabel.fontColor = UIColor(hex: "#64748b")
            subLabel.verticalAlignmentMode = .center
            subLabel.horizontalAlignmentMode = .left
            subLabel.position = CGPoint(x: -rowW / 2 + 16, y: -10)
            subLabel.name = "choose_\(scheme.rawValue)"
            row.addChild(subLabel)

            // Radio dot on right
            let dot = SKLabelNode(fontNamed: "Courier-Bold")
            dot.text = isActive ? "\u{25CF}" : "\u{25CB}"
            dot.fontSize = 16
            dot.fontColor = isActive ? tealColor : UIColor(hex: "#64748b")
            dot.verticalAlignmentMode = .center
            dot.position = CGPoint(x: rowW / 2 - 20, y: 0)
            dot.name = "choose_\(scheme.rawValue)"
            row.addChild(dot)

            overlay.addChild(row)
            rowY -= rowH + 4
        }

        // Confirm button — full width, 52pt, teal bg
        let confirmBtn = SKNode()
        confirmBtn.name = "tryout_confirm"
        confirmBtn.position = CGPoint(x: frame.midX, y: rowY - 14)

        let confirmBg = SKShapeNode(rectOf: CGSize(width: rowW, height: 52), cornerRadius: 8)
        confirmBg.fillColor = tealColor
        confirmBg.strokeColor = .clear
        confirmBg.name = "tryout_confirm"
        confirmBtn.addChild(confirmBg)

        let confirmLabel = SKLabelNode(fontNamed: "Courier-Bold")
        confirmLabel.text = "CONFIRM \u{2014} LET'S PLAY"
        confirmLabel.fontSize = 14
        confirmLabel.fontColor = UIColor(hex: "#020617")
        confirmLabel.verticalAlignmentMode = .center
        confirmLabel.name = "tryout_confirm"
        confirmBtn.addChild(confirmLabel)

        overlay.addChild(confirmBtn)

        // "You can change controls anytime in Settings" — 9pt muted below
        let changeLater = SKLabelNode(fontNamed: "Courier")
        changeLater.text = "You can change controls anytime in Settings"
        changeLater.fontSize = 9
        changeLater.fontColor = UIColor(hex: "#64748b")
        changeLater.position = CGPoint(x: frame.midX, y: rowY - 48)
        overlay.addChild(changeLater)

        addChild(overlay)
        tryoutOverlay = overlay
        tryoutChooseNode = overlay
    }

    func handleTryoutTouch(at location: CGPoint, nodes touchedNodes: [SKNode]) {
        for node in touchedNodes {
            let name = node.name ?? node.parent?.name ?? ""

            switch tryoutPhase {
            case .intro:
                // D-PAD card tapped — select dpad and proceed directly
                if name == "choose_dpad" {
                    HapticManager.shared.buttonTap()
                    tryoutSelectedScheme = .dpad
                    activeScheme = .dpad
                    confirmControlChoice()
                    return
                }
                // TOUCH card tapped — show touch sub-options
                if name == "choose_touch" {
                    HapticManager.shared.buttonTap()
                    // Default to virtualJoystick (recommended) for touch
                    tryoutSelectedScheme = .virtualJoystick
                    showTouchSubOptions()
                    return
                }

            case .touchOptions:
                // Touch scheme row tapped
                if name.hasPrefix("touch_choose_") {
                    let raw = name.replacingOccurrences(of: "touch_choose_", with: "")
                    if let scheme = ControlScheme(rawValue: raw) {
                        tryoutSelectedScheme = scheme
                        HapticManager.shared.buttonTap()
                        showTouchSubOptions()  // rebuild to show selection
                        return
                    }
                }
                // [TRY IT] button tapped — start 8-second tryout
                if name == "tryout_try_it" {
                    HapticManager.shared.buttonTap()
                    startTouchTryout()
                    return
                }
                // [BACK] button tapped — go back to D-PAD vs TOUCH
                if name == "touch_back" {
                    HapticManager.shared.buttonTap()
                    showTryoutIntro()
                    return
                }

            case .trying:
                // Confirm/retry buttons during tryout
                if name == "tryout_good" {
                    HapticManager.shared.buttonTap()
                    confirmControlChoice()
                    return
                }
                if name == "tryout_another" {
                    HapticManager.shared.buttonTap()
                    clearSchemeUI()
                    showTouchSubOptions()
                    return
                }

            case .choosing:
                if name.hasPrefix("choose_") {
                    let raw = name.replacingOccurrences(of: "choose_", with: "")
                    if let scheme = ControlScheme(rawValue: raw) {
                        tryoutSelectedScheme = scheme
                        HapticManager.shared.buttonTap()
                        showTryoutChoose()  // rebuild to update selection
                        return
                    }
                }
                if name == "tryout_confirm" {
                    HapticManager.shared.buttonTap()
                    confirmControlChoice()
                    return
                }
            }
        }
    }

    // MARK: - Tutorial Level Reset

    func resetTutorialLevel() {
        // Rebuild grid from tutorial layout
        buildGrid()

        // Reset gold count
        goldCollected = 0

        // Clear all holes
        for hole in holes {
            tileLayer.childNode(withName: "hole_\(hole.col)_\(hole.row)")?.removeFromParent()
        }
        holes.removeAll()

        // Remove enemy if present
        enemyNode?.removeFromParent()
        enemyNode = nil
        enemyActive = false

        // Respawn player at spawn position
        playerCol = spawnCol
        playerRow = spawnRow
        updatePlayerPosition()
    }

    // MARK: - Tutorial Steps

    func showStep(_ step: Int) {
        currentStep = step
        stepCompleted = false
        hasMoved = false
        hasClimbed = false
        hasDug = false
        hasTrapped = false

        calloutNode?.removeFromParent()
        dimNode?.removeFromParent()
        clearDemoLayer()

        // Stop any orb pulse actions from previous steps
        for r in 0..<ROWS {
            for c in 0..<COLS {
                if grid[r][c] == .gold {
                    tileLayer.childNode(withName: "tile_\(c)_\(r)")?.removeAction(forKey: "orb_pulse")
                    tileLayer.childNode(withName: "tile_\(c)_\(r)")?.setScale(1.0)
                }
            }
        }

        if step >= totalSteps {
            completeTutorial()
            return
        }

        // Step 0 = control tryout
        if step == 0 {
            showControlTryout()
            return
        }

        // Step 6 = GO recap (no callout card)
        if step == 6 {
            showGoStep()
            return
        }

        // Setup control scheme UI for gameplay steps
        if step >= 1 && step <= 5 {
            setupSchemeUI(for: activeScheme)
        }

        // Show dim background
        let dim = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.55), size: frame.size)
        dim.position = CGPoint(x: frame.midX, y: frame.midY)
        dim.zPosition = 90
        uiLayer.addChild(dim)
        dimNode = dim

        // Build callout card
        let card = buildCallout(for: step)
        card.zPosition = 95
        card.alpha = 0
        card.setScale(0.85)
        uiLayer.addChild(card)
        calloutNode = card

        let fadeIn = SKAction.fadeAlpha(to: 1.0, duration: 0.25)
        let scaleUp = SKAction.scale(to: 1.0, duration: 0.25)
        scaleUp.timingMode = .easeOut
        card.run(SKAction.group([fadeIn, scaleUp]))

        // Spawn enemy on step 5 (trap tutorial)
        if step == 5 {
            spawnEnemy()
        }
    }

    // MARK: - Scheme-Specific Instruction Helpers

    func tutorialMoveInstruction() -> String {
        switch activeScheme {
        case .dragAnywhere: return "Press anywhere and drag\nto move your character"
        case .followFinger: return "Tap near your character\nthen drag to move"
        case .virtualJoystick: return "Touch the lower screen\nDrag the joystick to move"
        case .dpad: return "Press the arrow buttons\non the D-Pad to move"
        }
    }

    func tutorialClimbInstruction() -> String {
        switch activeScheme {
        case .dragAnywhere: return "Drag UP or DOWN\nwhile on a ladder"
        case .followFinger: return "Drag UP or DOWN\nwhile near a ladder"
        case .virtualJoystick: return "Push joystick UP or DOWN\nwhile on a ladder"
        case .dpad: return "Press UP or DOWN arrows\nwhile on a ladder"
        }
    }

    func tutorialDigInstruction() -> String {
        switch activeScheme {
        case .dragAnywhere: return "Double-tap LEFT half = dig left\nDouble-tap RIGHT half = dig right"
        case .followFinger: return "Double-tap anywhere to dig\nin the direction you're facing"
        case .virtualJoystick: return "Double-tap LEFT half = dig left\nDouble-tap RIGHT half = dig right"
        case .dpad: return "Tap the orange DIG buttons\non the right side"
        }
    }

    func buildCallout(for step: Int) -> SKNode {
        let container = SKNode()
        let cardW: CGFloat = frame.width - 48
        let cardH: CGFloat = 140
        let padding: CGFloat = 16

        // Steps 1-5 use callouts. step-1 indexes into arrays.
        let idx = step - 1
        // Position card at true center of screen so d-pad is never covered
        container.position = CGPoint(x: frame.midX, y: frame.midY)

        let bg = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 12)
        bg.fillColor = UIColor(hex: "#0a1628").withAlphaComponent(0.95)
        bg.strokeColor = UIColor(hex: "#2dd4bf")
        bg.lineWidth = 1.5
        container.addChild(bg)

        let titles = ["MOVE", "CLIMB", "COLLECT", "DIG", "TRAP ENEMIES"]
        let bodies: [String]
        let moveBody = tutorialMoveInstruction()
        let climbBody = tutorialClimbInstruction()
        let digBody = tutorialDigInstruction()
        bodies = [
            moveBody,
            climbBody,
            "Walk over orbs to collect them\nGet ALL orbs to complete the level",
            digBody,
            "Dig holes to trap enemies\nThey will fall in!"
        ]
        let hints = [
            "MOVE TO CONTINUE",
            "CLIMB A LADDER",
            "COLLECT AN ORB",
            "DIG A HOLE",
            "TRAP THE ENEMY"
        ]

        guard idx >= 0 && idx < titles.count else { return container }

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = titles[idx]
        title.fontSize = 22
        title.fontColor = UIColor(hex: "#2dd4bf")
        title.position = CGPoint(x: 0, y: cardH / 2 - padding - 18)
        container.addChild(title)

        let bodyLines = bodies[idx].split(separator: "\n")
        for (i, line) in bodyLines.enumerated() {
            let label = SKLabelNode(fontNamed: "Courier")
            label.text = String(line)
            label.fontSize = 15
            label.fontColor = UIColor(hex: "#f8fafc")
            label.position = CGPoint(x: 0, y: cardH / 2 - padding - 42 - CGFloat(i) * 21)
            container.addChild(label)
        }

        let hint = SKLabelNode(fontNamed: "Courier-Bold")
        hint.text = hints[idx]
        hint.fontSize = 13
        hint.fontColor = UIColor(hex: "#0d9488")
        hint.position = CGPoint(x: 0, y: -cardH / 2 + padding + 14)
        container.addChild(hint)

        let pulse = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.3, duration: 0.6),
            SKAction.fadeAlpha(to: 1.0, duration: 0.6)
        ])
        hint.run(SKAction.repeatForever(pulse))

        // Step dots (5 dots for steps 1-5)
        let dotCount = 5
        let dotY: CGFloat = -cardH / 2 + padding - 2
        let dotSpacing: CGFloat = 14
        let totalDotsW = CGFloat(dotCount) * dotSpacing
        let dotStartX = -totalDotsW / 2
        for i in 0..<dotCount {
            let dot = SKShapeNode(circleOfRadius: 3)
            dot.fillColor = i == idx ? UIColor(hex: "#2dd4bf") : UIColor(hex: "#94a3b8").withAlphaComponent(0.3)
            dot.strokeColor = .clear
            dot.position = CGPoint(x: dotStartX + CGFloat(i) * dotSpacing, y: dotY)
            container.addChild(dot)
        }

        return container
    }

    func checkStepCompletion() {
        guard !stepCompleted else { return }

        var completed = false
        switch currentStep {
        case 1: completed = hasMoved
        case 2: completed = hasClimbed
        case 3: completed = goldCollected > 0
        case 4: completed = hasDug
        case 5: completed = hasTrapped
        default: break
        }

        if completed {
            stepCompleted = true
            let wait = SKAction.wait(forDuration: 0.6)
            let advance = SKAction.run { [weak self] in
                guard let self else { return }
                self.showStep(self.currentStep + 1)
            }
            run(SKAction.sequence([wait, advance]))
        }
    }

    func completeTutorial() {
        UserDefaults.standard.set(true, forKey: "pg_tutorial_seen")
        guard let view = self.view else { return }

        // Show objective slides if not yet seen
        if !UserDefaults.standard.bool(forKey: "pg_objectives_seen") {
            let slides = ObjectiveSlidesScene(size: view.bounds.size)
            slides.scaleMode = .resizeFill
            view.presentScene(slides, transition: SKTransition.fade(withDuration: 0.5))
            return
        }

        let menu = MainMenuScene(size: view.bounds.size)
        menu.scaleMode = .resizeFill
        MusicManager.shared.playMenu()
        view.presentScene(menu, transition: SKTransition.fade(withDuration: 0.5))
    }

    // MARK: - Game Loop

    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let dt = currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        accumulator += min(dt, 0.1)

        while accumulator >= fixedDt {
            accumulator -= fixedDt
            tick()
        }

        updatePlayerPosition()
        if enemyActive { updateEnemyPosition() }
    }

    func tick() {
        if currentStep == 0 && tryoutPhase == .trying {
            updateTryoutProgress()
        }
        // Apply scheme input for all steps (step 0 trying + steps 1-6)
        if (currentStep == 0 && tryoutPhase == .trying) || currentStep >= 1 {
            applySchemeInput()
            if inputLeft { moveDir = (dx: -1, dy: 0) }
            else if inputRight { moveDir = (dx: 1, dy: 0) }
            else if inputUp { moveDir = (dx: 0, dy: -1) }
            else if inputDown { moveDir = (dx: 0, dy: 1) }
            else if activeScheme != .dragAnywhere || schemeDragTouch == nil {
                moveDir = (dx: 0, dy: 0)
            }
        }
        if moveDir.dx != 0 || moveDir.dy != 0 {
            moveTimer += 1
            if moveTimer >= moveSpeed {
                moveTimer = 0
                tryMove(dx: moveDir.dx, dy: moveDir.dy)
            }
        }
        checkGoldPickup()
        stepEnemy()
        stepHoles()
    }

    var ladderAssistEnabled: Bool {
        if UserDefaults.standard.object(forKey: "pg_ladder_assist_off") == nil { return true }
        return !UserDefaults.standard.bool(forKey: "pg_ladder_assist_off")
    }

    func tryMove(dx: Int, dy: Int) {
        let nr = playerRow + dy

        if dy != 0 {
            let c = playerCol
            let r = playerRow
            let cur = tileAt(col: c, row: r)
            let onLadder = cur == .ladder

            if dy < 0 {
                // Going UP
                if onLadder && nr >= 0 && isPassable(col: c, row: nr) {
                    playerRow = nr
                    hasClimbed = true
                    checkStepCompletion()
                } else if !onLadder && ladderAssistEnabled {
                    // Ladder assist UP: snap to adjacent ladder
                    for dc in [-1, 1] {
                        let nc = c + dc
                        guard nc >= 0 && nc < COLS else { continue }
                        let ladderHere = tileAt(col: nc, row: r) == .ladder
                        let ladderAbove = r > 0 && tileAt(col: nc, row: r - 1) == .ladder
                        if (ladderHere || ladderAbove) && isPassable(col: nc, row: r) {
                            playerCol = nc
                            if r > 0 && isPassable(col: nc, row: r - 1) { playerRow = r - 1 }
                            hasClimbed = true
                            checkStepCompletion()
                            break
                        }
                    }
                }
            } else {
                // Going DOWN
                let target = tileAt(col: c, row: nr)
                if onLadder && nr < ROWS && isPassable(col: c, row: nr) && !isActiveHole(col: c, row: nr) {
                    playerRow = nr
                    hasClimbed = true
                    checkStepCompletion()
                } else if !onLadder && nr < ROWS && target == .ladder {
                    playerRow = nr
                    hasClimbed = true
                    checkStepCompletion()
                } else if !onLadder && ladderAssistEnabled {
                    // Ladder assist DOWN: snap to adjacent ladder
                    for dc in [-1, 1] {
                        let nc = c + dc
                        guard nc >= 0 && nc < COLS else { continue }
                        let ladderHere = tileAt(col: nc, row: r) == .ladder
                        let ladderBelow = r + 1 < ROWS && tileAt(col: nc, row: r + 1) == .ladder
                        if (ladderHere || ladderBelow) && isPassable(col: nc, row: r) {
                            playerCol = nc
                            if r + 1 < ROWS && isPassable(col: nc, row: r + 1) && !isActiveHole(col: nc, row: r + 1) {
                                playerRow = r + 1
                            }
                            hasClimbed = true
                            checkStepCompletion()
                            break
                        }
                    }
                }
            }
            return
        }

        let nc = playerCol + dx
        guard nc >= 0, nc < COLS, isPassable(col: nc, row: playerRow) else { return }
        playerCol = nc
        playerFacing = dx
        hasMoved = true
        checkStepCompletion()
        applyGravity()
    }

    func applyGravity() {
        let cur = tileAt(col: playerCol, row: playerRow)
        if cur == .ladder || cur == .bar { return }
        while playerRow + 1 < ROWS && !isSolid(col: playerCol, row: playerRow + 1)
              && !isActiveHole(col: playerCol, row: playerRow + 1)
              && tileAt(col: playerCol, row: playerRow) != .ladder {
            playerRow += 1
            if tileAt(col: playerCol, row: playerRow) == .ladder { break }
        }
    }

    func checkGoldPickup() {
        if tileAt(col: playerCol, row: playerRow) == .gold {
            grid[playerRow][playerCol] = .empty
            removeTileNode(col: playerCol, row: playerRow)
            goldCollected += 1
            HapticManager.shared.collectOrb()
            SoundManager.shared.playCollect()
            checkStepCompletion()
        }
    }

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let touchedNodes = nodes(at: location)

        // 1. Check exit button
        for node in touchedNodes {
            if node.name == "tutorial_exit" || node.parent?.name == "tutorial_exit" {
                HapticManager.shared.buttonTap()
                let transition = SKTransition.fade(withDuration: 0.4)
                let menu = MainMenuScene(size: self.size)
                menu.scaleMode = .resizeFill
                view?.presentScene(menu, transition: transition)
                return
            }
        }

        // 2. Step 0 intro/choosing/touchOptions — delegate to handleTryoutTouch and return
        if currentStep == 0 && (tryoutPhase == .intro || tryoutPhase == .choosing || tryoutPhase == .touchOptions) {
            handleTryoutTouch(at: location, nodes: touchedNodes)
            return
        }

        // 3. Step 0 trying — check confirm/retry buttons first, then route to scheme handler
        if currentStep == 0 && tryoutPhase == .trying {
            for node in touchedNodes {
                let name = node.name ?? node.parent?.name ?? ""
                // Confirm/retry buttons during touch tryout
                if name == "tryout_good" {
                    HapticManager.shared.buttonTap()
                    confirmControlChoice()
                    return
                }
                if name == "tryout_another" {
                    HapticManager.shared.buttonTap()
                    clearSchemeUI()
                    showTouchSubOptions()
                    return
                }
                // Legacy nav buttons (for old startTryoutScheme flow if still used)
                if name == "tryout_next" {
                    HapticManager.shared.buttonTap()
                    let next = tryoutSchemeIndex + 1
                    if next < ControlScheme.allCases.count {
                        startTryoutScheme(next)
                    } else {
                        showTryoutChoose()
                    }
                    return
                }
                if name == "tryout_prev" && tryoutSchemeIndex > 0 {
                    HapticManager.shared.buttonTap()
                    startTryoutScheme(tryoutSchemeIndex - 1)
                    return
                }
                if name == "tryout_skip" {
                    HapticManager.shared.buttonTap()
                    showTryoutChoose()
                    return
                }
                if name == "dpad_dig_left" {
                    digHole(direction: -1)
                    return
                }
                if name == "dpad_dig_right" {
                    digHole(direction: 1)
                    return
                }
            }

            // --- Double-tap dig detection (all non-dpad schemes) ---
            if activeScheme != .dpad {
                let now = CACurrentMediaTime()
                let timeDiff = now - lastTapTime
                let locDiff = hypot(location.x - lastTapLocation.x,
                                     location.y - lastTapLocation.y)
                if timeDiff < doubleTapInterval && locDiff < doubleTapMaxDist {
                    if activeScheme == .followFinger {
                        digHole(direction: playerFacing)
                    } else {
                        if location.x < frame.width / 2 {
                            digHole(direction: -1)
                        } else {
                            digHole(direction: 1)
                        }
                    }
                    lastTapTime = 0
                    return
                }
                lastTapTime = now
                lastTapLocation = location
            }

            // Route to scheme-specific touch handler
            switch activeScheme {
            case .followFinger:
                let playerPos = gridToScreen(col: playerCol, row: playerRow)
                let dist = hypot(location.x - playerPos.x, location.y - playerPos.y)
                if dist < 80 {
                    followActive = true
                    followStart = location
                    followTouch = touch
                    showPlayerGlow()
                }

            case .dragAnywhere:
                if schemeDragTouch == nil {
                    schemeDragTouch = touch
                    schemeDragOrigin = location
                }

            case .virtualJoystick:
                if location.y < frame.height * 0.65 && !joystickActive {
                    joystickBegan(at: location)
                    joystickTouch = touch
                }

            case .dpad:
                let dir = dpadZoneFromLocation(location)
                if dir != .none {
                    dpadActiveDir = dir
                    dpadTouch = touch
                    highlightDPadButton(dir)
                }
            }
            return
        }

        // 4. Step 6 "TAP TO CONTINUE" — complete tutorial
        if currentStep == 6 {
            for node in touchedNodes {
                if node.name == "go_continue" {
                    completeTutorial()
                    return
                }
            }
            if calloutNode != nil {
                completeTutorial()
                return
            }
        }

        // 5. Steps 1-6: dismiss callout on tap and show step demo
        if dimNode != nil {
            calloutNode?.removeFromParent()
            calloutNode = nil
            dimNode?.removeFromParent()
            dimNode = nil
            switch currentStep {
            case 1: showMoveDemo()
            case 2: showClimbDemo()
            case 3: showCollectDemo()
            case 4: showDigDemo()
            case 5: showTrapDemo()
            default: break
            }
        }

        // 6. Steps 1-5: use chosen control scheme
        if currentStep >= 1 && currentStep <= 5 {
            // Check for d-pad dig buttons
            for node in touchedNodes {
                let nodeName = node.name ?? node.parent?.name ?? ""
                if nodeName == "dpad_dig_left" { digHole(direction: -1); return }
                if nodeName == "dpad_dig_right" { digHole(direction: 1); return }
            }
            // --- Double-tap dig detection (all non-dpad schemes) ---
            if activeScheme != .dpad {
                let now = CACurrentMediaTime()
                let timeDiff = now - lastTapTime
                let locDiff = hypot(location.x - lastTapLocation.x,
                                     location.y - lastTapLocation.y)
                if timeDiff < doubleTapInterval && locDiff < doubleTapMaxDist {
                    if activeScheme == .followFinger {
                        digHole(direction: playerFacing)
                    } else {
                        if location.x < frame.width / 2 {
                            digHole(direction: -1)
                        } else {
                            digHole(direction: 1)
                        }
                    }
                    lastTapTime = 0
                    return
                }
                lastTapTime = now
                lastTapLocation = location
            }

            // Route to scheme handler
            switch activeScheme {
            case .followFinger:
                let playerPos = gridToScreen(col: playerCol, row: playerRow)
                let dist = hypot(location.x - playerPos.x, location.y - playerPos.y)
                if dist < 80 {
                    followActive = true
                    followStart = location
                    followTouch = touch
                    showPlayerGlow()
                }

            case .dragAnywhere:
                if schemeDragTouch == nil {
                    schemeDragTouch = touch
                    schemeDragOrigin = location
                }

            case .virtualJoystick:
                if location.y < frame.height * 0.65 && !joystickActive {
                    joystickBegan(at: location)
                    joystickTouch = touch
                }

            case .dpad:
                let dir = dpadZoneFromLocation(location)
                if dir != .none {
                    dpadActiveDir = dir
                    dpadTouch = touch
                    highlightDPadButton(dir)
                }
            }
            return
        }

        // 7. Step 6: drag-to-move fallback
        dragStart = location
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        // Step 0 trying: scheme-specific move handling
        if currentStep == 0 && tryoutPhase == .trying {
            switch activeScheme {
            case .followFinger:
                if touch === followTouch && followActive {
                    let dx = location.x - followStart.x
                    let dy = location.y - followStart.y
                    inputLeft = false; inputRight = false; inputUp = false; inputDown = false
                    if hypot(dx, dy) > 28 {
                        followMoving = true
                        if abs(dx) > abs(dy) * 1.2 {
                            if dx > 0 { inputRight = true } else { inputLeft = true }
                        } else {
                            if dy > 0 { inputUp = true } else { inputDown = true }
                        }
                    } else { followMoving = false }
                    followGlowNode?.position = gridToScreen(col: playerCol, row: playerRow)
                }
            case .dragAnywhere:
                if touch === schemeDragTouch {
                    let dx = location.x - schemeDragOrigin.x
                    let dy = location.y - schemeDragOrigin.y
                    inputLeft = false; inputRight = false; inputUp = false; inputDown = false
                    let absDx = abs(dx); let absDy = abs(dy)
                    guard max(absDx, absDy) >= schemeDragThreshold else { return }
                    if absDx > absDy {
                        if dx < 0 { inputLeft = true } else { inputRight = true }
                    } else {
                        if dy > 0 { inputUp = true } else { inputDown = true }
                    }
                }
            case .virtualJoystick:
                if touch === joystickTouch { joystickMoved(to: location) }
            case .dpad:
                if touch === dpadTouch { dpadActiveDir = dpadZoneFromLocation(location); highlightDPadButton(dpadActiveDir) }
            }
            return
        }

        // Steps 1-5: scheme-specific move handling
        if currentStep >= 1 && currentStep <= 5 {
            switch activeScheme {
            case .followFinger:
                if touch === followTouch && followActive {
                    let dx = location.x - followStart.x
                    let dy = location.y - followStart.y
                    inputLeft = false; inputRight = false; inputUp = false; inputDown = false
                    if hypot(dx, dy) > 28 {
                        followMoving = true
                        if abs(dx) > abs(dy) * 1.2 {
                            if dx > 0 { inputRight = true } else { inputLeft = true }
                        } else {
                            if dy > 0 { inputUp = true } else { inputDown = true }
                        }
                    } else { followMoving = false }
                    followGlowNode?.position = gridToScreen(col: playerCol, row: playerRow)
                }
            case .dragAnywhere:
                if touch === schemeDragTouch {
                    let dx = location.x - schemeDragOrigin.x
                    let dy = location.y - schemeDragOrigin.y
                    inputLeft = false; inputRight = false; inputUp = false; inputDown = false
                    let absDx = abs(dx); let absDy = abs(dy)
                    guard max(absDx, absDy) >= schemeDragThreshold else { return }
                    if absDx > absDy {
                        if dx < 0 { inputLeft = true } else { inputRight = true }
                    } else {
                        if dy > 0 { inputUp = true } else { inputDown = true }
                    }
                }
            case .virtualJoystick:
                if touch === joystickTouch { joystickMoved(to: location) }
            case .dpad:
                if touch === dpadTouch { dpadActiveDir = dpadZoneFromLocation(location); highlightDPadButton(dpadActiveDir) }
            }
            return
        }

        // Step 6: drag-to-move
        guard let start = dragStart else { return }
        let current = location
        let dx = current.x - start.x
        let dy = current.y - start.y
        let threshold: CGFloat = 10

        if abs(dx) > abs(dy) && abs(dx) > threshold {
            moveDir = (dx: dx > 0 ? 1 : -1, dy: 0)
        } else if abs(dy) > abs(dx) && abs(dy) > threshold {
            moveDir = (dx: 0, dy: dy > 0 ? -1 : 1)
        } else {
            moveDir = (0, 0)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }

        // Step 0 trying: scheme-specific end handling
        if currentStep == 0 && tryoutPhase == .trying {
            switch activeScheme {
            case .followFinger:
                if touch === followTouch { followActive = false; followMoving = false; followTouch = nil; hidePlayerGlow(); resetSchemeInputState() }
            case .dragAnywhere:
                if touch === schemeDragTouch { schemeDragTouch = nil; schemeDragOrigin = .zero; resetSchemeInputState() }
            case .virtualJoystick:
                if touch === joystickTouch { joystickEnded(); joystickTouch = nil; resetSchemeInputState() }
            case .dpad:
                if touch === dpadTouch { dpadActiveDir = .none; dpadTouch = nil; highlightDPadButton(.none); resetSchemeInputState() }
            }
            return
        }

        // Steps 1-5: scheme-specific end handling
        if currentStep >= 1 && currentStep <= 5 {
            switch activeScheme {
            case .followFinger:
                if touch === followTouch { followActive = false; followMoving = false; followTouch = nil; hidePlayerGlow(); resetSchemeInputState() }
            case .dragAnywhere:
                if touch === schemeDragTouch { schemeDragTouch = nil; schemeDragOrigin = .zero; resetSchemeInputState() }
            case .virtualJoystick:
                if touch === joystickTouch { joystickEnded(); joystickTouch = nil; resetSchemeInputState() }
            case .dpad:
                if touch === dpadTouch { dpadActiveDir = .none; dpadTouch = nil; highlightDPadButton(.none); resetSchemeInputState() }
            }
            return
        }

        // Step 6: drag-to-move end
        moveDir = (0, 0)
        moveTimer = 0
        dragStart = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }

        // Step 0 trying: scheme-specific cancel handling
        if currentStep == 0 && tryoutPhase == .trying {
            switch activeScheme {
            case .followFinger:
                if touch === followTouch { followActive = false; followMoving = false; followTouch = nil; hidePlayerGlow(); resetSchemeInputState() }
            case .dragAnywhere:
                if touch === schemeDragTouch { schemeDragTouch = nil; schemeDragOrigin = .zero; resetSchemeInputState() }
            case .virtualJoystick:
                if touch === joystickTouch { joystickEnded(); joystickTouch = nil; resetSchemeInputState() }
            case .dpad:
                if touch === dpadTouch { dpadActiveDir = .none; dpadTouch = nil; highlightDPadButton(.none); resetSchemeInputState() }
            }
            return
        }

        // Steps 1-5: scheme-specific cancel handling
        if currentStep >= 1 && currentStep <= 5 {
            switch activeScheme {
            case .followFinger:
                if touch === followTouch { followActive = false; followMoving = false; followTouch = nil; hidePlayerGlow(); resetSchemeInputState() }
            case .dragAnywhere:
                if touch === schemeDragTouch { schemeDragTouch = nil; schemeDragOrigin = .zero; resetSchemeInputState() }
            case .virtualJoystick:
                if touch === joystickTouch { joystickEnded(); joystickTouch = nil; resetSchemeInputState() }
            case .dpad:
                if touch === dpadTouch { dpadActiveDir = .none; dpadTouch = nil; highlightDPadButton(.none); resetSchemeInputState() }
            }
            return
        }

        // Step 6: drag-to-move cancel
        moveDir = (0, 0)
        moveTimer = 0
        dragStart = nil
    }
}
