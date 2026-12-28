//
//  GameScene.swift
//  PhantomGrid
//
//  The heart of the game. Everything visual — drawing tiles, moving the player,
//  running enemies, checking wins — happens here.
//

import SpriteKit
import UIKit

class GameScene: SKScene {

    // MARK: - State

    var grid: [[TileType]] = []
    var goldTotal: Int = 0
    var goldLeft: Int = 0

    var score: Int = 0
    var lives: Int = 3
    var currentLevel: Int = 0
    var highScore: Int = 0

    var gameState: GameState = .idle
    var isPaused2: Bool = false
    /// True while the 3-2-1-GO countdown is on screen. The pause button is ignored during it.
    var isCountingDown: Bool = false

    var holeTimers: [HoleTimer] = []
    var holesWarned: Set<String> = []

    // Tracks which gold has been collected this attempt
    // so we can preserve it across deaths
    var collectedGoldPositions: Set<String> = []

    var theme: Theme = .phantomGrid

    // Settings
    var playerWalkSpeed: Int = 10
    var playerFallSpeed: Int = 5
    var enemyBaseSpeed: Int = 18
    var soundEnabled: Bool = true
    var ladderAssistEnabled: Bool = true
    var digButtonsEnabled: Bool = false

    // Respawn invincibility (ticks remaining, 60 = 1 second)
    var respawnInvincibility: Int = 0

    // Fixed timestep
    let targetTickMS: Double = 1000.0 / 60.0
    var accumulator: Double = 0.0
    var lastUpdateTime: TimeInterval = 0

    // Dynamic tile sizing — fills the entire screen
    var tileSize: CGFloat = 28.0
    var gridOffsetX: CGFloat = 0.0
    var gridOffsetY: CGFloat = 0.0

    // Player and enemies
    var player: PlayerData = PlayerData()
    var enemies: [EnemyData] = []

    // SpriteKit node layers
    var tileLayer: SKNode!
    var entityLayer: SKNode!
    var uiLayer: SKNode!

    // HUD
    var hudBar: SKSpriteNode!
    var scoreLabel: SKLabelNode!
    var goldLabel: SKLabelNode!
    var livesLabel: SKLabelNode!
    var levelLabel: SKLabelNode!
    var pauseButton: SKLabelNode!

    // Flash message
    var flashLabel: SKLabelNode!
    var flashTimer: Int = 0

    // Pause menu nodes
    var pauseOverlay: SKNode?
    var gameOverOverlay: SKNode?
    var pauseButtonNode: SKNode?
    // Level timer
    var levelStartTime: TimeInterval = 0
    var timerLabel: SKLabelNode!

    // MARK: - Input State
    var inputLeft  = false
    var inputRight = false
    var inputUp    = false
    var inputDown  = false

    // Double-tap dig detection (replaces UITapGestureRecognizer)
    private var lastTapTime: TimeInterval = 0
    private var lastTapLocation: CGPoint = .zero
    private let doubleTapInterval: TimeInterval = 0.3
    private let doubleTapMaxDist: CGFloat = 80

    // Active control scheme
    var controlScheme: ControlScheme = .dragAnywhere

    // Drag Anywhere state (scheme 4)
    var panGR: UIPanGestureRecognizer?
    var panActive = false
    var panDirection: TapZone = .none

    // Direction enum (used by D-Pad and pan)
    enum TapZone { case none, left, right, up, down }

    // Follow Finger state
    var followActive = false
    var followStart: CGPoint = .zero
    var followMoving = false
    var followGlowNode: SKShapeNode?
    var followHintLabel: SKLabelNode?
    var followHintTimer: Int = 0
    let followHintDuration: Int = 3600  // 60s at 60fps
    var followTouch: UITouch? = nil
    var followLastTapTime: TimeInterval = 0

    // Virtual Joystick state (scheme 5)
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

    // D-Pad state (scheme 6)
    var dpadNode: SKNode?
    var dpadTouches: [UITouch: TapZone] = [:]
    var dpadUp = false
    var dpadDown = false
    var dpadLeft = false
    var dpadRight = false
    var dpadDigLeftNode: SKNode?
    var dpadDigRightNode: SKNode?

    // MARK: - Scene Setup

    override func didMove(to view: SKView) {
        calculateGridLayout()
        loadSettings()
        controlScheme = activeControlScheme
        setupLayers()
        setupHUD()
        setupGestureRecognizers()
        setupControlUI()
        loadHighScore()
        HapticManager.shared.prepare()

        // Clear all input when app backgrounds to prevent stuck buttons
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil)

