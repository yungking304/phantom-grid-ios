//
//  Theme.swift
//  PhantomGrid
//
//  Color palette used by the renderer.
//

import UIKit

// All the colors the renderer needs.
struct Theme {
    let name: String

    // Tile colors
    let skyColor: UIColor        // background — the "empty" space
    let brickColor: UIColor      // brick face (darker)
    let brickFaceColor: UIColor  // brick highlight (lighter top half)
    let brickMortarColor: UIColor // mortar lines between bricks

    let ladderColor: UIColor     // ladder rails
    let ladderRungColor: UIColor // ladder rungs (horizontal bars)
    let barColor: UIColor        // horizontal traverse bars

    let goldColor: UIColor       // collectible color
    let goldShineColor: UIColor  // collectible highlight/shine

    let playerColor: UIColor     // hero body
    let playerDarkColor: UIColor // hero legs / dark detail
    let enemyColor: UIColor      // enemy body
    let enemyDarkColor: UIColor  // enemy legs / dark detail
    let enemyHoleColor: UIColor  // enemy when trapped (peeking out of hole)

    let holeColor: UIColor       // color of an active dug hole
    let flashColor: UIColor      // teleport exit flash color

    // The collectible shape — always circular orbs
    let goldIsCircle: Bool
}

// MARK: - Theme definition

extension Theme {

    static let phantomGrid = Theme(
        name: "PHANTOM GRID",
        skyColor:          UIColor(hex: "#020617"),
        brickColor:        UIColor(hex: "#0f172a"),
        brickFaceColor:    UIColor(hex: "#1e293b"),
        brickMortarColor:  UIColor(hex: "#020617"),
        ladderColor:       UIColor(hex: "#2dd4bf"),
        ladderRungColor:   UIColor(hex: "#0d9488"),
        barColor:          UIColor(hex: "#1e3a5f"),
        goldColor:         UIColor(hex: "#fde68a"),
        goldShineColor:    UIColor(hex: "#ffffff"),
        playerColor:       UIColor(hex: "#ccfbf1"),
        playerDarkColor:   UIColor(hex: "#0d9488"),
        enemyColor:        UIColor(hex: "#7c3aed"),
        enemyDarkColor:    UIColor(hex: "#4c1d95"),
        enemyHoleColor:    UIColor(hex: "#6d28d9"),
        holeColor:         UIColor(hex: "#000010"),
        flashColor:        UIColor(hex: "#ffffff"),
        goldIsCircle:      true
    )

    // All themes array — currently only Phantom Grid
    static let all: [Theme] = [.phantomGrid]
}

// MARK: - UIColor hex initializer
// Creates a color from a hex string like "#2dd4bf".

extension UIColor {
    convenience init(hex: String) {
        // Strip the # character if present
        let hex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let int = UInt64(hex, radix: 16) ?? 0  // parse hex string to number
        let r = CGFloat((int >> 16) & 0xFF) / 255  // extract red component
        let g = CGFloat((int >> 8)  & 0xFF) / 255  // extract green component
        let b = CGFloat(int         & 0xFF) / 255  // extract blue component
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
