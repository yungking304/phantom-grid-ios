//
//  TileRenderer.swift
//  Phantom Grid
//
//  Shared tile rendering used by both GameScene and TutorialScene.
//  Ensures visual consistency across all scenes.
//

import SpriteKit

/// Creates an SKNode for the given tile type using the provided theme and size.
/// Both GameScene and TutorialScene call this so tiles look identical everywhere.
func makeTileNode(tile: TileType, theme: Theme, tileSize: CGFloat) -> SKNode {
    let size = CGSize(width: tileSize, height: tileSize)
    let t = theme

    switch tile {

    case .brick:
        let node = SKNode()
        let bg = SKSpriteNode(color: t.brickColor, size: size)
        node.addChild(bg)
        let topFace = SKSpriteNode(color: t.brickFaceColor,
                                   size: CGSize(width: tileSize - 2, height: tileSize * 0.45))
        topFace.position = CGPoint(x: 0, y: tileSize * 0.27 - tileSize * 0.5 + 1)
        node.addChild(topFace)
        let botFace = SKSpriteNode(color: t.brickFaceColor,
                                   size: CGSize(width: tileSize - 2, height: tileSize * 0.44))
        botFace.position = CGPoint(x: 0, y: -tileSize * 0.27 + tileSize * 0.5 - 1)
        node.addChild(botFace)
        let hMortar = SKSpriteNode(color: t.skyColor,
                                    size: CGSize(width: tileSize, height: max(1, tileSize * 0.04)))
        hMortar.zPosition = 1
        node.addChild(hMortar)
        let vMortar = SKSpriteNode(color: t.skyColor,
                                    size: CGSize(width: max(1, tileSize * 0.04), height: tileSize))
        vMortar.zPosition = 1
        node.addChild(vMortar)
        return node

    case .solid:
        return SKSpriteNode(color: t.brickColor, size: size)

    case .ladder:
        let node = SKNode()
        let railWidth: CGFloat = max(3, tileSize * 0.1)
        let rail1 = SKSpriteNode(color: t.ladderColor,
                                 size: CGSize(width: railWidth, height: tileSize))
        rail1.position = CGPoint(x: -tileSize / 2 + tileSize * 0.2, y: 0)
        let rail2 = SKSpriteNode(color: t.ladderColor,
                                 size: CGSize(width: railWidth, height: tileSize))
        rail2.position = CGPoint(x: tileSize / 2 - tileSize * 0.2, y: 0)
        node.addChild(rail1); node.addChild(rail2)
        let rungSpacing = max(7, tileSize * 0.25)
        let rungHeight: CGFloat = max(2, tileSize * 0.07)
        var ry: CGFloat = -tileSize / 2 + rungSpacing * 0.5
        while ry < tileSize / 2 {
            let rung = SKSpriteNode(color: t.ladderRungColor,
                                    size: CGSize(width: tileSize * 0.6, height: rungHeight))
            rung.position = CGPoint(x: 0, y: ry)
            node.addChild(rung)
            ry += rungSpacing
        }
        return node

    case .bar:
        return SKSpriteNode(color: t.barColor,
                            size: CGSize(width: tileSize, height: max(4, tileSize * 0.14)))

    case .gold:
        let pulse = SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 0.6),
            SKAction.scale(to: 0.95, duration: 0.6)
        ]))
        if t.goldIsCircle {
            let orb = SKShapeNode(circleOfRadius: tileSize * 0.28)
            orb.fillColor = t.goldColor
            orb.strokeColor = .clear
            let shine = SKShapeNode(circleOfRadius: tileSize * 0.28 * 0.3)
            shine.fillColor = t.goldShineColor
            shine.strokeColor = .clear
            shine.position = CGPoint(x: -tileSize * 0.09, y: tileSize * 0.09)
            orb.addChild(shine)
            orb.run(pulse)
            return orb
        } else {
            let node = SKNode()
            let crateSize = tileSize - 8
            let box = SKSpriteNode(color: t.goldColor,
                                   size: CGSize(width: crateSize, height: crateSize))
            node.addChild(box)
            let shine = SKSpriteNode(color: t.goldShineColor,
                                     size: CGSize(width: crateSize - 4, height: max(3, crateSize * 0.14)))
            shine.position = CGPoint(x: 0, y: crateSize * 0.3)
            node.addChild(shine)
            let hLine = SKSpriteNode(color: t.brickMortarColor,
                                      size: CGSize(width: crateSize, height: 1))
            node.addChild(hLine)
            let vLine = SKSpriteNode(color: t.brickMortarColor,
                                      size: CGSize(width: 1, height: crateSize))
            node.addChild(vLine)
            node.run(pulse)
            return node
        }

    default:
        return SKNode()
    }
}

