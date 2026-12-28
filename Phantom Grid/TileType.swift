//
//  TileType.swift
//  PhantomGrid
//
//  Tile kinds and grid dimensions. Raw values match the digits used in LevelData.swift.
//

import Foundation

enum TileType: Int {
    case empty   = 0  // open air, player/enemy can be here
    case brick   = 1  // diggable brick
    case solid   = 2  // indestructible
    case ladder  = 3  // player/enemy can climb
    case bar     = 4  // player/enemy can hang and traverse horizontally
    case gold    = 5  // collectible gold orb
}

// Size of each grid cell, in points.
let TILE: CGFloat = 28.0

// Grid dimensions
let COLS: Int = 22
let ROWS: Int = 14
