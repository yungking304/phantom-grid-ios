# The Phantom Grid for iOS

The Phantom Grid is a grid-based arcade game for iPhone, built with Swift and SpriteKit. Collect every gold orb, dig holes to trap the phantoms chasing you, and clear all 15 levels.

**[Download on the App Store](https://apps.apple.com/app/the-phantom-grid/id6785081612)** · **[Play the web version](https://jaamihasan.com/game.html)**

| Menu | Digging a trap | Level 7 |
|---|---|---|
| ![Main menu](docs/menu.jpg) | ![Phantoms near freshly dug holes](docs/dig.jpg) | ![Level 7 with ladders, bars and four phantoms](docs/level-7.jpg) |

## What's in the game

- 15 levels, each a 22×14 tile map
- Up to six phantoms per level, getting faster as you progress
- Four control schemes: follow finger, drag anywhere, virtual joystick and D-pad
- An interactive tutorial with a control tryout
- A local leaderboard for each level, with player initials
- Synthesized sound effects and haptic feedback

## How it works

**Game loop.** `GameScene.update` adds elapsed time to an accumulator and advances the game in fixed ticks. It runs at most two ticks per frame, so a slow frame can't cause a burst of movement.

**Levels.** Each level in `LevelData.swift` is 14 strings of 22 digits, and each digit is a tile type. `parseLevel` turns them into a grid, so adding a level means adding text.

**Phantom AI.** Each phantom switches between chasing and patrolling. It is more likely to chase when the player is close. Phantoms that get stuck try to turn around, drop or climb, and are moved to a new spot as a last resort. A separate check stops them from going up and down the same ladder forever.

**Digging.** Dug bricks refill on a timer that gets shorter on later levels. A phantom that falls in is trapped.

**Sound.** `SoundManager` generates tones in code with `AVAudioEngine`. It reuses a fixed pool of player nodes because attaching and detaching nodes during play caused crashes.

**Art.** The player, phantoms and tiles are drawn in code from a shared color theme. The app icon and splash screen are the only image files the game uses.

## Where to look

| File | What it does |
|---|---|
| `GameScene.swift` | Game loop, player movement, digging, phantom AI, HUD and input |
| `LevelData.swift` | Level maps and parser |
| `GameData.swift`, `TileType.swift` | Data types for the player, phantoms, holes and tiles |
| `TileRenderer.swift`, `Theme.swift` | Drawing code and colors |
| `TutorialScene.swift`, `ObjectiveSlidesScene.swift` | Interactive tutorial and objective slides |
| `ControlScheme.swift` | Control options and the saved choice |
| `SoundManager.swift`, `MusicManager.swift`, `HapticManager.swift` | Audio and haptics |

## Run it

1. Open `Phantom Grid.xcodeproj` in Xcode 26 or later.
2. Choose an iPhone simulator and run.

To run on your own iPhone, choose your development team under Signing & Capabilities and change the bundle identifier. The game supports iOS 16.6 and later.

The background music isn't included in this repository, so this build plays sound effects only.

## What I'd improve next

- Split `GameScene.swift` into separate input, AI and HUD files. It currently holds most of the game.
- Add unit tests for the level parser, movement rules and phantom AI.

## License

Copyright © 2026 Jaami Hasan. All rights reserved. You're welcome to read the code, but please don't reuse or redistribute it without permission.
