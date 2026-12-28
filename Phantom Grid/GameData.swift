//
//  GameData.swift
//  PhantomGrid
//
//  Value types for the player, enemies and dug-hole timers.
//

import Foundation

// MARK: - Player
struct PlayerData {
    var col: Int = 10     // grid column
    var row: Int = 1      // grid row
    var facing: Int = 1   // 1 = right, -1 = left
    var frame: Int = 0    // animation frame (0-3)
    var walkTimer: Int = 0
    var fallTimer: Int = 0
    var dead: Bool = false
}

// MARK: - Enemy
// Each enemy needs a unique ID so we can find their SpriteKit node.
// A static counter generates IDs automatically.
struct EnemyData {
    static var nextID = 0

    var id: Int
    var col: Int
    var row: Int
    var facing: Int = 1
    var frame: Int = 0

    // Movement
    var walkTimer: Int = 0
    var walkSpeed: Int = 18
    var fallTimer: Int = 0
    var dir: Int = 1        // current patrol direction

    // AI state machine
    // An enemy is always in exactly one of these two states.
    enum Goal { case chase, patrol }
    var goal: Goal = .patrol
    var thinkTimer: Int = 0
    var thinkInterval: Int = 5

    // Stuck detection
    var stuckCounter: Int = 0
    var lastCol: Int = -1
    var lastRow: Int = -1
    var patrolCooldown: Int = 0

    // Ladder oscillation prevention
    var lastLadderCol: Int = -1
    var ladderVisitCount: Int = 0

    // Escape tracking
    var escapeAttempts: Int = 0

    // Hole state
    var inHole: Bool = false
    var carriesGold: Bool = false
    var savedGoldCol: Int = -1
    var savedGoldRow: Int = -1

    init(col: Int, row: Int) {
        self.id = EnemyData.nextID
        EnemyData.nextID += 1
        self.col = col
        self.row = row
    }
}

// MARK: - Hole Timer
// Tracks dug holes and how long until they refill.
struct HoleTimer {
    var col: Int
    var row: Int
    var timer: Int  // counts down to 0, then brick refills
}