        startLevel(currentLevel)
    }

    @objc func appDidBackground() {
        // Clear all D-pad state
        dpadTouches.removeAll()
        dpadLeft = false; dpadRight = false; dpadUp = false; dpadDown = false
        highlightDPadButton(.none)

        // Clear all other control state
        inputLeft = false; inputRight = false; inputUp = false; inputDown = false
        panActive = false; panDirection = .none
        followActive = false; followMoving = false; followTouch = nil
        joystickActive = false; joystickDir = .zero; joystickTouch = nil

        // Auto-pause if playing
        if gameState == .playing && !isPaused2 {
            pauseGame()
        }
    }

    func calculateGridLayout() {
        // Game grid fills the ENTIRE screen
        let tileSizeByWidth = frame.width / CGFloat(COLS)
        let tileSizeByHeight = frame.height / CGFloat(ROWS)
        tileSize = min(tileSizeByWidth, tileSizeByHeight)

        // Center grid horizontally and vertically
        gridOffsetX = (frame.width - tileSize * CGFloat(COLS)) / 2
        gridOffsetY = (frame.height - tileSize * CGFloat(ROWS)) / 2
    }

    func loadSettings() {
        let defaults = UserDefaults.standard
        theme = .phantomGrid

        let speedSetting = defaults.integer(forKey: "pg_speed")
        applySpeedSetting(speedSetting == 0 ? 3 : speedSetting)

        soundEnabled = !defaults.bool(forKey: "pg_sound_disabled")
        SoundManager.shared.soundEnabled = soundEnabled
        ladderAssistEnabled = defaults.object(forKey: "pg_ladder_assist_off") == nil ? true : !defaults.bool(forKey: "pg_ladder_assist_off")
        digButtonsEnabled = defaults.bool(forKey: "pg_dig_buttons")
        highScore = defaults.integer(forKey: "pg_hs")
    }

    func applySpeedSetting(_ speed: Int) {
        switch speed {
        case 1: playerWalkSpeed = 16; playerFallSpeed = 8
        case 2: playerWalkSpeed = 13; playerFallSpeed = 6
        case 4: playerWalkSpeed = 7;  playerFallSpeed = 4
        case 5: playerWalkSpeed = 5;  playerFallSpeed = 3
        default: playerWalkSpeed = 10; playerFallSpeed = 5
        }
    }

    func loadHighScore() {
        highScore = UserDefaults.standard.integer(forKey: "pg_hs")
    }

    // MARK: - Gesture Recognizers

    func setupGestureRecognizers() {
        guard let view = self.view else { return }
        // Remove any existing recognizers
        if let gr = panGR { view.removeGestureRecognizer(gr); panGR = nil }

        // Add pan gesture for drag anywhere scheme
        if controlScheme == .dragAnywhere {
            let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
            pan.maximumNumberOfTouches = 1
            pan.cancelsTouchesInView = false
            view.addGestureRecognizer(pan)
            panGR = pan
        }
    }

    override func willMove(from view: SKView) {
        if let gr = panGR { view.removeGestureRecognizer(gr) }
        panGR = nil
        NotificationCenter.default.removeObserver(self)
    }

    @objc func handlePan(_ gr: UIPanGestureRecognizer) {
        guard gameState == .playing, !isPaused2 else {
            panActive = false
            panDirection = .none
            return
        }

        switch gr.state {
        case .began:
            panActive = true
            panDirection = .none
            gr.setTranslation(.zero, in: gr.view)

        case .changed:
            let t = gr.translation(in: gr.view)
            let threshold: CGFloat = 12

            if abs(t.x) > abs(t.y) * 1.3 {
                if t.x < -threshold {
                    panDirection = .left
                } else if t.x > threshold {
                    panDirection = .right
                } else {
                    panDirection = .none
                }
            } else {
                if t.y < -threshold {
                    // Screen Y negative = up in SpriteKit
                    panDirection = .up
                } else if t.y > threshold {
                    panDirection = .down
                } else {
                    panDirection = .none
                }
            }
            panActive = abs(t.x) > threshold || abs(t.y) > threshold

        case .ended, .cancelled, .failed:
            // INSTANT stop — no drift
            panActive = false
            panDirection = .none
            inputLeft = false; inputRight = false; inputUp = false; inputDown = false
            gr.setTranslation(.zero, in: gr.view)

        default:
            panActive = false
            panDirection = .none
            inputLeft = false; inputRight = false; inputUp = false; inputDown = false
        }
    }

    // MARK: - Layer Setup

    func setupLayers() {
        backgroundColor = theme.skyColor

        tileLayer = SKNode()
        tileLayer.zPosition = 0
        addChild(tileLayer)

        entityLayer = SKNode()
        entityLayer.zPosition = 10
        addChild(entityLayer)

        uiLayer = SKNode()
        uiLayer.zPosition = 100
        addChild(uiLayer)
    }

    // MARK: - HUD Setup

    func setupHUD() {
        let font = "Courier-Bold"
        let fontSize: CGFloat = 14

        // Safe area top inset
        let safeTop: CGFloat = view?.safeAreaInsets.top ?? 54
        let barHeight: CGFloat = 54 + safeTop

        // Semi-transparent HUD bar at top of screen
        hudBar = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.6),
                              size: CGSize(width: frame.width, height: barHeight))
        hudBar.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        hudBar.position = CGPoint(x: frame.midX, y: frame.height)
        hudBar.zPosition = 100
        uiLayer.addChild(hudBar)

        // Labels centered in the 54pt bar area below safe area
        let labelY = frame.height - safeTop - 30

        let padding: CGFloat = 12
        let pauseWidth: CGFloat = 40
        let usableWidth = frame.width - padding * 2 - pauseWidth
        let slotCount: CGFloat = 5.0
        let spacing = usableWidth / slotCount

        let mutedColor = theme.goldColor.withAlphaComponent(0.5)

        scoreLabel = makeHUDLabel("0", font: font, size: fontSize)
        scoreLabel.position = CGPoint(x: padding, y: labelY)
        scoreLabel.horizontalAlignmentMode = .left
        uiLayer.addChild(scoreLabel)

        // "SCORE" label text above
        let scoreTitleLabel = makeHUDLabel("SCORE", font: font, size: 9)
        scoreTitleLabel.position = CGPoint(x: padding, y: labelY + 14)
        scoreTitleLabel.horizontalAlignmentMode = .left
        scoreTitleLabel.fontColor = mutedColor
        uiLayer.addChild(scoreTitleLabel)

        goldLabel = makeHUDLabel("0/0", font: font, size: fontSize)
        goldLabel.position = CGPoint(x: padding + spacing, y: labelY)
        goldLabel.horizontalAlignmentMode = .left
        uiLayer.addChild(goldLabel)

        let goldTitleLabel = makeHUDLabel("GOLD", font: font, size: 9)
        goldTitleLabel.position = CGPoint(x: padding + spacing, y: labelY + 14)
        goldTitleLabel.horizontalAlignmentMode = .left
        goldTitleLabel.fontColor = mutedColor
        uiLayer.addChild(goldTitleLabel)

        timerLabel = makeHUDLabel("0:00", font: font, size: fontSize)
        timerLabel.position = CGPoint(x: padding + spacing * 2, y: labelY)
        timerLabel.horizontalAlignmentMode = .left
        timerLabel.fontColor = .white
        uiLayer.addChild(timerLabel)

        let timerTitleLabel = makeHUDLabel("TIME", font: font, size: 9)
        timerTitleLabel.position = CGPoint(x: padding + spacing * 2, y: labelY + 14)
        timerTitleLabel.horizontalAlignmentMode = .left
        timerTitleLabel.fontColor = mutedColor
        uiLayer.addChild(timerTitleLabel)

        livesLabel = makeHUDLabel("3", font: font, size: fontSize)
        livesLabel.position = CGPoint(x: padding + spacing * 3, y: labelY)
        livesLabel.horizontalAlignmentMode = .left
        uiLayer.addChild(livesLabel)

        let livesTitleLabel = makeHUDLabel("LIVES", font: font, size: 9)
        livesTitleLabel.position = CGPoint(x: padding + spacing * 3, y: labelY + 14)
        livesTitleLabel.horizontalAlignmentMode = .left
        livesTitleLabel.fontColor = mutedColor
        uiLayer.addChild(livesTitleLabel)

        levelLabel = makeHUDLabel("1", font: font, size: fontSize)
        levelLabel.position = CGPoint(x: padding + spacing * 4, y: labelY)
        levelLabel.horizontalAlignmentMode = .left
        uiLayer.addChild(levelLabel)

        let lvlTitleLabel = makeHUDLabel("LVL", font: font, size: 9)
        lvlTitleLabel.position = CGPoint(x: padding + spacing * 4, y: labelY + 14)
        lvlTitleLabel.horizontalAlignmentMode = .left
        lvlTitleLabel.fontColor = mutedColor
        uiLayer.addChild(lvlTitleLabel)

        // Pause button — redesigned with large hit area
        let pauseBtn = SKNode()
        pauseBtn.name = "btn_pause"
        pauseBtn.zPosition = 110
        pauseBtn.position = CGPoint(x: frame.width - padding - 30, y: labelY)

        // Invisible hit area (60x44 — Apple HIG minimum)
        let hitArea = SKSpriteNode(color: .clear,
                                     size: CGSize(width: 60, height: 44))
        hitArea.name = "btn_pause"
        pauseBtn.addChild(hitArea)

        // Visible background pill
        let bgShape = SKShapeNode(rectOf: CGSize(width: 52, height: 34), cornerRadius: 6)
        bgShape.fillColor = UIColor(hex: "#0f172a")
        bgShape.strokeColor = UIColor(hex: "#2dd4bf")
        bgShape.lineWidth = 1.5
        bgShape.name = "btn_pause"
        pauseBtn.addChild(bgShape)

        // Pause icon — two bars (II)
        let bar1 = SKSpriteNode(color: UIColor(hex: "#2dd4bf"),
                                  size: CGSize(width: 4, height: 14))
        bar1.position = CGPoint(x: -5, y: 0)
        bar1.name = "btn_pause"
        pauseBtn.addChild(bar1)

        let bar2 = SKSpriteNode(color: UIColor(hex: "#2dd4bf"),
                                  size: CGSize(width: 4, height: 14))
        bar2.position = CGPoint(x: 5, y: 0)
        bar2.name = "btn_pause"
        pauseBtn.addChild(bar2)

        uiLayer.addChild(pauseBtn)
        pauseButtonNode = pauseBtn

        // Dev mode badge
        if UserDefaults.standard.bool(forKey: "pg_dev_mode") {
            let devBadge = SKLabelNode(fontNamed: font)
            devBadge.text = "🔓 DEV"
            devBadge.fontSize = 8
            devBadge.fontColor = UIColor(hex: "#2dd4bf")
            devBadge.position = CGPoint(x: frame.width - padding - 6, y: labelY - 14)
            devBadge.horizontalAlignmentMode = .right
            devBadge.zPosition = 101
            uiLayer.addChild(devBadge)
        }

        // Flash label
        flashLabel = makeHUDLabel("", font: font, size: 16)
        flashLabel.position = CGPoint(x: frame.midX, y: frame.midY)
        flashLabel.horizontalAlignmentMode = .center
        flashLabel.fontColor = theme.goldColor
        flashLabel.zPosition = 150
        uiLayer.addChild(flashLabel)
    }

    func makeHUDLabel(_ text: String, font: String, size: CGFloat) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: font)
        label.text = text
        label.fontSize = size
        label.fontColor = theme.goldColor
        label.verticalAlignmentMode = .center
        label.zPosition = 101
        return label
    }

    func updateHUD() {
        scoreLabel.text = "\(score)"
        goldLabel.text  = "\(goldTotal - goldLeft)/\(goldTotal)"
        livesLabel.text = "\(lives)"
        levelLabel.text = "\(currentLevel + 1)"

        // Update timer
        if gameState == .playing {
            let elapsed = CACurrentMediaTime() - levelStartTime
            let minutes = Int(elapsed) / 60
            let seconds = Int(elapsed) % 60
            timerLabel.text = "\(minutes):\(String(format: "%02d", seconds))"
            timerLabel.fontColor = elapsed < 30 ? theme.goldColor : .white
        }
    }

    // MARK: - Pause System

    func togglePause() {
        // The countdown holds the game with isPaused2. Without this guard, tapping pause
        // during the countdown would call resumeGame() and start the enemies early.
        guard !isCountingDown else { return }
        if isPaused2 {
            resumeGame()
        } else {
            pauseGame()
        }
    }

    func pauseGame() {
        guard gameState == .playing else { return }
        isPaused2 = true
        MusicManager.shared.pauseMusic()

        // Clear all control state to prevent stuck inputs
        inputLeft = false; inputRight = false; inputUp = false; inputDown = false
        panActive = false; panDirection = .none
        followActive = false; followMoving = false; followTouch = nil; hidePlayerGlow()
        joystickActive = false; joystickDir = .zero; joystickTouch = nil
        joystickBase?.alpha = 0; joystickThumb?.alpha = 0
        dpadTouches.removeAll()
        dpadUp = false; dpadDown = false; dpadLeft = false; dpadRight = false
        highlightDPadButton(.none)

        showPauseMenu()
    }

    func resumeGame() {
        isPaused2 = false
        lastUpdateTime = 0
        accumulator = 0
        MusicManager.shared.resumeMusic()
        hidePauseMenu()
    }

    func showPauseMenu() {
        let overlay = SKNode()
        overlay.name = "pause_overlay"
        overlay.zPosition = 200

        // Dim background
        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7),
                                  size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        // Panel
        let panelWidth: CGFloat = 220
        let panelHeight: CGFloat = 280
        let panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 12)
        panel.fillColor = UIColor(hex: "#0f172a")
        panel.strokeColor = theme.goldColor
        panel.lineWidth = 2
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(panel)

        // "PAUSED" title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "PAUSED"
        title.fontSize = 20
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + 100)
        overlay.addChild(title)

        // Score
        let scoreLine = SKLabelNode(fontNamed: "Courier-Bold")
        scoreLine.text = "SCORE \(score)"
        scoreLine.fontSize = 12
        scoreLine.fontColor = theme.goldColor.withAlphaComponent(0.8)
        scoreLine.position = CGPoint(x: frame.midX, y: frame.midY + 70)
        overlay.addChild(scoreLine)

        // Level
        let levelLine = SKLabelNode(fontNamed: "Courier-Bold")
        levelLine.text = "LEVEL \(currentLevel + 1)"
        levelLine.fontSize = 12
        levelLine.fontColor = theme.goldColor.withAlphaComponent(0.8)
        levelLine.position = CGPoint(x: frame.midX, y: frame.midY + 52)
        overlay.addChild(levelLine)

        // Current control scheme
        let controlLine = SKLabelNode(fontNamed: "Courier")
        controlLine.text = controlScheme.displayName
        controlLine.fontSize = 10
        controlLine.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.6)
        controlLine.position = CGPoint(x: frame.midX, y: frame.midY + 34)
        overlay.addChild(controlLine)

        // Resume button
        let resumeBtn = makePauseMenuButton(text: "RESUME", y: frame.midY + 4, name: "btn_resume")
        overlay.addChild(resumeBtn)

        // Controls button (change control scheme)
        let controlsBtn = makePauseMenuButton(text: "CONTROLS", y: frame.midY - 36, name: "btn_pause_controls", style: .outline)
        overlay.addChild(controlsBtn)

        // Settings button (open settings)
        let settingsBtn = makePauseMenuButton(text: "SETTINGS", y: frame.midY - 72, name: "btn_pause_settings", style: .outline)
        overlay.addChild(settingsBtn)

        // Quit button
        let quitBtn = makePauseMenuButton(text: "QUIT", y: frame.midY - 108, name: "btn_quit")
        overlay.addChild(quitBtn)

        addChild(overlay)
        pauseOverlay = overlay
    }

    enum PauseButtonStyle { case filled, outline }

    func makePauseMenuButton(text: String, y: CGFloat, name: String, style: PauseButtonStyle = .filled) -> SKNode {
        let container = SKNode()
        container.name = name
        container.position = CGPoint(x: frame.midX, y: y)

        let bg = SKShapeNode(rectOf: CGSize(width: 170, height: 32), cornerRadius: 6)
        if style == .filled {
            bg.fillColor = theme.goldColor
            bg.strokeColor = .clear
        } else {
            bg.fillColor = UIColor(hex: "#0f172a")
            bg.strokeColor = UIColor(hex: "#2dd4bf")
            bg.lineWidth = 1.5
        }
        bg.name = name
        container.addChild(bg)

        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = text
        label.fontSize = style == .filled ? 14 : 12
        label.fontColor = style == .filled ? UIColor(hex: "#020617") : UIColor(hex: "#2dd4bf")
        label.verticalAlignmentMode = .center
        label.name = name
        container.addChild(label)

        return container
    }

    func hidePauseMenu() {
        pauseOverlay?.removeFromParent()
        pauseOverlay = nil
    }

    func showPauseControlsPicker() {
        hidePauseMenu()

        let overlay = SKNode()
        overlay.name = "pause_overlay"
        overlay.zPosition = 200

        // Dim background
        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7), size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let tealColor = UIColor(hex: "#2dd4bf")
        let darkColor = UIColor(hex: "#1e293b")
        let panelW: CGFloat = 260
        let rowH: CGFloat = 38
        let rows = ControlScheme.allCases.count
        let panelH: CGFloat = CGFloat(rows) * (rowH + 4) + 80

        let panel = SKShapeNode(rectOf: CGSize(width: panelW, height: panelH), cornerRadius: 12)
        panel.fillColor = UIColor(hex: "#0f172a")
        panel.strokeColor = theme.goldColor
        panel.lineWidth = 2
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(panel)

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "CONTROLS"
        title.fontSize = 18
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + panelH / 2 - 28)
        overlay.addChild(title)

        var rowY = frame.midY + panelH / 2 - 56
        for scheme in ControlScheme.allCases {
            let isActive = scheme == controlScheme
            let row = SKNode()
            row.name = "pctrl_\(scheme.rawValue)"
            row.position = CGPoint(x: frame.midX, y: rowY)

            let bg = SKShapeNode(rectOf: CGSize(width: panelW - 16, height: rowH), cornerRadius: 6)
            bg.fillColor = isActive ? darkColor.withAlphaComponent(0.8) : darkColor.withAlphaComponent(0.3)
            bg.strokeColor = isActive ? tealColor : .clear
            bg.lineWidth = isActive ? 1.5 : 0
            bg.name = "pctrl_\(scheme.rawValue)"
            row.addChild(bg)

            let dot = SKLabelNode(fontNamed: "Courier-Bold")
            dot.text = isActive ? "\u{25CF}" : "\u{25CB}"
            dot.fontSize = 12
            dot.fontColor = isActive ? tealColor : UIColor(hex: "#64748b")
            dot.verticalAlignmentMode = .center
            dot.position = CGPoint(x: -(panelW - 16) / 2 + 16, y: 0)
            dot.name = "pctrl_\(scheme.rawValue)"
            row.addChild(dot)

            let nameLabel = SKLabelNode(fontNamed: "Courier-Bold")
            nameLabel.text = scheme.displayName
            nameLabel.fontSize = 11
            nameLabel.fontColor = isActive ? tealColor : .white
            nameLabel.verticalAlignmentMode = .center
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -(panelW - 16) / 2 + 32, y: 0)
            nameLabel.name = "pctrl_\(scheme.rawValue)"
            row.addChild(nameLabel)

            if scheme.isRecommended {
                let star = SKLabelNode(fontNamed: "Courier-Bold")
                star.text = "\u{2605}"
                star.fontSize = 10
                star.fontColor = theme.goldColor
                star.verticalAlignmentMode = .center
                star.position = CGPoint(x: (panelW - 16) / 2 - 16, y: 0)
                star.name = "pctrl_\(scheme.rawValue)"
                row.addChild(star)
            }

            overlay.addChild(row)
            rowY -= rowH + 4
        }

        // Back button
        let backBtn = makePauseMenuButton(text: "\u{25C0} BACK", y: rowY - 8, name: "btn_controls_back", style: .outline)
        overlay.addChild(backBtn)

        addChild(overlay)
        pauseOverlay = overlay
    }

    // MARK: - In-Game Settings Overlay

    func showSettingsFromPause() {
        hidePauseMenu()

        let overlay = SKNode()
        overlay.name = "pause_overlay"
        overlay.zPosition = 200

        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7), size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let tealColor = UIColor(hex: "#2dd4bf")
        let darkColor = UIColor(hex: "#1e293b")
        let panelW: CGFloat = 260
        let panelH: CGFloat = 360

        let panel = SKShapeNode(rectOf: CGSize(width: panelW, height: panelH), cornerRadius: 12)
        panel.fillColor = UIColor(hex: "#0f172a")
        panel.strokeColor = theme.goldColor
        panel.lineWidth = 2
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(panel)

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "SETTINGS"
        title.fontSize = 18
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + panelH / 2 - 28)
        overlay.addChild(title)

        var y = frame.midY + panelH / 2 - 60

        // Sound toggle
        let soundOn = !UserDefaults.standard.bool(forKey: "pg_sound_disabled")
        let soundBtn = SKNode()
        soundBtn.name = "ps_sound"
        soundBtn.position = CGPoint(x: frame.midX, y: y)
        let soundBg = SKShapeNode(rectOf: CGSize(width: panelW - 20, height: 34), cornerRadius: 6)
        soundBg.fillColor = darkColor
        soundBg.strokeColor = .clear
        soundBg.name = "ps_sound"
        soundBtn.addChild(soundBg)
        let soundLabel = SKLabelNode(fontNamed: "Courier-Bold")
        soundLabel.text = soundOn ? "SOUND: ON" : "SOUND: OFF"
        soundLabel.fontSize = 12
        soundLabel.fontColor = soundOn ? tealColor : UIColor(hex: "#64748b")
        soundLabel.verticalAlignmentMode = .center
        soundLabel.name = "ps_sound"
        soundBtn.addChild(soundLabel)
        overlay.addChild(soundBtn)
        y -= 42

        // Music toggle
        let musicOn = MusicManager.shared.isMusicEnabled
        let musicBtn = SKNode()
        musicBtn.name = "ps_music"
        musicBtn.position = CGPoint(x: frame.midX, y: y)
        let musicBg = SKShapeNode(rectOf: CGSize(width: panelW - 20, height: 34), cornerRadius: 6)
        musicBg.fillColor = darkColor
        musicBg.strokeColor = .clear
        musicBg.name = "ps_music"
        musicBtn.addChild(musicBg)
        let musicLabel = SKLabelNode(fontNamed: "Courier-Bold")
        musicLabel.text = musicOn ? "MUSIC: ON" : "MUSIC: OFF"
        musicLabel.fontSize = 12
        musicLabel.fontColor = musicOn ? tealColor : UIColor(hex: "#64748b")
        musicLabel.verticalAlignmentMode = .center
        musicLabel.name = "ps_music"
        musicBtn.addChild(musicLabel)
        overlay.addChild(musicBtn)
        y -= 42

        // Speed
        let speedHeader = SKLabelNode(fontNamed: "Courier-Bold")
        speedHeader.text = "SPEED"
        speedHeader.fontSize = 10
        speedHeader.fontColor = theme.goldColor.withAlphaComponent(0.7)
        speedHeader.position = CGPoint(x: frame.midX, y: y)
        overlay.addChild(speedHeader)
        y -= 26

        let currentSpeed = UserDefaults.standard.integer(forKey: "pg_speed")
        let speed = currentSpeed == 0 ? 3 : currentSpeed
        let speedBtnW: CGFloat = 38
        let totalSpeedW = 5 * speedBtnW + 4 * 4
        let speedStartX = frame.midX - totalSpeedW / 2 + speedBtnW / 2

        for i in 1...5 {
            let btn = SKNode()
            btn.name = "ps_speed_\(i)"
            btn.position = CGPoint(x: speedStartX + CGFloat(i - 1) * (speedBtnW + 4), y: y)
            let bg = SKShapeNode(rectOf: CGSize(width: speedBtnW, height: 26), cornerRadius: 6)
            bg.fillColor = i == speed ? theme.ladderColor : darkColor
            bg.strokeColor = .clear
            bg.name = "ps_speed_\(i)"
            btn.addChild(bg)
            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = "\(i)"
            label.fontSize = 12
            label.fontColor = i == speed ? UIColor(hex: "#020617") : theme.goldColor
            label.verticalAlignmentMode = .center
            label.name = "ps_speed_\(i)"
            btn.addChild(label)
            overlay.addChild(btn)
        }
        y -= 32

        let speedNames = ["", "SLOW", "EASY", "NORMAL", "FAST", "INSANE"]
        let speedNameLabel = SKLabelNode(fontNamed: "Courier-Bold")
        speedNameLabel.text = speedNames[speed]
        speedNameLabel.fontSize = 10
        speedNameLabel.fontColor = theme.goldColor.withAlphaComponent(0.5)
        speedNameLabel.position = CGPoint(x: frame.midX, y: y)
        overlay.addChild(speedNameLabel)
        y -= 32

        // Ladder assist
        let ladderOn = UserDefaults.standard.object(forKey: "pg_ladder_assist_off") == nil ? true : !UserDefaults.standard.bool(forKey: "pg_ladder_assist_off")
        let ladderBtn = SKNode()
        ladderBtn.name = "ps_ladder"
        ladderBtn.position = CGPoint(x: frame.midX, y: y)
        let ladderBg = SKShapeNode(rectOf: CGSize(width: panelW - 20, height: 34), cornerRadius: 6)
        ladderBg.fillColor = darkColor
        ladderBg.strokeColor = .clear
        ladderBg.name = "ps_ladder"
        ladderBtn.addChild(ladderBg)
        let ladderLabel = SKLabelNode(fontNamed: "Courier-Bold")
        ladderLabel.text = ladderOn ? "LADDER ASSIST: ON" : "LADDER ASSIST: OFF"
        ladderLabel.fontSize = 11
        ladderLabel.fontColor = ladderOn ? tealColor : UIColor(hex: "#64748b")
        ladderLabel.verticalAlignmentMode = .center
        ladderLabel.name = "ps_ladder"
        ladderBtn.addChild(ladderLabel)
        overlay.addChild(ladderBtn)
        y -= 42

        // Dig buttons toggle (only relevant for non-dpad schemes)
        let digOn = UserDefaults.standard.bool(forKey: "pg_dig_buttons")
        let digBtn = SKNode()
        digBtn.name = "ps_dig_buttons"
        digBtn.position = CGPoint(x: frame.midX, y: y)
        let digBg = SKShapeNode(rectOf: CGSize(width: panelW - 20, height: 34), cornerRadius: 6)
        digBg.fillColor = darkColor
        digBg.strokeColor = .clear
        digBg.name = "ps_dig_buttons"
        digBtn.addChild(digBg)
        let digLabel = SKLabelNode(fontNamed: "Courier-Bold")
        digLabel.text = digOn ? "DIG BUTTONS: ON" : "DIG BUTTONS: OFF"
        digLabel.fontSize = 11
        digLabel.fontColor = digOn ? tealColor : UIColor(hex: "#64748b")
        digLabel.verticalAlignmentMode = .center
        digLabel.name = "ps_dig_buttons"
        digBtn.addChild(digLabel)
        overlay.addChild(digBtn)

        // Back button
        let backBtn = makePauseMenuButton(text: "\u{25C0} BACK", y: frame.midY - panelH / 2 + 24, name: "btn_settings_back", style: .outline)
        overlay.addChild(backBtn)

        addChild(overlay)
        pauseOverlay = overlay
    }

    // MARK: - Level Loading

    func startLevel(_ index: Int) {
        tileLayer.removeAllChildren()
        entityLayer.removeAllChildren()
        holeTimers.removeAll()
        holesWarned.removeAll()

        // Full level reset — clear collected gold memory
        collectedGoldPositions = []

        let lvlIndex = index % levelData.count
        grid = parseLevel(levelData[lvlIndex])

        goldTotal = 0; goldLeft = 0
        for r in 0..<ROWS {
            for c in 0..<COLS {
                if grid[r][c] == .gold { goldTotal += 1; goldLeft += 1 }
            }
        }

        buildTileNodes()

        let spawnPos = findSpawn(nearCol: 10, nearRow: 1)
        player = PlayerData(col: spawnPos.col, row: spawnPos.row)
        spawnPlayerNode()

        let enemyCount = min(2 + index / 3, 6)
        let enemySpeed = max(13, enemyBaseSpeed - Int(Double(index) * 0.65))
        let spawnCols = [2, 19, 1, 20, 5, 16]
        let speedOffsets = [0, 4, 7, 2, 6, 1]

        enemies = (0..<enemyCount).map { i in
            var spawnCol = spawnCols[i % 6]
            let spawnRow = 1
            if spawnCol == player.col && spawnRow == player.row {
                spawnCol = (spawnCol + 3) % COLS
            }
            var e = EnemyData(col: spawnCol, row: spawnRow)
            e.walkSpeed = enemySpeed + speedOffsets[i % 6]
            e.walkTimer = speedOffsets[i % 6]
            e.thinkInterval = 4 + (i % 4)
            e.dir = i % 2 == 0 ? 1 : -1
            return e
        }
        enemies.forEach { spawnEnemyNode($0) }

        gameState = .playing
        isPaused2 = true
        levelStartTime = CACurrentMediaTime()
        respawnInvincibility = 0
        updateHUD()

        // Start game music (safe to call every level — won't restart if already playing)
        MusicManager.shared.playGame()

        // Auto-launch tutorial if first time playing
        if index == 0 && !UserDefaults.standard.bool(forKey: "pg_tutorial_seen") {
            // Redirect to TutorialScene instead of starting the game
            guard let view = self.view else { return }
            let tutorial = TutorialScene(size: view.bounds.size)
            tutorial.scaleMode = .resizeFill
            view.presentScene(tutorial, transition: SKTransition.fade(withDuration: 0.3))
            return
        }

        // Start countdown, then unlock game
        startCountdown { }
    }

    // MARK: - Tile Node Building

    func buildTileNodes() {
        for r in 0..<ROWS {
            for c in 0..<COLS {
                let tile = grid[r][c]
                if tile == .empty { continue }
                addTileNode(tile: tile, col: c, row: r)
            }
        }
    }

    func addTileNode(tile: TileType, col: Int, row: Int) {
        let node = tileNodeFor(tile: tile)
        node.position = gridToScreen(col: col, row: row)
        node.name = "tile_\(col)_\(row)"
        tileLayer.addChild(node)
    }

    func removeTileNode(col: Int, row: Int) {
        tileLayer.childNode(withName: "tile_\(col)_\(row)")?.removeFromParent()
    }

    func tileNodeFor(tile: TileType) -> SKNode {
        return makeTileNode(tile: tile, theme: theme, tileSize: tileSize)
    }

    // MARK: - Coordinate System

    func gridToScreen(col: Int, row: Int) -> CGPoint {
        let x = gridOffsetX + CGFloat(col) * tileSize + tileSize / 2
        // Row 0 is the top of the grid
        let y = frame.height - gridOffsetY - CGFloat(row) * tileSize - tileSize / 2
        return CGPoint(x: x, y: y)
    }

    func screenToGrid(point: CGPoint) -> (col: Int, row: Int) {
        let col = Int((point.x - gridOffsetX) / tileSize)
        let row = Int((frame.height - gridOffsetY - point.y) / tileSize)
        return (col, row)
    }

    // MARK: - Entity Spawning

    func spawnPlayerNode() {
        entityLayer.childNode(withName: "player")?.removeFromParent()
        let node = makePlayerNode()
        node.name = "player"
        node.position = gridToScreen(col: player.col, row: player.row)
        entityLayer.addChild(node)
    }

    func makePlayerNode() -> SKNode {
        return makePlayerSprite(theme: theme, tileSize: tileSize)
    }

    func spawnEnemyNode(_ enemy: EnemyData) {
        let node = makeEnemyNode()
        node.name = "enemy_\(enemy.id)"
        node.position = gridToScreen(col: enemy.col, row: enemy.row)
        entityLayer.addChild(node)
    }

    func makeEnemyNode() -> SKNode {
        return makeEnemySprite(theme: theme, tileSize: tileSize)
    }

    // MARK: - Spawn Finding

    func findSpawn(nearCol: Int, nearRow: Int) -> (col: Int, row: Int) {
        for dr in 0..<ROWS {
            for dc in -3...3 {
                let c = nearCol + dc, r = nearRow + dr
                guard c >= 0, c < COLS, r >= 0, r < ROWS else { continue }
                if grid[r][c] == .empty && hasSupport(col: c, row: r) {
                    return (c, r)
                }
            }
        }
        return (nearCol, nearRow)
    }

    // MARK: - Tile Queries

    func tileAt(col: Int, row: Int) -> TileType {
        guard row >= 0, row < ROWS, col >= 0, col < COLS else {
            return row >= ROWS ? .solid : .empty
        }
        return grid[row][col]
    }

    func isSolid(col: Int, row: Int) -> Bool {
        let t = tileAt(col: col, row: row)
        return t == .brick || t == .solid
    }

    func isPassable(col: Int, row: Int) -> Bool {
        let t = tileAt(col: col, row: row)
        return t == .empty || t == .gold || t == .bar || t == .ladder
    }

    func hasSupport(col: Int, row: Int) -> Bool {
        let t = tileAt(col: col, row: row)
        let below = tileAt(col: col, row: row + 1)
        return isSolid(col: col, row: row + 1) || row >= ROWS - 1
            || t == .ladder || below == .ladder || t == .bar
    }

    func isActiveHole(col: Int, row: Int) -> Bool {
        return holeTimers.contains { $0.col == col && $0.row == row }
    }

    // MARK: - Game Loop

    let maxStepsPerFrame = 2

    override func update(_ currentTime: TimeInterval) {
        // ALWAYS update lastUpdateTime to prevent time bomb on unpause
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let delta = min((currentTime - lastUpdateTime) * 1000, 50.0)
        lastUpdateTime = currentTime

        // PAUSE CHECK — must be before any game logic
        guard !isPaused2 else { return }
        guard gameState == .playing else { return }

        accumulator += delta

        // Cap steps per frame to prevent input buffering
        var steps = 0
        while accumulator >= targetTickMS && steps < maxStepsPerFrame {
            if !isPaused2 && gameState == .playing {
                tick()
            }
            accumulator -= targetTickMS
            steps += 1
        }
        // Discard extra accumulation if we hit the cap
        if steps >= maxStepsPerFrame {
            accumulator = 0
        }
        updateHUD()
    }

    func tick() {
        applySchemeInput()

        // Tick down respawn invincibility
        if respawnInvincibility > 0 {
            respawnInvincibility -= 1
            // Blink player during invincibility
            if let playerNode = entityLayer.childNode(withName: "player") {
                playerNode.alpha = respawnInvincibility % 8 < 4 ? 0.3 : 1.0
            }
            if respawnInvincibility == 0 {
                entityLayer.childNode(withName: "player")?.alpha = 1.0
            }
        }

        stepHoles()
        stepPlayer()
        checkGoldPickup()
        stepEnemies()
        updateEntityPositions()
        updateFlash()
    }

    /// Apply continuous input for schemes that set flags on hold (not just on move)
    func applySchemeInput() {
        switch controlScheme {
        case .virtualJoystick:
            if joystickActive {
                applyJoystickInput()
            } else {
                // Joystick released — stop moving
                inputLeft = false; inputRight = false; inputUp = false; inputDown = false
            }

        case .dpad:
            // D-pad reads bool state rebuilt from active touches
            inputLeft = dpadLeft; inputRight = dpadRight
            inputUp = dpadUp; inputDown = dpadDown

        case .followFinger:
            // Follow finger is handled in touchesMoved
            // Update hint position
            if followHintLabel != nil { updateFollowHintPosition() }
            // Update glow position
            if followActive { followGlowNode?.position = gridToScreen(col: player.col, row: player.row) }

        case .dragAnywhere:
            // Pan gesture drives input — read panDirection state
            inputLeft = false; inputRight = false; inputUp = false; inputDown = false
            if panActive {
                switch panDirection {
                case .left:  inputLeft = true
                case .right: inputRight = true
                case .up:    inputUp = true
                case .down:  inputDown = true
                case .none:  break
                }
            }
        }
    }

    // MARK: - Flash Message
    func showFlash(_ text: String) {
        flashLabel.text = text
        flashTimer = 200
    }

    func updateFlash() {
        if flashTimer > 0 {
            flashTimer -= 1
            flashLabel.alpha = CGFloat(min(1.0, Double(flashTimer) / 40.0))
        } else {
            flashLabel.text = ""
            flashLabel.alpha = 0
        }
    }

    // MARK: - Entity Position Updates

    func updateEntityPositions() {
        if let playerNode = entityLayer.childNode(withName: "player") {
            playerNode.position = gridToScreen(col: player.col, row: player.row)
            playerNode.xScale = player.facing > 0 ? 1.0 : -1.0
            let s = tileSize * 0.85
            let legShift: CGFloat = player.frame % 2 == 0 ? tileSize * 0.08 : -tileSize * 0.08
            (playerNode.childNode(withName: "leg1") as? SKSpriteNode)?.position.y = -s * 0.32 + legShift
            (playerNode.childNode(withName: "leg2") as? SKSpriteNode)?.position.y = -s * 0.32 - legShift
        }

        for enemy in enemies {
            if let enemyNode = entityLayer.childNode(withName: "enemy_\(enemy.id)") {
                if enemy.inHole {
                    enemyNode.alpha = 0.7
                    let trapPos = gridToScreen(col: enemy.col, row: enemy.row)
                    enemyNode.position = CGPoint(x: trapPos.x, y: trapPos.y - tileSize * 0.15)
                    // Crop to show only bottom half
                } else {
                    enemyNode.alpha = 1.0
                    enemyNode.position = gridToScreen(col: enemy.col, row: enemy.row)
                    enemyNode.xScale = enemy.dir > 0 ? 1.0 : -1.0
                    // Leg animation
                    let s = tileSize * 0.85
                    let legShift: CGFloat = enemy.frame % 2 == 0 ? tileSize * 0.06 : -tileSize * 0.06
                    (enemyNode.childNode(withName: "eleg1") as? SKSpriteNode)?.position.y = -s * 0.32 + legShift
                    (enemyNode.childNode(withName: "eleg2") as? SKSpriteNode)?.position.y = -s * 0.32 - legShift
                }
            }
        }
    }

    // MARK: - Step Player

    func stepPlayer() {
        guard !player.dead else { return }

        let c = player.col, r = player.row
        let cur = tileAt(col: c, row: r)
        let onLadder = cur == .ladder
        let onBar    = cur == .bar
        let onGround = isSolid(col: c, row: r + 1) || r >= ROWS - 1 || onLadder
                    || isActiveHole(col: c, row: r + 1)

        // Gravity
        if !onGround && !onBar {
            player.fallTimer += 1
            if player.fallTimer >= playerFallSpeed {
                player.fallTimer = 0
                let nr = r + 1
                if nr < ROWS && isPassable(col: c, row: nr) && !isActiveHole(col: c, row: nr) {
                    player.row = nr
                }
            }
            checkEnemyCollision()
            return
        }

        player.fallTimer = 0
        player.walkTimer += 1
        guard player.walkTimer >= playerWalkSpeed else { return }
        player.walkTimer = 0

        var moved = false

        if inputLeft {
            player.facing = -1
            let nc = c - 1
            if nc >= 0 && isPassable(col: nc, row: r) && (onGround || onBar || tileAt(col: nc, row: r) == .bar) {
                player.col = nc; moved = true
            }
        } else if inputRight {
            player.facing = 1
            let nc = c + 1
            if nc < COLS && isPassable(col: nc, row: r) && (onGround || onBar || tileAt(col: nc, row: r) == .bar) {
                player.col = nc; moved = true
            }
        }

        if inputUp && onLadder {
            let nr = r - 1
            if nr >= 0 && isPassable(col: c, row: nr) { player.row = nr; moved = true }
        } else if inputUp && !onLadder && ladderAssistEnabled && onGround {
            // Ladder assist UP: snap to adjacent ladder column
            for dc in [-1, 1] {
                let nc = c + dc
                guard nc >= 0 && nc < COLS else { continue }
                let ladderHere = tileAt(col: nc, row: r) == .ladder
                let ladderAbove = r > 0 && tileAt(col: nc, row: r - 1) == .ladder
                if (ladderHere || ladderAbove) && isPassable(col: nc, row: r) {
                    player.col = nc
                    if r > 0 && isPassable(col: nc, row: r - 1) { player.row = r - 1 }
                    moved = true
                    break
                }
            }
        } else if inputDown {
            if onLadder && r + 1 < ROWS && isPassable(col: c, row: r + 1) && !isActiveHole(col: c, row: r + 1) {
                player.row = r + 1; moved = true
            }
            if !moved && onGround && r + 1 < ROWS && tileAt(col: c, row: r + 1) == .ladder {
                player.row = r + 1; moved = true
            }
            // Ladder assist DOWN: snap to adjacent ladder column
            if !moved && !onLadder && ladderAssistEnabled && onGround {
                for dc in [-1, 1] {
                    let nc = c + dc
                    guard nc >= 0 && nc < COLS else { continue }
                    let ladderHere = tileAt(col: nc, row: r) == .ladder
                    let ladderBelow = r + 1 < ROWS && tileAt(col: nc, row: r + 1) == .ladder
                    if (ladderHere || ladderBelow) && isPassable(col: nc, row: r) {
                        player.col = nc
                        if r + 1 < ROWS && isPassable(col: nc, row: r + 1) && !isActiveHole(col: nc, row: r + 1) {
                            player.row = r + 1
                        }
                        moved = true
                        break
                    }
                }
            }
        }

        if moved { player.frame = (player.frame + 1) % 4 }
        checkEnemyCollision()
    }

    func checkEnemyCollision() {
        guard respawnInvincibility <= 0 else { return }
        for e in enemies {
            if e.col == player.col && e.row == player.row && !e.inHole && !player.dead {
                killPlayer()
                return
            }
        }
    }

    // MARK: - Dig
    func tryDig(direction: Int) {
        guard !player.dead, gameState == .playing, !isPaused2 else { return }
        let dc = direction
        let digC = player.col + dc
        let digR = player.row + 1

        guard hasSupport(col: player.col, row: player.row) else { return }
        guard tileAt(col: digC, row: digR) == .brick else { return }
        guard !enemies.contains(where: { $0.col == digC && $0.row == digR && !$0.inHole }) else { return }

        grid[digR][digC] = .empty
        removeTileNode(col: digC, row: digR)

        // Add dug hole visual (dark fill)
        let holeNode = SKSpriteNode(color: theme.holeColor,
                                     size: CGSize(width: tileSize, height: tileSize))
        holeNode.position = gridToScreen(col: digC, row: digR)
        holeNode.name = "hole_\(digC)_\(digR)"
        holeNode.zPosition = -1
        tileLayer.addChild(holeNode)

        let holeLife = max(160, 320 - currentLevel * 11)
        holeTimers.append(HoleTimer(col: digC, row: digR, timer: holeLife))
        score += 10
        updateHUD()
        SoundManager.shared.playDig()
        HapticManager.shared.dig()
    }

    // MARK: - Holes
    func stepHoles() {
        var toRemove: [Int] = []
        for i in holeTimers.indices {
            holeTimers[i].timer -= 1

            // Visual warning: fill from bottom up as timer approaches 0
            let h = holeTimers[i]
            let totalLife = max(160, 320 - currentLevel * 11)
            let fraction = 1.0 - Double(h.timer) / Double(totalLife)
            if let holeNode = tileLayer.childNode(withName: "hole_\(h.col)_\(h.row)") {
                // Add/update fill indicator
                let fillName = "holefill_\(h.col)_\(h.row)"
                let fillNode: SKSpriteNode
                if let existing = holeNode.childNode(withName: fillName) as? SKSpriteNode {
                    fillNode = existing
                } else {
                    fillNode = SKSpriteNode(color: theme.brickColor, size: CGSize(width: tileSize - 2, height: 0))
                    fillNode.name = fillName
                    fillNode.anchorPoint = CGPoint(x: 0.5, y: 0)
                    fillNode.position = CGPoint(x: 0, y: -tileSize / 2)
                    holeNode.addChild(fillNode)
                }
                let fillHeight = tileSize * CGFloat(max(0, fraction - 0.3) / 0.7)
                fillNode.size = CGSize(width: tileSize - 2, height: fillHeight)
            }

            // Haptic warning when hole is about to close
            if holeTimers[i].timer == 80 {
                HapticManager.shared.holeWarning()
            }

            // "!" warning when hole is about to close
            let warnKey = "\(h.col)_\(h.row)"
            if holeTimers[i].timer < 80 && !holesWarned.contains(warnKey) {
                holesWarned.insert(warnKey)
                let warnPos = gridToScreen(col: h.col, row: h.row - 1)
                let warn = SKLabelNode(fontNamed: "Courier-Bold")
                warn.text = "!"
                warn.fontSize = 16
                warn.fontColor = UIColor(hex: "#fde68a")
                warn.position = warnPos
                warn.zPosition = 72
                warn.name = "holewarn_\(h.col)_\(h.row)"
                tileLayer.addChild(warn)

                let pulse = SKAction.sequence([
                    SKAction.scale(to: 1.4, duration: 0.25),
                    SKAction.scale(to: 1.0, duration: 0.25)
                ])
                warn.run(SKAction.repeatForever(pulse))
            }

            if holeTimers[i].timer <= 0 {
                // Crush trapped enemies
                for j in enemies.indices {
                    if enemies[j].col == h.col && enemies[j].row == h.row && enemies[j].inHole {
                        respawnEnemy(index: j)
                    }
                }
                // Kill player if in the hole
                if player.col == h.col && player.row == h.row && !player.dead {
                    killPlayer()
                }
                // Remove hole visual and warning
                tileLayer.childNode(withName: "hole_\(h.col)_\(h.row)")?.removeFromParent()
                tileLayer.childNode(withName: "holewarn_\(h.col)_\(h.row)")?.removeFromParent()
                holesWarned.remove(warnKey)
                // Restore the brick
                grid[h.row][h.col] = .brick
                addTileNode(tile: .brick, col: h.col, row: h.row)
                toRemove.append(i)
            }
        }
        for i in toRemove.reversed() { holeTimers.remove(at: i) }
    }

    // MARK: - Gold & Win
    func checkGoldPickup() {
        let t = tileAt(col: player.col, row: player.row)
        guard t == .gold else { return }
        grid[player.row][player.col] = .empty
        removeTileNode(col: player.col, row: player.row)
        goldLeft -= 1
        score += 100

        // Track this gold as collected so it stays gone on respawn
        let key = "\(player.col)_\(player.row)"
        collectedGoldPositions.insert(key)

        updateHUD()
        SoundManager.shared.playCollect()
        HapticManager.shared.collectOrb()
        if goldLeft == 0 { triggerTeleport() }
    }

    func triggerTeleport() {
        gameState = .transitioning
        SoundManager.shared.playTeleport()
        HapticManager.shared.levelComplete()
        guard let playerNode = entityLayer.childNode(withName: "player") else { return }
        let scaleUp   = SKAction.scale(to: 2.5, duration: 0.6)
        let fadeOut   = SKAction.fadeOut(withDuration: 0.3)
        let flash     = SKAction.run { [weak self] in self?.showScreenFlash() }
        let wait      = SKAction.wait(forDuration: 0.5)
        let nextLevel = SKAction.run { [weak self] in self?.advanceLevel() }
        let sequence  = SKAction.sequence([scaleUp, flash, fadeOut, wait, nextLevel])
        playerNode.run(sequence)
    }

    func showScreenFlash() {
        let flash = SKSpriteNode(color: theme.flashColor,
                                 size: frame.size)
        flash.position = CGPoint(x: frame.midX, y: frame.midY)
        flash.zPosition = 100
        flash.alpha = 0
        addChild(flash)
        let fadeIn  = SKAction.fadeAlpha(to: 1.0, duration: 0.15)
        let fadeOut = SKAction.fadeAlpha(to: 0.0, duration: 0.3)
        flash.run(SKAction.sequence([fadeIn, fadeOut, SKAction.removeFromParent()]))
    }

    var levelCompleteOverlay: SKNode?
    var lastCompletedLevelNum: Int = 0
    var lastCompletedElapsed: Double = 0

    func advanceLevel() {
        let elapsed = CACurrentMediaTime() - levelStartTime
        let baseBonus = 500 + currentLevel * 50
        let speedBonus = max(0, 1000 - Int(elapsed * 10))
        let totalBonus = baseBonus + speedBonus
        score += totalBonus
        
        // Save per-level best
        let levelNum = currentLevel + 1
        lastCompletedLevelNum = levelNum
        lastCompletedElapsed = elapsed
        let bestKey = "pg_best_L\(levelNum)"
        let prevBest = UserDefaults.standard.integer(forKey: bestKey)
        if score > prevBest {
            UserDefaults.standard.set(score, forKey: bestKey)
        }
        
        // Unlock next level
        let unlocked = UserDefaults.standard.integer(forKey: "pg_unlocked")
        if levelNum >= unlocked {
            UserDefaults.standard.set(levelNum + 1, forKey: "pg_unlocked")
        }
        
        currentLevel += 1
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "pg_hs")
        }
        
        // Show level complete screen
        gameState = .levelComplete
        showLevelCompleteScreen(elapsed: elapsed, baseBonus: baseBonus, speedBonus: speedBonus, totalBonus: totalBonus)
    }

    func showLevelCompleteScreen(elapsed: Double, baseBonus: Int, speedBonus: Int, totalBonus: Int) {
        let overlay = SKNode()
        overlay.name = "levelcomplete_overlay"
        overlay.zPosition = 150

        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.75),
                                  size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "LEVEL CLEAR!"
        title.fontSize = 26
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + 90)
        overlay.addChild(title)

        let timeLine = SKLabelNode(fontNamed: "Courier-Bold")
        timeLine.text = String(format: "TIME: %.1fs", elapsed)
        timeLine.fontSize = 14
        timeLine.fontColor = .white
        timeLine.position = CGPoint(x: frame.midX, y: frame.midY + 55)
        overlay.addChild(timeLine)

        let speedLine = SKLabelNode(fontNamed: "Courier-Bold")
        speedLine.text = "SPEED BONUS: +\(speedBonus)"
        speedLine.fontSize = 14
        speedLine.fontColor = theme.ladderColor
        speedLine.position = CGPoint(x: frame.midX, y: frame.midY + 30)
        overlay.addChild(speedLine)

        let totalLine = SKLabelNode(fontNamed: "Courier-Bold")
        totalLine.text = "TOTAL BONUS: +\(totalBonus)"
        totalLine.fontSize = 16
        totalLine.fontColor = theme.goldColor
        totalLine.position = CGPoint(x: frame.midX, y: frame.midY + 5)
        overlay.addChild(totalLine)
        
        let scoreLine = SKLabelNode(fontNamed: "Courier-Bold")
        scoreLine.text = "SCORE: \(score)"
        scoreLine.fontSize = 14
        scoreLine.fontColor = .white
        scoreLine.position = CGPoint(x: frame.midX, y: frame.midY - 25)
        overlay.addChild(scoreLine)

        if currentLevel >= levelData.count {
            // Game complete — show credits button
            let winLine = SKLabelNode(fontNamed: "Courier-Bold")
            winLine.text = "ALL LEVELS COMPLETE!"
            winLine.fontSize = 14
            winLine.fontColor = theme.goldColor
            winLine.position = CGPoint(x: frame.midX, y: frame.midY - 55)
            overlay.addChild(winLine)

            let creditsBtn = makeOverlayButton(text: "VIEW CREDITS", y: frame.midY - 95, name: "btn_lc_credits")
            overlay.addChild(creditsBtn)
        } else {
            let continueBtn = makeOverlayButton(text: "CONTINUE", y: frame.midY - 65, name: "btn_lc_continue")
            overlay.addChild(continueBtn)

            let menuBtn = makeOverlayButton(text: "MAIN MENU", y: frame.midY - 110, name: "btn_lc_menu")
            overlay.addChild(menuBtn)
        }

        SoundManager.shared.playLevelUp()
        addChild(overlay)
        levelCompleteOverlay = overlay
    }

    func hideLevelComplete() {
        levelCompleteOverlay?.removeFromParent()
        levelCompleteOverlay = nil
    }

    // MARK: - Smart Initials Entry
    var nameEntryOverlay: SKNode?
    var pendingMenuAfterName = false
    var pendingCreditsAfterName = false

    func showNameEntry() {
        let pm = PlayerProfileManager.shared

        // Case 3: Multiple saved profiles — show WHO'S PLAYING? picker
        if pm.savedProfiles.count >= 2 {
            showProfilePicker()
            return
        }

        // Case 1: Has initials — show confirmation card
        if pm.hasInitials {
            showInitialsConfirmation(initials: pm.currentInitials)
            return
        }

        // Case 2: No initials — show UIAlertController text entry
        showTextFieldEntry()
    }

    func showProfilePicker() {
        let overlay = SKNode()
        overlay.name = "nameentry_overlay"
        overlay.zPosition = 200

        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.8),
                                  size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let cardW: CGFloat = 300
        let cardH: CGFloat = 150
        let panel = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 12)
        panel.fillColor = UIColor(hex: "#0a1628").withAlphaComponent(0.95)
        panel.strokeColor = UIColor(hex: "#2dd4bf")
        panel.lineWidth = 1.5
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(panel)

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "WHO'S PLAYING?"
        title.fontSize = 16
        title.fontColor = UIColor(hex: "#2dd4bf")
        title.position = CGPoint(x: frame.midX, y: frame.midY + 40)
        overlay.addChild(title)

        // Profile buttons in a row (up to 4 + NEW)
        let profiles = Array(PlayerProfileManager.shared.savedProfiles.prefix(4))
        let btnW: CGFloat = 56
        let btnGap: CGFloat = 8
        let totalBtns = profiles.count + 1 // +1 for "+ NEW"
        let totalW = CGFloat(totalBtns) * btnW + CGFloat(totalBtns - 1) * btnGap
        let startX = frame.midX - totalW / 2 + btnW / 2

        for (i, initials) in profiles.enumerated() {
            let btn = SKNode()
            btn.name = "profile_\(initials)"
            btn.position = CGPoint(x: startX + CGFloat(i) * (btnW + btnGap), y: frame.midY - 10)

            let bg = SKShapeNode(rectOf: CGSize(width: btnW, height: 36), cornerRadius: 8)
            bg.fillColor = UIColor(hex: "#1e293b")
            bg.strokeColor = UIColor(hex: "#2dd4bf")
            bg.lineWidth = 1
            btn.addChild(bg)

            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = initials
            label.fontSize = 16
            label.fontColor = theme.goldColor
            label.verticalAlignmentMode = .center
            btn.addChild(label)

            overlay.addChild(btn)
        }

        // "+ NEW" button
        let newBtn = SKNode()
        newBtn.name = "profile_new"
        newBtn.position = CGPoint(x: startX + CGFloat(profiles.count) * (btnW + btnGap), y: frame.midY - 10)

        let newBg = SKShapeNode(rectOf: CGSize(width: btnW, height: 36), cornerRadius: 8)
        newBg.fillColor = UIColor(hex: "#1e293b")
        newBg.strokeColor = theme.goldColor.withAlphaComponent(0.4)
        newBg.lineWidth = 1
        newBtn.addChild(newBg)

        let newLabel = SKLabelNode(fontNamed: "Courier-Bold")
        newLabel.text = "+ NEW"
        newLabel.fontSize = 10
        newLabel.fontColor = theme.goldColor.withAlphaComponent(0.6)
        newLabel.verticalAlignmentMode = .center
        newBtn.addChild(newLabel)

        overlay.addChild(newBtn)

        addChild(overlay)
        nameEntryOverlay = overlay
    }

    func showInitialsConfirmation(initials: String) {
        nameEntryOverlay?.removeFromParent()

        let overlay = SKNode()
        overlay.name = "nameentry_overlay"
        overlay.zPosition = 200

        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.8),
                                  size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let cardW: CGFloat = 300
        let cardH: CGFloat = 200
        let panel = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 12)
        panel.fillColor = UIColor(hex: "#0a1628").withAlphaComponent(0.95)
        panel.strokeColor = UIColor(hex: "#2dd4bf")
        panel.lineWidth = 1.5
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(panel)

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "NEW HIGH SCORE!"
        title.fontSize = 18
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + 65)
        overlay.addChild(title)

        let saveAs = SKLabelNode(fontNamed: "Courier-Bold")
        saveAs.text = "Save as"
        saveAs.fontSize = 13
        saveAs.fontColor = UIColor(hex: "#94a3b8")
        saveAs.position = CGPoint(x: frame.midX - 40, y: frame.midY + 30)
        saveAs.horizontalAlignmentMode = .right
        overlay.addChild(saveAs)

        // Initials display box
        let initialsBox = SKShapeNode(rectOf: CGSize(width: 60, height: 30), cornerRadius: 6)
        initialsBox.fillColor = UIColor(hex: "#1e293b")
        initialsBox.strokeColor = UIColor(hex: "#2dd4bf")
        initialsBox.lineWidth = 1
        initialsBox.position = CGPoint(x: frame.midX + 5, y: frame.midY + 33)
        overlay.addChild(initialsBox)

        let initialsLabel = SKLabelNode(fontNamed: "Courier-Bold")
        initialsLabel.text = initials
        initialsLabel.fontSize = 16
        initialsLabel.fontColor = theme.goldColor
        initialsLabel.verticalAlignmentMode = .center
        initialsLabel.position = CGPoint(x: frame.midX + 5, y: frame.midY + 33)
        overlay.addChild(initialsLabel)

        let questionMark = SKLabelNode(fontNamed: "Courier-Bold")
        questionMark.text = "?"
        questionMark.fontSize = 13
        questionMark.fontColor = UIColor(hex: "#94a3b8")
        questionMark.position = CGPoint(x: frame.midX + 45, y: frame.midY + 30)
        questionMark.horizontalAlignmentMode = .left
        overlay.addChild(questionMark)

        // YES button
        let yesBtn = makeOverlayButton(text: "YES, THAT'S ME", y: frame.midY - 15, name: "btn_confirm_yes")
        overlay.addChild(yesBtn)

        // DIFFERENT button
        let diffBtn = SKNode()
        diffBtn.name = "btn_confirm_different"
        diffBtn.position = CGPoint(x: frame.midX, y: frame.midY - 60)

        let diffBg = SKShapeNode(rectOf: CGSize(width: 200, height: 36), cornerRadius: 8)
        diffBg.fillColor = UIColor(hex: "#1e293b")
        diffBg.strokeColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.4)
        diffBg.lineWidth = 1
        diffBtn.addChild(diffBg)

        let diffLabel = SKLabelNode(fontNamed: "Courier-Bold")
        diffLabel.text = "USE DIFFERENT INITIALS"
        diffLabel.fontSize = 10
        diffLabel.fontColor = UIColor(hex: "#94a3b8")
        diffLabel.verticalAlignmentMode = .center
        diffBtn.addChild(diffLabel)

        overlay.addChild(diffBtn)

        addChild(overlay)
        nameEntryOverlay = overlay
    }

    func showTextFieldEntry() {
        nameEntryOverlay?.removeFromParent()
        nameEntryOverlay = nil

        guard let viewController = self.view?.window?.rootViewController else {
            // Fallback: save with "???" if no VC available
            saveScoreWithInitials("???")
            return
        }

        let alert = UIAlertController(title: "ENTER YOUR INITIALS",
                                       message: "3 letters for the leaderboard",
                                       preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = "e.g. JAH"
            field.autocapitalizationType = .allCharacters
            field.autocorrectionType = .no
        }

        let saveAction = UIAlertAction(title: "SAVE", style: .default) { [weak self] _ in
            guard let self else { return }
            let raw = alert.textFields?.first?.text ?? "???"
            var initials = raw.uppercased().filter { $0.isLetter }
            if initials.isEmpty { initials = "???" }
            // Pad to 3 chars
            while initials.count < 3 { initials += " " }
            initials = String(initials.prefix(3))
            PlayerProfileManager.shared.saveProfile(initials)
            self.saveScoreWithInitials(initials)
        }

        let skipAction = UIAlertAction(title: "SKIP", style: .cancel) { [weak self] _ in
            self?.saveScoreWithInitials("???")
        }

        alert.addAction(saveAction)
        alert.addAction(skipAction)
        viewController.present(alert, animated: true)
    }

    func saveScoreWithInitials(_ initials: String) {
        let entry = ScoreEntry(name: initials, score: score, time: lastCompletedElapsed)
        var scores = LeaderboardScene.loadScores(forLevel: lastCompletedLevelNum)
        scores.append(entry)
        LeaderboardScene.saveScores(scores, forLevel: lastCompletedLevelNum)

        nameEntryOverlay?.removeFromParent()
        nameEntryOverlay = nil

        if pendingCreditsAfterName {
            pendingCreditsAfterName = false
            goToCredits()
        } else if pendingMenuAfterName {
            pendingMenuAfterName = false
            goToMainMenu()
        } else {
            showLevelBanner()
        }
    }

    func showLevelBanner() {
        gameState = .transitioning
        let banner = SKLabelNode(fontNamed: "Courier-Bold")
        banner.text = "LEVEL \(currentLevel + 1) — \(levelNames[currentLevel % levelNames.count])"
        banner.fontSize = 14
        banner.fontColor = theme.goldColor
        banner.position = CGPoint(x: frame.midX, y: frame.midY)
        banner.zPosition = 150
        addChild(banner)
        let wait   = SKAction.wait(forDuration: 1.5)
        let start  = SKAction.run { [weak self] in
            banner.removeFromParent()
            self?.startLevel(self?.currentLevel ?? 0)
        }
        banner.run(SKAction.sequence([wait, start]))
    }

    // MARK: - Enemy AI

    func stepEnemies() {
        for i in enemies.indices { stepEnemy(index: i) }
    }

    func stepEnemy(index i: Int) {
        guard !enemies[i].inHole else { return }

        let c = enemies[i].col, r = enemies[i].row
        let cur = tileAt(col: c, row: r)
        let onLadder = cur == .ladder
        let onBar    = cur == .bar
        let onGround = isSolid(col: c, row: r + 1) || r >= ROWS - 1 || onLadder

        // Gravity
        if !onGround && !onBar {
            enemies[i].fallTimer += 1
            if enemies[i].fallTimer >= 5 {
                enemies[i].fallTimer = 0
                if r + 1 < ROWS && isPassable(col: c, row: r + 1) {
                    enemies[i].row += 1
                    checkEnemyHole(index: i)
                }
            }
            return
        }
        enemies[i].fallTimer = 0
        enemies[i].walkTimer += 1
        guard enemies[i].walkTimer >= enemies[i].walkSpeed else { return }
        enemies[i].walkTimer = 0

        // Patrol cooldown — force patrol movement, skip normal AI
        if enemies[i].patrolCooldown > 0 {
            enemies[i].patrolCooldown -= 1
            enemies[i].goal = .patrol
            let nc = c + enemies[i].dir
            if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) {
                enemies[i].col = nc
                enemies[i].frame = (enemies[i].frame + 1) % 4
            } else {
                enemies[i].dir *= -1
            }
            checkEnemyHole(index: i)
            updateEnemyStuckDetection(i)
            return
        }

        // Think — decide chase vs patrol
        enemies[i].thinkTimer += 1
        if enemies[i].thinkTimer >= enemies[i].thinkInterval {
            enemies[i].thinkTimer = 0
            let dist = abs(player.col - c) + abs(player.row - r)
            enemies[i].goal = (dist < 9 || Double.random(in: 0...1) < 0.65) ? .chase : .patrol
            if enemies[i].goal == .patrol && Double.random(in: 0...1) < 0.35 {
                enemies[i].dir *= -1
            }
        }

        var moved = false

        if enemies[i].goal == .chase {
            moved = chaseStep(index: i, c: c, r: r, onLadder: onLadder, onGround: onGround, onBar: onBar)
        } else {
            // Patrol
            let nc = c + enemies[i].dir
            if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) && (onGround || onBar) {
                enemies[i].col = nc; moved = true
            } else {
                enemies[i].dir *= -1
                let nc2 = c + enemies[i].dir
                if nc2 >= 0 && nc2 < COLS && isPassable(col: nc2, row: r) && !isActiveHole(col: nc2, row: r) {
                    enemies[i].col = nc2; moved = true
                }
            }
        }

        if moved { enemies[i].frame = (enemies[i].frame + 1) % 4 }
        checkEnemyHole(index: i)

        // Stuck detection
        updateEnemyStuckDetection(i)

        // Ladder oscillation prevention
        let nowOnLadder = tileAt(col: enemies[i].col, row: enemies[i].row) == .ladder
        if nowOnLadder {
            if enemies[i].lastLadderCol == enemies[i].col {
                enemies[i].ladderVisitCount += 1
            } else {
                enemies[i].lastLadderCol = enemies[i].col
                enemies[i].ladderVisitCount = 1
            }
            // Too long on one ladder — force exit
            if enemies[i].ladderVisitCount > 6 {
                enemies[i].ladderVisitCount = 0
                enemies[i].patrolCooldown = 30
                enemies[i].goal = .patrol
                for dc in [enemies[i].dir, -enemies[i].dir] {
                    let nc = enemies[i].col + dc
                    if nc >= 0 && nc < COLS &&
                       isPassable(col: nc, row: enemies[i].row) &&
                       !isActiveHole(col: nc, row: enemies[i].row) {
                        enemies[i].col = nc
                        enemies[i].dir = dc
                        enemies[i].stuckCounter = 0
                        break
                    }
                }
            }
        } else {
            enemies[i].ladderVisitCount = 0
            enemies[i].lastLadderCol = -1
        }
    }

    // MARK: - Chase AI

    func chaseStep(index i: Int, c: Int, r: Int, onLadder: Bool, onGround: Bool, onBar: Bool) -> Bool {
        let pc = player.col
        let pr = player.row

        var moved = false

        // Priority 1: If on ladder, move toward player row
        if onLadder {
            if pr < r {
                // Player is above — climb up
                let nr = r - 1
                if nr >= 0 && isPassable(col: c, row: nr) {
                    enemies[i].row = nr; moved = true
                }
            } else if pr > r {
                // Player is below — climb down
                let nr = r + 1
                if nr < ROWS && isPassable(col: c, row: nr) {
                    enemies[i].row = nr; moved = true
                }
            } else {
                // Same row as player — exit ladder horizontally
                let hDir = pc > c ? 1 : -1
                let nc = c + hDir
                if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) {
                    enemies[i].col = nc; enemies[i].dir = hDir; moved = true
                }
            }
        }

        // Priority 2: Move horizontally toward player
        if !moved && onGround {
            let hDir = pc > c ? 1 : (pc < c ? -1 : 0)
            if hDir != 0 {
                let nc = c + hDir
                if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) {
                    enemies[i].col = nc; enemies[i].dir = hDir; moved = true
                }
            }
        }

        // Priority 3: If player is on a different row and we're on ground, find a ladder
        if !moved && onGround && pr != r {
            let searchDir = pc > c ? 1 : (pc < c ? -1 : (enemies[i].dir))
            // Search toward player for a ladder
            for dist in 1...6 {
                let lc = c + searchDir * dist
                if lc < 0 || lc >= COLS { break }
                if !isPassable(col: lc, row: r) { break }

                let ladderHere = tileAt(col: lc, row: r) == .ladder
                let ladderBelow = r + 1 < ROWS && tileAt(col: lc, row: r + 1) == .ladder
                if ladderHere || ladderBelow {
                    let nc = c + searchDir
                    if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) {
                        enemies[i].col = nc; enemies[i].dir = searchDir; moved = true
                    }
                    break
                }
            }
            // Also search opposite direction
            if !moved {
                for dist in 1...6 {
                    let lc = c - searchDir * dist
                    if lc < 0 || lc >= COLS { break }
                    if !isPassable(col: lc, row: r) { break }

                    let ladderHere = tileAt(col: lc, row: r) == .ladder
                    let ladderBelow = r + 1 < ROWS && tileAt(col: lc, row: r + 1) == .ladder
                    if ladderHere || ladderBelow {
                        let nc = c - searchDir
                        if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) {
                            enemies[i].col = nc; enemies[i].dir = -searchDir; moved = true
                        }
                        break
                    }
                }
            }
        }

        // Priority 4: Descend into ladder below current position
        if !moved && onGround && pr > r {
            if r + 1 < ROWS && tileAt(col: c, row: r + 1) == .ladder && isPassable(col: c, row: r + 1) {
                enemies[i].row = r + 1; moved = true
            }
        }

        // Priority 5: If nothing worked — try opposite direction
        if !moved {
            let nc = c + (-enemies[i].dir)
            if nc >= 0 && nc < COLS && isPassable(col: nc, row: r) && !isActiveHole(col: nc, row: r) {
                enemies[i].col = nc; enemies[i].dir *= -1; moved = true
            }
        }

        // Priority 6: If STILL nothing — accelerate stuck escape
        if !moved {
            enemies[i].stuckCounter += 3
        }

        if moved { enemies[i].stuckCounter = 0 }
        return moved
    }

    // MARK: - Stuck Detection & Escape

    func updateEnemyStuckDetection(_ i: Int) {
        if enemies[i].col == enemies[i].lastCol && enemies[i].row == enemies[i].lastRow {
            enemies[i].stuckCounter += 1
        } else {
            enemies[i].stuckCounter = 0
            enemies[i].lastCol = enemies[i].col
            enemies[i].lastRow = enemies[i].row
        }

        if enemies[i].stuckCounter >= 2 {
            forceEnemyEscape(i)
        }
    }

    func forceEnemyEscape(_ i: Int) {
        enemies[i].stuckCounter = 0
        enemies[i].escapeAttempts += 1

        let c = enemies[i].col, r = enemies[i].row

        // Strategy 1: flip direction and move
        enemies[i].dir *= -1
        let nc1 = c + enemies[i].dir
        if nc1 >= 0 && nc1 < COLS && isPassable(col: nc1, row: r) && !isActiveHole(col: nc1, row: r) {
            enemies[i].col = nc1
            enemies[i].patrolCooldown = 15
            enemies[i].goal = .patrol
            enemies[i].escapeAttempts = 0
            return
        }

        // Strategy 2: try the other direction
        let nc2 = c - enemies[i].dir
        if nc2 >= 0 && nc2 < COLS && isPassable(col: nc2, row: r) && !isActiveHole(col: nc2, row: r) {
            enemies[i].col = nc2
            enemies[i].dir *= -1
            enemies[i].patrolCooldown = 15
            enemies[i].goal = .patrol
            enemies[i].escapeAttempts = 0
            return
        }

        // Strategy 3: try moving down (fall off ledge)
        let nr = r + 1
        if nr < ROWS && isPassable(col: c, row: nr) && !isActiveHole(col: c, row: nr) {
            enemies[i].row = nr
            enemies[i].patrolCooldown = 10
            enemies[i].escapeAttempts = 0
            return
        }

        // Strategy 4: try moving up (climb ladder)
        if tileAt(col: c, row: r) == .ladder && r > 0 && isPassable(col: c, row: r - 1) {
            enemies[i].row = r - 1
            enemies[i].patrolCooldown = 10
            enemies[i].escapeAttempts = 0
            return
        }

        // Strategy 5: teleport to nearest platform (last resort)
        if enemies[i].escapeAttempts >= 5 {
            respawnEnemyNearPlayer(i)
            enemies[i].escapeAttempts = 0
        }
    }

    func respawnEnemyNearPlayer(_ i: Int) {
        let minDist = 5
        for _ in 0..<20 {
            let tryCol = Int.random(in: 0..<COLS)
            let tryRow = Int.random(in: 1..<ROWS - 1)

            let dist = abs(tryCol - player.col)

            if dist >= minDist &&
               isPassable(col: tryCol, row: tryRow) &&
               isSolid(col: tryCol, row: tryRow + 1) &&
               !isActiveHole(col: tryCol, row: tryRow) {
                enemies[i].col = tryCol
                enemies[i].row = tryRow
                enemies[i].goal = .chase
                enemies[i].stuckCounter = 0
                enemies[i].dir = player.col > tryCol ? 1 : -1
                enemies[i].ladderVisitCount = 0
                enemies[i].lastLadderCol = -1
                return
            }
        }
    }

    func checkEnemyHole(index i: Int) {
        let e = enemies[i]
        guard !e.inHole, holeTimers.contains(where: { $0.col == e.col && $0.row == e.row }) else { return }
        enemies[i].inHole = true
        if tileAt(col: e.col, row: e.row) == .gold {
            grid[e.row][e.col] = .empty
            removeTileNode(col: e.col, row: e.row)
            enemies[i].carriesGold = true
            enemies[i].savedGoldCol = e.col
            enemies[i].savedGoldRow = e.row
        }
        score += 200; updateHUD()
        SoundManager.shared.playTrap()
        HapticManager.shared.trapEnemy()
    }

    func respawnEnemy(index i: Int) {
        if enemies[i].carriesGold, enemies[i].savedGoldRow >= 0 {
            let sc = enemies[i].savedGoldCol, sr = enemies[i].savedGoldRow
            if tileAt(col: sc, row: sr) == .empty {
                grid[sr][sc] = .gold; addTileNode(tile: .gold, col: sc, row: sr)
                goldLeft += 1
            }
            enemies[i].carriesGold = false
        }
        enemies[i].inHole = false
        for c in 0..<COLS {
            if isPassable(col: c, row: 0) && isPassable(col: c, row: 1) {
                enemies[i].col = c; enemies[i].row = 0; return
            }
        }
        enemies[i].col = 0; enemies[i].row = 0
    }

    // MARK: - Kill Player
    func killPlayer() {
        guard !player.dead else { return }
        player.dead = true; lives -= 1; updateHUD()
        SoundManager.shared.playDeath()
        HapticManager.shared.playerDeath()
        flashDeathScreen()
        flashLivesLost()
        if let playerNode = entityLayer.childNode(withName: "player") {
            playerNode.alpha = 0.35
        }

        if lives <= 0 {
            // ALL LIVES GONE — full reset after delay
            collectedGoldPositions = []
            let wait = SKAction.wait(forDuration: 0.9)
            let gameOver = SKAction.run { [weak self] in
                guard let self else { return }
                self.gameState = .gameOver
                MusicManager.shared.stopAll(fadeOut: true)
                self.showGameOver()
            }
            run(SKAction.sequence([wait, gameOver]))
        } else {
            // STILL HAVE LIVES — soft respawn (keep collected gold)
            let wait = SKAction.wait(forDuration: 0.9)
            let respawn = SKAction.run { [weak self] in
                self?.softRespawn()
            }
            run(SKAction.sequence([wait, respawn]))
        }
    }

    // MARK: - Countdown

    func startCountdown(completion: @escaping () -> Void) {
        isPaused2 = true
        isCountingDown = true
        let numbers = ["3", "2", "1", "GO!"]
        let goldColor = theme.goldColor
        let tealColor = UIColor(hex: "#2dd4bf")
        let colors = [goldColor, goldColor, goldColor, tealColor]

        var sequence = [SKAction]()

        for (i, text) in numbers.enumerated() {
            let show = SKAction.run { [weak self] in
                guard let self = self else { return }
                // Remove previous number
                self.uiLayer.childNode(withName: "countdown")?.removeFromParent()
                self.uiLayer.childNode(withName: "countdown_shadow")?.removeFromParent()

                let label = SKLabelNode(fontNamed: "Courier-Bold")
                label.text = text
                label.fontSize = text == "GO!" ? 72 : 96
                label.fontColor = colors[i]
                label.position = CGPoint(x: self.frame.midX, y: self.frame.midY)
                label.zPosition = 130
                label.name = "countdown"
                label.setScale(text == "GO!" ? 0.8 : 1.4)
                self.uiLayer.addChild(label)

                // Shadow
                let shadow = SKLabelNode(fontNamed: "Courier-Bold")
                shadow.text = text
                shadow.fontSize = label.fontSize
                shadow.fontColor = UIColor(hex: "#000000").withAlphaComponent(0.4)
                shadow.position = CGPoint(x: self.frame.midX + 3, y: self.frame.midY - 3)
                shadow.zPosition = 129
                shadow.name = "countdown_shadow"
                shadow.setScale(label.xScale)
                self.uiLayer.addChild(shadow)

                // Scale animation
                if text == "GO!" {
                    let popIn = SKAction.sequence([
                        SKAction.scale(to: 1.2, duration: 0.25),
                        SKAction.scale(to: 1.0, duration: 0.25)
                    ])
                    label.run(popIn)
                    shadow.run(popIn.copy() as! SKAction)
                } else {
                    let popIn = SKAction.scale(to: 1.0, duration: 0.7)
                    label.run(popIn)
                    shadow.run(popIn.copy() as! SKAction)
                }
            }

            let wait = SKAction.wait(forDuration: text == "GO!" ? 0.8 : 1.0)
            sequence.append(contentsOf: [show, wait])
        }

        // Clean up and start game
        let cleanup = SKAction.run { [weak self] in
            self?.uiLayer.childNode(withName: "countdown")?.removeFromParent()
            self?.uiLayer.childNode(withName: "countdown_shadow")?.removeFromParent()
            self?.isCountingDown = false
            self?.isPaused2 = false
            completion()
        }
        sequence.append(cleanup)

        run(SKAction.sequence(sequence))
    }

    // MARK: - Soft Respawn (keep collected gold)
    func softRespawn() {
        // Clear holes
        holeTimers.removeAll()
        holesWarned.removeAll()

        // Remove tile and entity visuals
        tileLayer.removeAllChildren()
        entityLayer.removeAllChildren()

        // Rebuild grid from level data
        let lvlIndex = currentLevel % levelData.count
        grid = parseLevel(levelData[lvlIndex])

        // Count gold and remove previously collected gold from grid
        goldTotal = 0; goldLeft = 0
        for r in 0..<ROWS {
            for c in 0..<COLS {
                if grid[r][c] == .gold {
                    let key = "\(c)_\(r)"
                    if collectedGoldPositions.contains(key) {
                        // Already collected — remove from grid
                        grid[r][c] = .empty
                    } else {
                        goldTotal += 1; goldLeft += 1
                    }
                }
            }
        }

        // Rebuild tile visuals
        buildTileNodes()

        // Respawn player at spawn point
        let spawnPos = findSpawn(nearCol: 10, nearRow: 1)
        player = PlayerData(col: spawnPos.col, row: spawnPos.row)
        spawnPlayerNode()

        // Reset enemies to starting positions
        let enemyCount = min(2 + currentLevel / 3, 6)
        let enemySpeed = max(13, enemyBaseSpeed - Int(Double(currentLevel) * 0.65))
        let spawnCols = [2, 19, 1, 20, 5, 16]
        let speedOffsets = [0, 4, 7, 2, 6, 1]

        enemies = (0..<enemyCount).map { i in
            var spawnCol = spawnCols[i % 6]
            let spawnRow = 1
            if spawnCol == player.col && spawnRow == player.row {
                spawnCol = (spawnCol + 3) % COLS
            }
            var e = EnemyData(col: spawnCol, row: spawnRow)
            e.walkSpeed = enemySpeed + speedOffsets[i % 6]
            e.walkTimer = speedOffsets[i % 6]
            e.thinkInterval = 4 + (i % 4)
            e.dir = i % 2 == 0 ? 1 : -1
            return e
        }
        enemies.forEach { spawnEnemyNode($0) }

        // Flash lives indicator
        flashLivesLost()

        // Resume gameplay — timer continues (no reset)
        gameState = .playing
        isPaused2 = true
        lastUpdateTime = 0
        respawnInvincibility = 60  // 1 second invincibility after respawn
        updateHUD()

        // Start countdown, then unlock game
        startCountdown { }
    }

    // MARK: - Death Visual Effects

    func flashDeathScreen() {
        let overlay = SKSpriteNode(color: UIColor(hex: "#f87171").withAlphaComponent(0.45), size: frame.size)
        overlay.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.zPosition = 95
        overlay.alpha = 0

        uiLayer.addChild(overlay)

        let flashIn = SKAction.fadeAlpha(to: 1.0, duration: 0.08)
        let hold = SKAction.wait(forDuration: 0.12)
        let fadeOut = SKAction.fadeOut(withDuration: 0.35)
        let remove = SKAction.removeFromParent()
        overlay.run(SKAction.sequence([flashIn, hold, fadeOut, remove]))
    }

    func flashLivesLost() {
        let originalColor = theme.goldColor
        let redColor = UIColor(hex: "#f87171")

        // Flash lives label: red→gold 3 times, 0.15s each step
        let turnRed = SKAction.run { [weak self] in
            self?.livesLabel.fontColor = redColor
        }
        let turnGold = SKAction.run { [weak self] in
            self?.livesLabel.fontColor = originalColor
        }
        let step = SKAction.wait(forDuration: 0.15)
        let flash = SKAction.sequence([
            turnRed, step, turnGold, step,
            turnRed, step, turnGold, step,
            turnRed, step, turnGold
        ])
        livesLabel.run(flash)

        // "-1 LIFE" float text with shadow
        let pos = CGPoint(x: frame.midX, y: frame.midY + 40)

        // Shadow
        let shadow = SKLabelNode(fontNamed: "Courier-Bold")
        shadow.text = "-1 LIFE"
        shadow.fontSize = 28
        shadow.fontColor = UIColor.black.withAlphaComponent(0.6)
        shadow.position = CGPoint(x: pos.x + 2, y: pos.y - 2)
        shadow.zPosition = 95
        shadow.setScale(0.5)
        uiLayer.addChild(shadow)

        // Main label
        let lostLabel = SKLabelNode(fontNamed: "Courier-Bold")
        lostLabel.text = "-1 LIFE"
        lostLabel.fontSize = 28
        lostLabel.fontColor = redColor
        lostLabel.position = pos
        lostLabel.zPosition = 96
        lostLabel.setScale(0.5)
        uiLayer.addChild(lostLabel)

        // Animation: scale up, float up, then fade out
        let scaleUp = SKAction.scale(to: 1.0, duration: 0.15)
        let floatUp = SKAction.moveBy(x: 0, y: 80, duration: 1.2)
        let delayFade = SKAction.wait(forDuration: 0.8)
        let fadeOut = SKAction.fadeOut(withDuration: 0.4)
        let remove = SKAction.removeFromParent()

        let anim = SKAction.sequence([
            scaleUp,
            SKAction.group([floatUp, SKAction.sequence([delayFade, fadeOut])]),
            remove
        ])
        lostLabel.run(anim)
        shadow.run(anim.copy() as! SKAction)
    }

    // MARK: - Game Over Screen
    func showGameOver() {
        let overlay = SKNode()
        overlay.name = "gameover_overlay"
        overlay.zPosition = 150

        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.75),
                                  size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "GAME OVER"
        title.fontSize = 32
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + 80)
        overlay.addChild(title)

        let scoreLine = SKLabelNode(fontNamed: "Courier-Bold")
        scoreLine.text = "SCORE: \(score)"
        scoreLine.fontSize = 16
        scoreLine.fontColor = .white
        scoreLine.position = CGPoint(x: frame.midX, y: frame.midY + 40)
        overlay.addChild(scoreLine)

        let bestLine = SKLabelNode(fontNamed: "Courier-Bold")
        bestLine.text = "BEST: \(max(highScore, score))"
        bestLine.fontSize = 14
        bestLine.fontColor = theme.ladderColor
        bestLine.position = CGPoint(x: frame.midX, y: frame.midY + 15)
        overlay.addChild(bestLine)

        let playAgainBtn = makeOverlayButton(text: "PLAY AGAIN", y: frame.midY - 35, name: "btn_play_again")
        overlay.addChild(playAgainBtn)

        let menuBtn = makeOverlayButton(text: "MAIN MENU", y: frame.midY - 80, name: "btn_main_menu")
        overlay.addChild(menuBtn)

        addChild(overlay)
        gameOverOverlay = overlay
    }

    func makeOverlayButton(text: String, y: CGFloat, name: String) -> SKNode {
        let container = SKNode()
        container.name = name
        container.position = CGPoint(x: frame.midX, y: y)

        let bg = SKShapeNode(rectOf: CGSize(width: 200, height: 36), cornerRadius: 8)
        bg.fillColor = theme.goldColor
        bg.strokeColor = .clear
        container.addChild(bg)

        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = text
        label.fontSize = 15
        label.fontColor = UIColor(hex: "#020617")
        label.verticalAlignmentMode = .center
        container.addChild(label)

        return container
    }

    func hideGameOver() {
        gameOverOverlay?.removeFromParent()
        gameOverOverlay = nil
    }

    func restartGame() {
        hideGameOver()
        score = 0
        lives = 3
        collectedGoldPositions = []
        gameState = .playing
        startLevel(currentLevel)
    }

    func goToMainMenu() {
        hideGameOver()
        hidePauseMenu()
        guard let view = self.view else { return }
        let menu = MainMenuScene(size: view.bounds.size)
        menu.scaleMode = .resizeFill
        view.presentScene(menu, transition: SKTransition.fade(withDuration: 0.4))
    }

    func goToCredits() {
        hideGameOver()
        hidePauseMenu()
        guard let view = self.view else { return }
        let credits = EndingCreditsScene(size: view.bounds.size)
        credits.scaleMode = .resizeFill
        credits.finalScore = score
        view.presentScene(credits, transition: SKTransition.fade(withDuration: 0.6))
    }

    // MARK: - Control Scheme UI Setup

    func setupControlUI() {
        // Remove any existing scheme UI
        joystickNode?.removeFromParent()
        dpadNode?.removeFromParent()
        dpadDigLeftNode?.removeFromParent()
        dpadDigRightNode?.removeFromParent()
        followGlowNode?.removeFromParent()
        followHintLabel?.removeFromParent()

        switch controlScheme {
        case .followFinger:  setupFollowFingerUI()
        case .dragAnywhere:  break  // no extra UI needed
        case .virtualJoystick: setupJoystickUI()
        case .dpad:          setupDPadUI()
        }

        // Refresh gesture recognizer for current scheme
        setupGestureRecognizers()

        // Refresh dig buttons for current scheme
        setupDigButtons()
    }

    // MARK: - Dig Buttons (optional for touch schemes)

    func setupDigButtons() {
        // Remove existing dig buttons
        uiLayer.childNode(withName: "dig_btn_left")?.removeFromParent()
        uiLayer.childNode(withName: "dig_btn_right")?.removeFromParent()

        // Only show if enabled AND not using D-Pad (D-Pad already has dig buttons)
        guard digButtonsEnabled else { return }
        guard controlScheme != .dpad else { return }

        let safeB = view?.safeAreaInsets.bottom ?? 0
        let btnW: CGFloat = 120
        let btnH: CGFloat = 52
        let btnY = safeB + 36

        let leftBtn = makeDigButton(text: "\u{25C0} DIG", name: "dig_btn_left",
                                     position: CGPoint(x: frame.midX - 70, y: btnY),
                                     size: CGSize(width: btnW, height: btnH))
        uiLayer.addChild(leftBtn)

        let rightBtn = makeDigButton(text: "DIG \u{25B6}", name: "dig_btn_right",
                                      position: CGPoint(x: frame.midX + 70, y: btnY),
                                      size: CGSize(width: btnW, height: btnH))
        uiLayer.addChild(rightBtn)
    }

    func makeDigButton(text: String, name: String, position: CGPoint, size: CGSize) -> SKNode {
        let container = SKNode()
        container.name = name
        container.position = position
        container.zPosition = 85

        let bg = SKShapeNode(rectOf: size, cornerRadius: 8)
        bg.fillColor = UIColor(hex: "#0f172a").withAlphaComponent(0.85)
        bg.strokeColor = UIColor(hex: "#ea580c")
        bg.lineWidth = 1.5
        bg.name = name
        container.addChild(bg)

        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = text
        label.fontSize = 14
        label.fontColor = UIColor(hex: "#fed7aa")
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.name = name
        container.addChild(label)

        return container
    }

    // MARK: - Follow Finger UI

    func setupFollowFingerUI() {
        // Glow ring will be shown when finger activates
        // "TAP ME" hint for first play
        if !UserDefaults.standard.bool(forKey: "pg_hint_follow_shown") {
            let hint = SKLabelNode(fontNamed: "Courier-Bold")
            hint.text = "TAP ME \u{2192}"
            hint.fontSize = 10
            hint.fontColor = UIColor(hex: "#2dd4bf").withAlphaComponent(0.7)
            hint.zPosition = 70
            hint.name = "follow_hint"
            addChild(hint)
            followHintLabel = hint
            followHintTimer = 0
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

    func updateFollowHintPosition() {
        guard let hint = followHintLabel else { return }
        let pos = gridToScreen(col: player.col, row: player.row)
        hint.position = CGPoint(x: pos.x + 30, y: pos.y + tileSize * 0.8)

        followHintTimer += 1
        if followHintTimer >= followHintDuration {
            hint.run(SKAction.sequence([
                SKAction.fadeOut(withDuration: 0.5),
                SKAction.removeFromParent()
            ]))
            followHintLabel = nil
            UserDefaults.standard.set(true, forKey: "pg_hint_follow_shown")
        }
    }

    // MARK: - Virtual Joystick UI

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
        joystickDir = .zero  // Clear IMMEDIATELY
        joystickBase?.alpha = 0
        joystickThumb?.alpha = 0
        joystickThumb?.position = .zero
        inputLeft = false; inputRight = false; inputUp = false; inputDown = false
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

    // MARK: - D-Pad UI

    func setupDPadUI() {
        let teal = UIColor(hex: "#2dd4bf")
        let darkBg = UIColor(hex: "#0f172a")
        let safeB = view?.safeAreaInsets.bottom ?? 0

        // D-Pad container — positioned higher to avoid overlap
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

        // Center dot
        let center = SKShapeNode(rectOf: CGSize(width: pad, height: pad), cornerRadius: 6)
        center.fillColor = darkBg
        center.strokeColor = teal.withAlphaComponent(0.3)
        center.lineWidth = 1
        container.addChild(center)

        addChild(container)
        dpadNode = container

        // Dig buttons — positioned on right side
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
        let halfPad = pad / 2 + 8  // Add 8pt padding for easier finger detection

        // Check each button area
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

    func updateDpadFromTouches() {
        dpadUp    = dpadTouches.values.contains(.up)
        dpadDown  = dpadTouches.values.contains(.down)
        dpadLeft  = dpadTouches.values.contains(.left)
        dpadRight = dpadTouches.values.contains(.right)
    }

    func highlightDPadButtonPressed(_ dir: TapZone, pressed: Bool) {
        guard let container = dpadNode else { return }
        let teal = UIColor(hex: "#2dd4bf")
        let darkBg = UIColor(hex: "#0f172a")
        let nameMap: [TapZone: String] = [.up: "dpad_up", .down: "dpad_down",
                                           .left: "dpad_left", .right: "dpad_right"]
        guard let name = nameMap[dir], let btn = container.childNode(withName: name) else { return }
        if let bg = btn.children.first as? SKShapeNode {
            bg.fillColor = pressed ? teal : darkBg
        }
        if let label = btn.children.last as? SKLabelNode {
            label.fontColor = pressed ? darkBg : teal
        }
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

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let location = touch.location(in: self)

            // --- UI Button Handling (all schemes) ---
            let touchedNodes = nodes(at: location)
            for node in touchedNodes {
                if node.name == "btn_pause" {
                    let tap = SKAction.sequence([
                        SKAction.scale(to: 0.9, duration: 0.05),
                        SKAction.scale(to: 1.0, duration: 0.1)
                    ])
                    pauseButtonNode?.run(tap)
                    HapticManager.shared.buttonTap()
                    togglePause()
                    return
                }
                if node.name == "btn_resume" || node.parent?.name == "btn_resume" {
                    resumeGame(); return
                }
                if node.name == "btn_quit" || node.parent?.name == "btn_quit" {
                    hidePauseMenu(); isPaused2 = false; goToMainMenu(); return
                }
                if node.name == "btn_pause_controls" || node.parent?.name == "btn_pause_controls" {
                    HapticManager.shared.buttonTap()
                    showPauseControlsPicker()
                    return
                }
                if node.name == "btn_pause_settings" || node.parent?.name == "btn_pause_settings" {
                    HapticManager.shared.buttonTap()
                    showSettingsFromPause()
                    return
                }
                if node.name == "btn_controls_back" || node.parent?.name == "btn_controls_back" {
                    HapticManager.shared.buttonTap()
                    hidePauseMenu()
                    showPauseMenu()
                    return
                }
                if node.name == "btn_settings_back" || node.parent?.name == "btn_settings_back" {
                    HapticManager.shared.buttonTap()
                    hidePauseMenu()
                    showPauseMenu()
                    return
                }
                // In-game settings toggles
                let tappedName = node.name ?? node.parent?.name ?? ""
                if tappedName == "ps_sound" {
                    let wasOn = !UserDefaults.standard.bool(forKey: "pg_sound_disabled")
                    UserDefaults.standard.set(wasOn, forKey: "pg_sound_disabled")
                    soundEnabled = !wasOn
                    SoundManager.shared.soundEnabled = !wasOn
                    HapticManager.shared.buttonTap()
                    showSettingsFromPause()
                    return
                }
                if tappedName == "ps_music" {
                    let wasOn = MusicManager.shared.isMusicEnabled
                    MusicManager.shared.setMusicEnabled(!wasOn)
                    HapticManager.shared.buttonTap()
                    showSettingsFromPause()
                    return
                }
                if tappedName.hasPrefix("ps_speed_") {
                    let speedStr = tappedName.replacingOccurrences(of: "ps_speed_", with: "")
                    if let spd = Int(speedStr) {
                        UserDefaults.standard.set(spd, forKey: "pg_speed")
                        applySpeedSetting(spd)
                        HapticManager.shared.buttonTap()
                        showSettingsFromPause()
                    }
                    return
                }
                if tappedName == "ps_ladder" {
                    let wasOn = UserDefaults.standard.object(forKey: "pg_ladder_assist_off") == nil ? true : !UserDefaults.standard.bool(forKey: "pg_ladder_assist_off")
                    UserDefaults.standard.set(wasOn, forKey: "pg_ladder_assist_off")
                    ladderAssistEnabled = !wasOn
                    HapticManager.shared.buttonTap()
                    showSettingsFromPause()
                    return
                }
                if tappedName == "ps_dig_buttons" {
                    let wasOn = UserDefaults.standard.bool(forKey: "pg_dig_buttons")
                    UserDefaults.standard.set(!wasOn, forKey: "pg_dig_buttons")
                    digButtonsEnabled = !wasOn
                    setupDigButtons()
                    HapticManager.shared.buttonTap()
                    showSettingsFromPause()
                    return
                }
                if tappedName.hasPrefix("pctrl_") {
                    let raw = tappedName.replacingOccurrences(of: "pctrl_", with: "")
                    if let scheme = ControlScheme(rawValue: raw) {
                        controlScheme = scheme
                        activeControlScheme = scheme
                        setupControlUI()
                        HapticManager.shared.buttonTap()
                        showPauseControlsPicker() // rebuild to show new selection
                    }
                    return
                }
                if node.name == "btn_play_again" || node.parent?.name == "btn_play_again" {
                    restartGame(); return
                }
                if node.name == "btn_main_menu" || node.parent?.name == "btn_main_menu" {
                    goToMainMenu(); return
                }
                if node.name == "btn_lc_continue" || node.parent?.name == "btn_lc_continue" {
                    hideLevelComplete()
                    if LeaderboardScene.qualifiesForLeaderboard(score: score, forLevel: lastCompletedLevelNum) {
                        showNameEntry()
                    } else { showLevelBanner() }
                    return
                }
                if node.name == "btn_lc_menu" || node.parent?.name == "btn_lc_menu" {
                    hideLevelComplete()
                    if LeaderboardScene.qualifiesForLeaderboard(score: score, forLevel: lastCompletedLevelNum) {
                        pendingMenuAfterName = true; showNameEntry()
                    } else { goToMainMenu() }
                    return
                }
                if node.name == "btn_lc_credits" || node.parent?.name == "btn_lc_credits" {
                    hideLevelComplete()
                    if LeaderboardScene.qualifiesForLeaderboard(score: score, forLevel: lastCompletedLevelNum) {
                        pendingCreditsAfterName = true; showNameEntry()
                    } else { goToCredits() }
                    return
                }
                let nodeName = node.name ?? node.parent?.name ?? ""
                if nodeName == "btn_confirm_yes" {
                    saveScoreWithInitials(PlayerProfileManager.shared.currentInitials)
                    HapticManager.shared.buttonTap(); return
                }
                if nodeName == "btn_confirm_different" {
                    showTextFieldEntry(); HapticManager.shared.buttonTap(); return
                }
                if nodeName == "profile_new" {
                    showTextFieldEntry(); HapticManager.shared.buttonTap(); return
                }
                if nodeName.hasPrefix("profile_") {
                    let initials = String(nodeName.dropFirst(8))
                    PlayerProfileManager.shared.currentInitials = initials
                    showInitialsConfirmation(initials: initials)
                    HapticManager.shared.buttonTap(); return
                }

                // D-Pad dig buttons (single tap, no double-tap)
                if controlScheme == .dpad {
                    if nodeName == "dpad_dig_left" {
                        tryDig(direction: -1); HapticManager.shared.buttonTap(); return
                    }
                    if nodeName == "dpad_dig_right" {
                        tryDig(direction: 1); HapticManager.shared.buttonTap(); return
                    }
                }

                // On-screen dig buttons (for touch schemes when enabled)
                if digButtonsEnabled && controlScheme != .dpad {
                    if nodeName == "dig_btn_left" {
                        tryDig(direction: -1); HapticManager.shared.buttonTap(); return
                    }
                    if nodeName == "dig_btn_right" {
                        tryDig(direction: 1); HapticManager.shared.buttonTap(); return
                    }
                }
            }

            // --- Only process movement in playing state ---
            guard gameState == .playing, !isPaused2 else { return }

            // --- Double-tap dig detection (all non-dpad schemes) ---
            if controlScheme != .dpad {
                let now = CACurrentMediaTime()
                let timeDiff = now - lastTapTime
                let locDiff = hypot(location.x - lastTapLocation.x,
                                     location.y - lastTapLocation.y)

                if timeDiff < doubleTapInterval && locDiff < doubleTapMaxDist {
                    // Double tap detected — dig
                    if controlScheme == .followFinger {
                        tryDig(direction: player.facing)
                    } else {
                        if location.x < frame.width / 2 {
                            tryDig(direction: -1)
                        } else {
                            tryDig(direction: 1)
                        }
                    }
                    lastTapTime = 0
                    return
                }
                lastTapTime = now
                lastTapLocation = location
            }

            // --- Scheme-specific touchesBegan ---
            switch controlScheme {
            case .followFinger:
                let playerPos = gridToScreen(col: player.col, row: player.row)
                let dist = hypot(location.x - playerPos.x, location.y - playerPos.y)
                if dist < 80 {
                    followActive = true
                    followStart = location
                    followTouch = touch
                    showPlayerGlow()
                    // Dismiss hint
                    if followHintLabel != nil {
                        followHintLabel?.removeFromParent()
                        followHintLabel = nil
                        UserDefaults.standard.set(true, forKey: "pg_hint_follow_shown")
                    }
                }

            case .dragAnywhere:
                break  // Pan gesture handles everything

            case .virtualJoystick:
                if location.y < frame.height * 0.65 && !joystickActive {
                    joystickBegan(at: location)
                    joystickTouch = touch
                }

            case .dpad:
                let dir = dpadZoneFromLocation(location)
                if dir != .none {
                    dpadTouches[touch] = dir
                    updateDpadFromTouches()
                    highlightDPadButtonPressed(dir, pressed: true)
                }
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isPaused2 else { return }
        for touch in touches {
            let location = touch.location(in: self)

            switch controlScheme {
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
                    } else {
                        followMoving = false
                    }
                    // Update glow position
                    followGlowNode?.position = gridToScreen(col: player.col, row: player.row)
                }

            case .dragAnywhere:
                break  // Pan gesture handles everything

            case .virtualJoystick:
                if touch === joystickTouch {
                    joystickMoved(to: location)
                }

            case .dpad:
                // Track finger sliding between buttons
                let newDir = dpadZoneFromLocation(location)
                let oldDir = dpadTouches[touch] ?? .none
                if newDir != oldDir {
                    if oldDir != .none {
                        highlightDPadButtonPressed(oldDir, pressed: false)
                    }
                    if newDir != .none {
                        dpadTouches[touch] = newDir
                        highlightDPadButtonPressed(newDir, pressed: true)
                    } else {
                        dpadTouches.removeValue(forKey: touch)
                    }
                    updateDpadFromTouches()
                }
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            switch controlScheme {
            case .followFinger:
                if touch === followTouch {
                    followActive = false; followMoving = false; followTouch = nil
                    hidePlayerGlow()
                    inputLeft = false; inputRight = false; inputUp = false; inputDown = false
                }

            case .dragAnywhere:
                // Pan gesture handles input clearing
                break

            case .virtualJoystick:
                if touch === joystickTouch {
                    joystickEnded(); joystickTouch = nil
                }

            case .dpad:
                // IMMEDIATELY clear this touch
                let oldDir = dpadTouches[touch] ?? .none
                dpadTouches.removeValue(forKey: touch)
                if oldDir != .none {
                    highlightDPadButtonPressed(oldDir, pressed: false)
                }
                updateDpadFromTouches()
            }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    // MARK: - Game State Enum
    enum GameState { case idle, playing, paused, transitioning, gameOver, levelComplete }
}
