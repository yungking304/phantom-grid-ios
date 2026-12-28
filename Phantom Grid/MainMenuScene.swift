//
//  MainMenuScene.swift
//  PhantomGrid
//
//  Main menu — title screen with theme selector, play, level select,
//  leaderboard, and settings with tabbed panel (GAME / AUDIO / DEV).
//

import SpriteKit
import UIKit

class MainMenuScene: SKScene {

    var theme: Theme = .phantomGrid
    var settingsOverlay: SKNode?
    var activeSettingsTab: String = "GAME"
    var devUnlocked: Bool = false

    // MARK: - Scene Setup

    override func didMove(to view: SKView) {
        loadTheme()
        backgroundColor = theme.skyColor
        buildMenu()
        drawBackgroundGrid()
        HapticManager.shared.prepare()
        MusicManager.shared.playMenu()
    }

    func loadTheme() {
        theme = .phantomGrid
    }

    // MARK: - Background Grid

    func drawBackgroundGrid() {
        let gridNode = SKNode()
        gridNode.zPosition = -1
        gridNode.alpha = 0.08

        let cols = 22
        let rows = 14
        let tileW = frame.width / CGFloat(cols)
        let tileH = frame.height / CGFloat(rows)

        for c in 0...cols {
            let x = CGFloat(c) * tileW
            let line = SKSpriteNode(color: theme.ladderColor,
                                     size: CGSize(width: 1, height: frame.height))
            line.anchorPoint = CGPoint(x: 0, y: 0)
            line.position = CGPoint(x: x, y: 0)
            gridNode.addChild(line)
        }
        for r in 0...rows {
            let y = CGFloat(r) * tileH
            let line = SKSpriteNode(color: theme.ladderColor,
                                     size: CGSize(width: frame.width, height: 1))
            line.anchorPoint = CGPoint(x: 0, y: 0)
            line.position = CGPoint(x: 0, y: y)
            gridNode.addChild(line)
        }
        addChild(gridNode)
    }

    // MARK: - Menu Layout

    func buildMenu() {
        removeAllChildren()
        loadTheme()
        backgroundColor = theme.skyColor
        drawBackgroundGrid()

        let centerX = frame.midX

        // Calculate total content height for vertical centering
        let buttonWidth: CGFloat = 240
        let buttonHeight: CGFloat = 44
        let buttonSpacing: CGFloat = 14
        let titleFontSize: CGFloat = 36
        let titleToButtons: CGFloat = 60
        let buttonCount: CGFloat = 5
        let totalContentHeight = titleFontSize + titleToButtons
            + buttonCount * buttonHeight + (buttonCount - 1) * buttonSpacing

        // Center the content block vertically in the screen
        let titleY = frame.midY + totalContentHeight / 2 - titleFontSize / 2

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "PHANTOM GRID"
        title.fontSize = titleFontSize
        title.fontColor = theme.ladderColor
        title.position = CGPoint(x: centerX, y: titleY)
        title.horizontalAlignmentMode = .center
        addChild(title)

        // Menu buttons
        var buttonY = titleY - titleToButtons

        let buttons: [(String, String)] = [
            ("PLAY", "btn_play"),
            ("LEVEL SELECT", "btn_levelselect"),
            ("LEADERBOARD", "btn_leaderboard"),
            ("HOW TO PLAY", "btn_tutorial"),
            ("SETTINGS", "btn_settings"),
        ]

        for (text, name) in buttons {
            let btn = makeMenuButton(text: text, width: buttonWidth, height: buttonHeight, name: name)
            btn.position = CGPoint(x: centerX, y: buttonY)
            addChild(btn)
            buttonY -= buttonHeight + buttonSpacing
        }

        // High score
        let hs = UserDefaults.standard.integer(forKey: "pg_hs")
        if hs > 0 {
            let hsLabel = SKLabelNode(fontNamed: "Courier-Bold")
            hsLabel.text = "HIGH SCORE: \(hs)"
            hsLabel.fontSize = 12
            hsLabel.fontColor = theme.goldColor.withAlphaComponent(0.6)
            hsLabel.position = CGPoint(x: centerX, y: buttonY - 10)
            addChild(hsLabel)
        }

        // Bottom credit
        let credit = SKLabelNode(fontNamed: "Courier-Bold")
        credit.text = "jaamihasan.com"
        credit.fontSize = 10
        credit.fontColor = theme.goldColor.withAlphaComponent(0.3)
        credit.position = CGPoint(x: centerX, y: 30)
        addChild(credit)
    }

    // MARK: - UI Builders