/// Creates a player sprite node matching GameScene's pixel art style.
func makePlayerSprite(theme: Theme, tileSize: CGFloat) -> SKNode {
    let t = theme
    let s = tileSize * 0.85
    let node = SKNode()
    let head = SKSpriteNode(color: t.playerColor,
                            size: CGSize(width: s * 0.56, height: s * 0.3))
    head.position = CGPoint(x: 0, y: s * 0.18)
    let eye = SKSpriteNode(color: t.skyColor,
                            size: CGSize(width: s * 0.1, height: s * 0.1))
    eye.position = CGPoint(x: s * 0.15, y: s * 0.22)
    eye.name = "eye"
    let body = SKSpriteNode(color: t.playerColor,
                            size: CGSize(width: s * 0.64, height: s * 0.44))
    body.position = CGPoint(x: 0, y: -s * 0.05)
    let leg1 = SKSpriteNode(color: t.playerDarkColor,
                            size: CGSize(width: s * 0.26, height: s * 0.18))
    leg1.position = CGPoint(x: -s * 0.18, y: -s * 0.32)
    leg1.name = "leg1"
    let leg2 = SKSpriteNode(color: t.playerDarkColor,
                            size: CGSize(width: s * 0.26, height: s * 0.18))
    leg2.position = CGPoint(x: s * 0.18, y: -s * 0.32)
    leg2.name = "leg2"
    [head, eye, body, leg1, leg2].forEach { node.addChild($0) }
    return node
}

/// Creates an enemy sprite node matching GameScene's pixel art style.
func makeEnemySprite(theme: Theme, tileSize: CGFloat) -> SKNode {
    let t = theme
    let s = tileSize * 0.85
    let node = SKNode()
    let head = SKSpriteNode(color: t.enemyColor,
                            size: CGSize(width: s * 0.64, height: s * 0.3))
    head.position = CGPoint(x: 0, y: s * 0.18)
    let body = SKSpriteNode(color: t.enemyColor,
                            size: CGSize(width: s * 0.76, height: s * 0.44))
    body.position = CGPoint(x: 0, y: -s * 0.05)
    let eyeColor = t.goldColor
    let eye1 = SKSpriteNode(color: eyeColor, size: CGSize(width: s * 0.18, height: s * 0.12))
    eye1.position = CGPoint(x: -s * 0.22, y: s * 0.22)
    let eye2 = SKSpriteNode(color: eyeColor, size: CGSize(width: s * 0.18, height: s * 0.12))
    eye2.position = CGPoint(x: s * 0.22, y: s * 0.22)
    let leg1 = SKSpriteNode(color: t.enemyDarkColor,
                            size: CGSize(width: s * 0.3, height: s * 0.18))
    leg1.position = CGPoint(x: -s * 0.2, y: -s * 0.32)
    leg1.name = "eleg1"
    let leg2 = SKSpriteNode(color: t.enemyDarkColor,
                            size: CGSize(width: s * 0.3, height: s * 0.18))
    leg2.position = CGPoint(x: s * 0.2, y: -s * 0.32)
    leg2.name = "eleg2"
    [head, body, eye1, eye2, leg1, leg2].forEach { node.addChild($0) }
    return node
}