    func makeMenuButton(text: String, width: CGFloat, height: CGFloat, name: String) -> SKNode {
        let container = SKNode()
        container.name = name

        let bg = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 10)
        bg.fillColor = theme.ladderColor
        bg.strokeColor = .clear
        container.addChild(bg)

        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = text
        label.fontSize = 16
        label.fontColor = UIColor(hex: "#020617")
        label.verticalAlignmentMode = .center
        container.addChild(label)

        return container
    }

    // MARK: - Settings Overlay (Tabbed)

    func showSettings() {
        activeSettingsTab = "GAME"
        buildSettingsOverlay()
    }

    func buildSettingsOverlay() {
        settingsOverlay?.removeFromParent()

        let overlay = SKNode()
        overlay.name = "settings_overlay"
        overlay.zPosition = 200

        let dimBG = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.7), size: frame.size)
        dimBG.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(dimBG)

        let panelW: CGFloat = 280
        let panelH: CGFloat = 600
        let panel = SKShapeNode(rectOf: CGSize(width: panelW, height: panelH), cornerRadius: 12)
        panel.fillColor = UIColor(hex: "#0f172a")
        panel.strokeColor = theme.goldColor
        panel.lineWidth = 2
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        overlay.addChild(panel)

        let tealColor = UIColor(hex: "#2dd4bf")
        let darkColor = UIColor(hex: "#1e293b")
        let mutedColor = UIColor(hex: "#64748b")

        // Title
        let title = SKLabelNode(fontNamed: "Courier-Bold")
        title.text = "SETTINGS"
        title.fontSize = 20
        title.fontColor = theme.goldColor
        title.position = CGPoint(x: frame.midX, y: frame.midY + panelH / 2 - 30)
        overlay.addChild(title)

        // Tab buttons
        let tabs = ["GAME", "AUDIO", "DEV"]
        let tabW: CGFloat = 75
        let tabH: CGFloat = 28
        let tabGap: CGFloat = 6
        let totalTabsW = CGFloat(tabs.count) * tabW + CGFloat(tabs.count - 1) * tabGap
        let tabStartX = frame.midX - totalTabsW / 2 + tabW / 2
        let tabY = frame.midY + panelH / 2 - 62

        for (i, tabName) in tabs.enumerated() {
            let isActive = tabName == activeSettingsTab
            let tabBtn = SKNode()
            tabBtn.name = "tab_\(tabName)"
            tabBtn.position = CGPoint(x: tabStartX + CGFloat(i) * (tabW + tabGap), y: tabY)

            let tabBg = SKShapeNode(rectOf: CGSize(width: tabW, height: tabH), cornerRadius: 6)
            tabBg.fillColor = isActive ? tealColor : darkColor
            tabBg.strokeColor = .clear
            tabBtn.addChild(tabBg)

            let tabLabel = SKLabelNode(fontNamed: "Courier-Bold")
            tabLabel.text = tabName
            tabLabel.fontSize = 10
            tabLabel.fontColor = isActive ? UIColor(hex: "#020617") : mutedColor
            tabLabel.verticalAlignmentMode = .center
            tabBtn.addChild(tabLabel)

            overlay.addChild(tabBtn)
        }

        // Tab content container
        let contentNode = SKNode()
        contentNode.name = "tab_content"
        contentNode.alpha = 0
        overlay.addChild(contentNode)

        // Content area top Y
        let contentTop = tabY - 28

        switch activeSettingsTab {
        case "GAME":
            buildGameTab(content: contentNode, topY: contentTop)
        case "AUDIO":
            buildAudioTab(content: contentNode, topY: contentTop)
        case "DEV":
            buildDevTab(content: contentNode, topY: contentTop)
        default:
            break
        }

        // Fade in content
        contentNode.run(SKAction.fadeAlpha(to: 1.0, duration: 0.2))

        // Close button
        let closeBtn = SKNode()
        closeBtn.name = "btn_settings_close"
        closeBtn.position = CGPoint(x: frame.midX, y: frame.midY - panelH / 2 + 30)

        let closeBg = SKShapeNode(rectOf: CGSize(width: 160, height: 36), cornerRadius: 8)
        closeBg.fillColor = theme.goldColor
        closeBg.strokeColor = .clear
        closeBtn.addChild(closeBg)

        let closeLabel = SKLabelNode(fontNamed: "Courier-Bold")
        closeLabel.text = "CLOSE"
        closeLabel.fontSize = 14
        closeLabel.fontColor = UIColor(hex: "#020617")
        closeLabel.verticalAlignmentMode = .center
        closeBtn.addChild(closeLabel)

        overlay.addChild(closeBtn)

        // Version label
        let versionLabel = SKLabelNode(fontNamed: "Courier")
        versionLabel.text = "v1.0"
        versionLabel.fontSize = 9
        versionLabel.fontColor = UIColor(hex: "#334155")
        versionLabel.position = CGPoint(x: frame.midX, y: frame.midY - panelH / 2 + 8)
        overlay.addChild(versionLabel)

        addChild(overlay)
        settingsOverlay = overlay
    }

    // MARK: - GAME Tab

    func buildGameTab(content: SKNode, topY: CGFloat) {
        let tealColor = UIColor(hex: "#2dd4bf")
        let darkColor = UIColor(hex: "#1e293b")
        let rowW: CGFloat = 240
        let rowH: CGFloat = 36

        // CONTROLS section header
        let controlsHeader = SKLabelNode(fontNamed: "Courier-Bold")
        controlsHeader.text = "CONTROLS"
        controlsHeader.fontSize = 10
        controlsHeader.fontColor = tealColor
        controlsHeader.position = CGPoint(x: frame.midX, y: topY)
        content.addChild(controlsHeader)

        // 5 control scheme rows
        let current = activeControlScheme
        var rowY = topY - 28

        for scheme in ControlScheme.allCases {
            let isActive = scheme == current
            let row = SKNode()
            row.name = "ctrl_\(scheme.rawValue)"
            row.position = CGPoint(x: frame.midX, y: rowY)

            // Row background
            let bg = SKShapeNode(rectOf: CGSize(width: rowW, height: rowH), cornerRadius: 6)
            bg.fillColor = isActive ? darkColor.withAlphaComponent(0.8) : darkColor.withAlphaComponent(0.3)
            bg.strokeColor = isActive ? tealColor : .clear
            bg.lineWidth = isActive ? 1.5 : 0
            bg.name = "ctrl_\(scheme.rawValue)"
            row.addChild(bg)

            // Radio dot
            let dot = SKLabelNode(fontNamed: "Courier-Bold")
            dot.text = isActive ? "\u{25CF}" : "\u{25CB}"
            dot.fontSize = 12
            dot.fontColor = isActive ? tealColor : UIColor(hex: "#64748b")
            dot.verticalAlignmentMode = .center
            dot.position = CGPoint(x: -rowW / 2 + 16, y: 2)
            dot.name = "ctrl_\(scheme.rawValue)"
            row.addChild(dot)

            // Name
            let nameLabel = SKLabelNode(fontNamed: "Courier-Bold")
            nameLabel.text = scheme.displayName
            nameLabel.fontSize = 10
            nameLabel.fontColor = isActive ? tealColor : .white
            nameLabel.verticalAlignmentMode = .center
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -rowW / 2 + 30, y: 4)
            nameLabel.name = "ctrl_\(scheme.rawValue)"
            row.addChild(nameLabel)

            // Subtitle
            let subLabel = SKLabelNode(fontNamed: "Courier")
            subLabel.text = scheme.subtitle
            subLabel.fontSize = 7
            subLabel.fontColor = UIColor(hex: "#64748b")
            subLabel.verticalAlignmentMode = .center
            subLabel.horizontalAlignmentMode = .left
            subLabel.position = CGPoint(x: -rowW / 2 + 30, y: -8)
            subLabel.name = "ctrl_\(scheme.rawValue)"
            row.addChild(subLabel)

            // Recommended badge
            if scheme.isRecommended {
                let star = SKLabelNode(fontNamed: "Courier-Bold")
                star.text = "\u{2605}"
                star.fontSize = 10
                star.fontColor = theme.goldColor
                star.verticalAlignmentMode = .center
                star.position = CGPoint(x: rowW / 2 - 16, y: 0)
                star.name = "ctrl_\(scheme.rawValue)"
                row.addChild(star)
            }

            content.addChild(row)
            rowY -= rowH + 4
        }

        // Replay tutorial link
        let replayLabel = SKLabelNode(fontNamed: "Courier")
        replayLabel.text = "\u{21BA} Replay controls tutorial"
        replayLabel.fontSize = 8
        replayLabel.fontColor = tealColor.withAlphaComponent(0.5)
        replayLabel.position = CGPoint(x: frame.midX, y: rowY - 4)
        replayLabel.name = "btn_replay_tutorial"
        content.addChild(replayLabel)

        // SPEED section
        let speedY = rowY - 32

        let speedLabel = SKLabelNode(fontNamed: "Courier-Bold")
        speedLabel.text = "SPEED"
        speedLabel.fontSize = 12
        speedLabel.fontColor = theme.goldColor.withAlphaComponent(0.7)
        speedLabel.position = CGPoint(x: frame.midX, y: speedY)
        content.addChild(speedLabel)

        let currentSpeed = UserDefaults.standard.integer(forKey: "pg_speed")
        let speed = currentSpeed == 0 ? 3 : currentSpeed
        let speedNames = ["", "SLOW", "EASY", "NORMAL", "FAST", "INSANE"]
        let speedBtnW: CGFloat = 40
        let speedButtons: CGFloat = 5
        let totalSpeedW = speedButtons * speedBtnW + (speedButtons - 1) * 4
        let speedStartX = frame.midX - totalSpeedW / 2 + speedBtnW / 2

        for i in 1...5 {
            let btn = SKNode()
            btn.name = "speed_\(i)"
            btn.position = CGPoint(x: speedStartX + CGFloat(i - 1) * (speedBtnW + 4), y: speedY - 30)

            let bg = SKShapeNode(rectOf: CGSize(width: speedBtnW, height: 28), cornerRadius: 6)
            bg.fillColor = i == speed ? theme.ladderColor : darkColor
            bg.strokeColor = .clear
            btn.addChild(bg)

            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = "\(i)"
            label.fontSize = 12
            label.fontColor = i == speed ? UIColor(hex: "#020617") : theme.goldColor
            label.verticalAlignmentMode = .center
            btn.addChild(label)

            content.addChild(btn)
        }

        let speedNameLabel = SKLabelNode(fontNamed: "Courier-Bold")
        speedNameLabel.text = speedNames[speed]
        speedNameLabel.fontSize = 10
        speedNameLabel.fontColor = theme.goldColor.withAlphaComponent(0.5)
        speedNameLabel.position = CGPoint(x: frame.midX, y: speedY - 55)
        speedNameLabel.name = "speed_name_label"
        content.addChild(speedNameLabel)

        // Ladder assist toggle
        let ladderAssistY = speedY - 85
        let ladderAssistOn = UserDefaults.standard.object(forKey: "pg_ladder_assist_off") == nil ? true : !UserDefaults.standard.bool(forKey: "pg_ladder_assist_off")
        let ladderBtn = SKNode()
        ladderBtn.name = "btn_ladder_assist"
        ladderBtn.position = CGPoint(x: frame.midX, y: ladderAssistY)

        let ladderBg = SKShapeNode(rectOf: CGSize(width: 240, height: 32), cornerRadius: 8)
        ladderBg.fillColor = darkColor
        ladderBg.strokeColor = .clear
        ladderBtn.addChild(ladderBg)

        let ladderLabel = SKLabelNode(fontNamed: "Courier-Bold")
        ladderLabel.text = ladderAssistOn ? "LADDER ASSIST: ON" : "LADDER ASSIST: OFF"
        ladderLabel.fontSize = 11
        ladderLabel.fontColor = ladderAssistOn ? tealColor : UIColor(hex: "#64748b")
        ladderLabel.verticalAlignmentMode = .center
        ladderLabel.name = "btn_ladder_assist"
        ladderBtn.addChild(ladderLabel)

        content.addChild(ladderBtn)

        // Dig buttons toggle (same setting as the pause menu's DIG BUTTONS row)
        let digButtonsY = ladderAssistY - 40
        let digButtonsOn = UserDefaults.standard.bool(forKey: "pg_dig_buttons")
        let digBtn = SKNode()
        digBtn.name = "btn_dig_buttons"
        digBtn.position = CGPoint(x: frame.midX, y: digButtonsY)

        let digBg = SKShapeNode(rectOf: CGSize(width: 240, height: 32), cornerRadius: 8)
        digBg.fillColor = darkColor
        digBg.strokeColor = .clear
        digBtn.addChild(digBg)

        let digLabel = SKLabelNode(fontNamed: "Courier-Bold")
        digLabel.text = digButtonsOn ? "DIG BUTTONS: ON" : "DIG BUTTONS: OFF"
        digLabel.fontSize = 11
        digLabel.fontColor = digButtonsOn ? tealColor : UIColor(hex: "#64748b")
        digLabel.verticalAlignmentMode = .center
        digLabel.name = "btn_dig_buttons"
        digBtn.addChild(digLabel)

        content.addChild(digBtn)

        // Change player button
        let changeBtn = SKNode()
        changeBtn.name = "btn_change_player"
        changeBtn.position = CGPoint(x: frame.midX, y: digButtonsY - 40)

        let changeBg = SKShapeNode(rectOf: CGSize(width: 200, height: 32), cornerRadius: 8)
        changeBg.fillColor = darkColor
        changeBg.strokeColor = .clear
        changeBtn.addChild(changeBg)

        let changeLabel = SKLabelNode(fontNamed: "Courier-Bold")
        changeLabel.text = "CHANGE PLAYER"
        changeLabel.fontSize = 12
        changeLabel.fontColor = theme.ladderColor
        changeLabel.verticalAlignmentMode = .center
        changeBtn.addChild(changeLabel)

        content.addChild(changeBtn)
    }

    // MARK: - AUDIO Tab

    func buildAudioTab(content: SKNode, topY: CGFloat) {
        // Sound toggle
        let soundEnabled = !UserDefaults.standard.bool(forKey: "pg_sound_disabled")
        let soundBtn = SKNode()
        soundBtn.name = "btn_sound_toggle"
        soundBtn.position = CGPoint(x: frame.midX, y: topY - 20)

        let soundBg = SKShapeNode(rectOf: CGSize(width: 220, height: 36), cornerRadius: 8)
        soundBg.fillColor = UIColor(hex: "#1e293b")
        soundBg.strokeColor = .clear
        soundBtn.addChild(soundBg)

        let soundLabel = SKLabelNode(fontNamed: "Courier-Bold")
        soundLabel.text = soundEnabled ? "SOUND EFFECTS: ON" : "SOUND EFFECTS: OFF"
        soundLabel.fontSize = 12
        soundLabel.fontColor = soundEnabled ? theme.ladderColor : theme.goldColor.withAlphaComponent(0.4)
        soundLabel.verticalAlignmentMode = .center
        soundBtn.addChild(soundLabel)

        content.addChild(soundBtn)

        // Music toggle
        let musicEnabled = MusicManager.shared.isMusicEnabled
        let musicBtn = SKNode()
        musicBtn.name = "btn_music_toggle"
        musicBtn.position = CGPoint(x: frame.midX, y: topY - 70)

        let musicBg = SKShapeNode(rectOf: CGSize(width: 220, height: 36), cornerRadius: 8)
        musicBg.fillColor = UIColor(hex: "#1e293b")
        musicBg.strokeColor = .clear
        musicBtn.addChild(musicBg)

        let musicLabel = SKLabelNode(fontNamed: "Courier-Bold")
        musicLabel.text = musicEnabled ? "MUSIC: ON" : "MUSIC: OFF"
        musicLabel.fontSize = 12
        musicLabel.fontColor = musicEnabled ? theme.ladderColor : theme.goldColor.withAlphaComponent(0.4)
        musicLabel.verticalAlignmentMode = .center
        musicBtn.addChild(musicLabel)

        content.addChild(musicBtn)
    }

    // MARK: - DEV Tab

    func buildDevTab(content: SKNode, topY: CGFloat) {
        let tealColor = UIColor(hex: "#2dd4bf")
        let coralColor = UIColor(hex: "#f87171")

        // Header
        let header = SKLabelNode(fontNamed: "Courier-Bold")
        header.text = "DEV MODE"
        header.fontSize = 14
        header.fontColor = tealColor
        header.position = CGPoint(x: frame.midX, y: topY)
        content.addChild(header)

        // UNLOCK ALL LEVELS button
        let unlockBtn = SKNode()
        unlockBtn.name = "btn_dev_unlock"
        unlockBtn.position = CGPoint(x: frame.midX, y: topY - 38)

        let unlockBg = SKShapeNode(rectOf: CGSize(width: 220, height: 32), cornerRadius: 8)
        unlockBg.fillColor = .clear
        unlockBg.strokeColor = tealColor
        unlockBg.lineWidth = 1.5
        unlockBtn.addChild(unlockBg)

        let unlockLabel = SKLabelNode(fontNamed: "Courier-Bold")
        unlockLabel.text = "UNLOCK ALL LEVELS"
        unlockLabel.fontSize = 11
        unlockLabel.fontColor = tealColor
        unlockLabel.verticalAlignmentMode = .center
        unlockBtn.addChild(unlockLabel)

        content.addChild(unlockBtn)

        // RESET ALL PROGRESS button
        let resetBtn = SKNode()
        resetBtn.name = "btn_dev_reset"
        resetBtn.position = CGPoint(x: frame.midX, y: topY - 78)

        let resetBg = SKShapeNode(rectOf: CGSize(width: 220, height: 32), cornerRadius: 8)
        resetBg.fillColor = .clear
        resetBg.strokeColor = coralColor
        resetBg.lineWidth = 1.5
        resetBtn.addChild(resetBg)

        let resetLabel = SKLabelNode(fontNamed: "Courier-Bold")
        resetLabel.text = "RESET ALL PROGRESS"
        resetLabel.fontSize = 11
        resetLabel.fontColor = coralColor
        resetLabel.verticalAlignmentMode = .center
        resetBtn.addChild(resetLabel)

        content.addChild(resetBtn)

        // JUMP TO LEVEL section
        let jumpHeader = SKLabelNode(fontNamed: "Courier-Bold")
        jumpHeader.text = "JUMP TO LEVEL"
        jumpHeader.fontSize = 10
        jumpHeader.fontColor = theme.goldColor.withAlphaComponent(0.6)
        jumpHeader.position = CGPoint(x: frame.midX, y: topY - 112)
        content.addChild(jumpHeader)

        // Level buttons in 3 rows of 5
        let btnSize: CGFloat = 34
        let btnGap: CGFloat = 4
        let totalRowW = 5 * btnSize + 4 * btnGap
        let rowStartX = frame.midX - totalRowW / 2 + btnSize / 2

        for level in 1...15 {
            let row = (level - 1) / 5
            let col = (level - 1) % 5
            let x = rowStartX + CGFloat(col) * (btnSize + btnGap)
            let y = topY - 138 - CGFloat(row) * (btnSize + btnGap)

            let lvlBtn = SKNode()
            lvlBtn.name = "dev_level_\(level)"
            lvlBtn.position = CGPoint(x: x, y: y)

            let lvlBg = SKShapeNode(rectOf: CGSize(width: btnSize, height: btnSize), cornerRadius: 6)
            lvlBg.fillColor = UIColor(hex: "#1e293b")
            lvlBg.strokeColor = tealColor.withAlphaComponent(0.5)
            lvlBg.lineWidth = 1
            lvlBtn.addChild(lvlBg)

            let lvlLabel = SKLabelNode(fontNamed: "Courier-Bold")
            lvlLabel.text = "\(level)"
            lvlLabel.fontSize = 12
            lvlLabel.fontColor = .white
            lvlLabel.verticalAlignmentMode = .center
            lvlBtn.addChild(lvlLabel)

            content.addChild(lvlBtn)
        }

        // SHOW FPS toggle
        let showsFPS = UserDefaults.standard.object(forKey: "pg_show_fps") != nil
            ? UserDefaults.standard.bool(forKey: "pg_show_fps")
            : false
        let fpsBtn = SKNode()
        fpsBtn.name = "btn_dev_fps"
        fpsBtn.position = CGPoint(x: frame.midX, y: topY - 260)

        let fpsBg = SKShapeNode(rectOf: CGSize(width: 220, height: 28), cornerRadius: 6)
        fpsBg.fillColor = UIColor(hex: "#1e293b")
        fpsBg.strokeColor = .clear
        fpsBtn.addChild(fpsBg)

        let fpsLabel = SKLabelNode(fontNamed: "Courier-Bold")
        fpsLabel.text = showsFPS ? "SHOW FPS: ON" : "SHOW FPS: OFF"
        fpsLabel.fontSize = 10
        fpsLabel.fontColor = showsFPS ? tealColor : UIColor(hex: "#64748b")
        fpsLabel.verticalAlignmentMode = .center
        fpsBtn.addChild(fpsLabel)

        content.addChild(fpsBtn)

        // VIEW END CREDITS button
        let creditsBtn = SKNode()
        creditsBtn.name = "btn_dev_credits"
        creditsBtn.position = CGPoint(x: frame.midX, y: topY - 296)

        let creditsBg = SKShapeNode(rectOf: CGSize(width: 220, height: 32), cornerRadius: 8)
        creditsBg.fillColor = UIColor(hex: "#1e293b")
        creditsBg.strokeColor = tealColor
        creditsBg.lineWidth = 1.5
        creditsBtn.addChild(creditsBg)

        let creditsLabel = SKLabelNode(fontNamed: "Courier-Bold")
        creditsLabel.text = "VIEW END CREDITS"
        creditsLabel.fontSize = 11
        creditsLabel.fontColor = tealColor
        creditsLabel.verticalAlignmentMode = .center
        creditsBtn.addChild(creditsLabel)

        content.addChild(creditsBtn)
    }

    func hideSettings() {
        settingsOverlay?.removeFromParent()
        settingsOverlay = nil
    }

    // MARK: - Touch Handling

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let touchedNodes = nodes(at: location)

        for node in touchedNodes {
            let name = node.name ?? node.parent?.name ?? ""

            // Settings overlay buttons
            if settingsOverlay != nil {
                if name == "btn_settings_close" {
                    HapticManager.shared.buttonTap()
                    hideSettings()
                    return
                }

                // Tab switching
                if name == "tab_GAME" || name == "tab_AUDIO" || name == "tab_DEV" {
                    let tabName = name.replacingOccurrences(of: "tab_", with: "")
                    if tabName != activeSettingsTab {
                        HapticManager.shared.buttonTap()
                        if tabName == "DEV" && !devUnlocked {
                            promptDevCode()
                            return
                        }
                        activeSettingsTab = tabName
                        buildSettingsOverlay()
                    }
                    return
                }

                // GAME tab controls
                if name.hasPrefix("speed_") && name != "speed_name_label" {
                    if let speedVal = Int(name.replacingOccurrences(of: "speed_", with: "")) {
                        UserDefaults.standard.set(speedVal, forKey: "pg_speed")
                        HapticManager.shared.buttonTap()
                        buildSettingsOverlay()
                    }
                    return
                }
                if name == "btn_change_player" {
                    PlayerProfileManager.shared.clearCurrent()
                    HapticManager.shared.buttonTap()
                    hideSettings()
                    return
                }
                if name == "btn_ladder_assist" {
                    let wasOn = UserDefaults.standard.object(forKey: "pg_ladder_assist_off") == nil ? true : !UserDefaults.standard.bool(forKey: "pg_ladder_assist_off")
                    UserDefaults.standard.set(wasOn, forKey: "pg_ladder_assist_off")
                    HapticManager.shared.buttonTap()
                    buildSettingsOverlay()
                    return
                }

                if name == "btn_dig_buttons" {
                    let wasOn = UserDefaults.standard.bool(forKey: "pg_dig_buttons")
                    UserDefaults.standard.set(!wasOn, forKey: "pg_dig_buttons")
                    HapticManager.shared.buttonTap()
                    buildSettingsOverlay()
                    return
                }

                // Control scheme rows
                if name.hasPrefix("ctrl_") {
                    let raw = name.replacingOccurrences(of: "ctrl_", with: "")
                    if let scheme = ControlScheme(rawValue: raw) {
                        activeControlScheme = scheme
                        HapticManager.shared.buttonTap()
                        buildSettingsOverlay()
                        showDevConfirmation("\u{2713} \(scheme.displayName)")
                    }
                    return
                }

                // Replay controls tutorial
                if name == "btn_replay_tutorial" {
                    HapticManager.shared.buttonTap()
                    hideSettings()
                    UserDefaults.standard.set(false, forKey: "pg_tutorial_seen")
                    goToTutorial()
                    return
                }

                // AUDIO tab controls
                if name == "btn_sound_toggle" {
                    let wasEnabled = !UserDefaults.standard.bool(forKey: "pg_sound_disabled")
                    UserDefaults.standard.set(wasEnabled, forKey: "pg_sound_disabled")
                    SoundManager.shared.soundEnabled = !wasEnabled
                    HapticManager.shared.buttonTap()
                    buildSettingsOverlay()
                    return
                }
                if name == "btn_music_toggle" {
                    let wasEnabled = MusicManager.shared.isMusicEnabled
                    MusicManager.shared.setMusicEnabled(!wasEnabled)
                    if !wasEnabled {
                        MusicManager.shared.playMenu()
                    }
                    HapticManager.shared.buttonTap()
                    buildSettingsOverlay()
                    return
                }

                // DEV tab controls
                if name == "btn_dev_unlock" {
                    HapticManager.shared.buttonTap()
                    UserDefaults.standard.set(15, forKey: "pg_unlocked")
                    showDevConfirmation("✓ All 15 levels unlocked")
                    return
                }
                if name == "btn_dev_reset" {
                    HapticManager.shared.buttonTap()
                    showResetConfirmation()
                    return
                }
                if name.hasPrefix("dev_level_") {
                    let levelStr = name.replacingOccurrences(of: "dev_level_", with: "")
                    if let level = Int(levelStr), level >= 1, level <= 15 {
                        HapticManager.shared.buttonTap()
                        hideSettings()
                        startGame(fromLevel: level - 1)
                    }
                    return
                }
                if name == "btn_dev_credits" {
                    HapticManager.shared.buttonTap()
                    showCreditsFromDev()
                    return
                }
                if name == "btn_dev_fps" {
                    HapticManager.shared.buttonTap()
                    let current = UserDefaults.standard.object(forKey: "pg_show_fps") != nil
                        ? UserDefaults.standard.bool(forKey: "pg_show_fps")
                        : false
                    let newState = !current
                    UserDefaults.standard.set(newState, forKey: "pg_show_fps")
                    if let skView = self.view {
                        skView.showsFPS = newState
                        skView.showsNodeCount = newState
                    }
                    buildSettingsOverlay()
                    return
                }

                return // consume touch while settings is open
            }

            // Menu buttons
            if name == "btn_play" {
                HapticManager.shared.buttonTap()
                startGame(fromLevel: 0)
                return
            }
            if name == "btn_levelselect" {
                HapticManager.shared.buttonTap()
                goToLevelSelect()
                return
            }
            if name == "btn_leaderboard" {
                HapticManager.shared.buttonTap()
                goToLeaderboard()
                return
            }
            if name == "btn_tutorial" {
                HapticManager.shared.buttonTap()
                goToTutorial()
                return
            }
            if name == "btn_settings" {
                HapticManager.shared.buttonTap()
                showSettings()
                return
            }
        }
    }

    // MARK: - Navigation

    func startGame(fromLevel level: Int) {
        guard let view = self.view else { return }
        let game = GameScene(size: view.bounds.size)
        game.scaleMode = .resizeFill
        game.currentLevel = level
        view.presentScene(game, transition: SKTransition.fade(withDuration: 0.4))
    }

    func goToLevelSelect() {
        guard let view = self.view else { return }
        let scene = LevelSelectScene(size: view.bounds.size)
        scene.scaleMode = .resizeFill
        view.presentScene(scene, transition: SKTransition.fade(withDuration: 0.4))
    }

    func goToLeaderboard() {
        guard let view = self.view else { return }
        let scene = LeaderboardScene(size: view.bounds.size)
        scene.scaleMode = .resizeFill
        view.presentScene(scene, transition: SKTransition.fade(withDuration: 0.4))
    }

    func goToTutorial() {
        guard let view = self.view else { return }
        // Reset objectives flag so slides replay after tutorial
        UserDefaults.standard.set(false, forKey: "pg_objectives_seen")
        let scene = TutorialScene(size: view.bounds.size)
        scene.scaleMode = .resizeFill
        scene.launchedFromMenu = true
        view.presentScene(scene, transition: SKTransition.fade(withDuration: 0.4))
    }

    // MARK: - Dev Helpers

    func showCreditsFromDev() {
        hideSettings()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self = self, let view = self.view else { return }
            let credits = EndingCreditsScene(size: view.bounds.size)
            credits.scaleMode = .resizeFill
            credits.returnToMenu = true
            view.presentScene(credits, transition: SKTransition.fade(withDuration: 0.5))
        }
    }

    func promptDevCode() {
        guard let vc = view?.window?.rootViewController else { return }
        let alert = UIAlertController(title: "ENTER CODE", message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.keyboardType = .numberPad
            tf.placeholder = "****"
            tf.isSecureTextEntry = true
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            let code = alert.textFields?.first?.text ?? ""
            if code == "2026" {
                self?.devUnlocked = true
                self?.activeSettingsTab = "DEV"
                self?.buildSettingsOverlay()
                HapticManager.shared.levelComplete()
            }
        })
        vc.present(alert, animated: true)
    }

    func showDevConfirmation(_ text: String) {
        let confirm = SKLabelNode(fontNamed: "Courier-Bold")
        confirm.text = text
        confirm.fontSize = 12
        confirm.fontColor = UIColor(hex: "#2dd4bf")
        confirm.position = CGPoint(x: frame.midX, y: frame.midY - 60)
        confirm.zPosition = 300
        confirm.name = "dev_confirm"
        // Remove any existing confirmation
        settingsOverlay?.childNode(withName: "dev_confirm")?.removeFromParent()
        settingsOverlay?.addChild(confirm)

        let fade = SKAction.sequence([
            SKAction.wait(forDuration: 2.0),
            SKAction.fadeOut(withDuration: 0.3),
            SKAction.removeFromParent()
        ])
        confirm.run(fade)
    }

    func showResetConfirmation() {
        guard let vc = view?.window?.rootViewController else { return }
        let alert = UIAlertController(
            title: "Reset Everything?",
            message: "Clears all scores, unlocks, and settings",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "RESET", style: .destructive) { [weak self] _ in
            self?.resetAllProgress()
            self?.showDevConfirmation("✓ All progress reset")
        })
        vc.present(alert, animated: true)
    }

    func resetAllProgress() {
        let defaults = UserDefaults.standard
        // Reset unlocked levels
        defaults.set(1, forKey: "pg_unlocked")
        // Reset high score
        defaults.set(0, forKey: "pg_hs")
        // Reset per-level bests
        for i in 1...15 {
            defaults.removeObject(forKey: "pg_best_L\(i)")
        }
        // Reset leaderboard
        for i in 1...15 {
            defaults.removeObject(forKey: "pg_leaderboard_L\(i)")
        }
        // Reset tutorial
        defaults.set(false, forKey: "pg_tutorial_seen")
        // Rebuild menu to reflect changes
        buildMenu()
    }
}
