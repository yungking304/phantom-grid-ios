//
//  ControlScheme.swift
//  Phantom Grid
//
//  Defines the available control schemes and persists the
//  player's choice via UserDefaults.
//

import Foundation

enum ControlScheme: String, CaseIterable {
    case followFinger    = "follow_finger"
    case dragAnywhere    = "drag_anywhere"
    case virtualJoystick = "virtual_joystick"
    case dpad            = "dpad"

    var displayName: String {
        switch self {
        case .followFinger:    return "FOLLOW FINGER"
        case .dragAnywhere:    return "DRAG ANYWHERE"
        case .virtualJoystick: return "JOYSTICK"
        case .dpad:            return "D-PAD"
        }
    }

    var subtitle: String {
        switch self {
        case .followFinger:
            return "Tap character then drag to move"
        case .dragAnywhere:
            return "Press anywhere and drag"
        case .virtualJoystick:
            return "Floating joystick where you press"
        case .dpad:
            return "Fixed direction buttons"
        }
    }

    var isRecommended: Bool {
        return self == .virtualJoystick
    }

    /// Whether this is a touch-based scheme (vs D-Pad)
    var isTouchScheme: Bool {
        return self != .dpad
    }

    /// Touch-only schemes (excludes D-Pad)
    static var touchSchemes: [ControlScheme] {
        return allCases.filter { $0.isTouchScheme }
    }
}

// MARK: - Global Accessor

var activeControlScheme: ControlScheme {
    get {
        let raw = UserDefaults.standard.string(forKey: "pg_controls")
            ?? ControlScheme.dragAnywhere.rawValue
        return ControlScheme(rawValue: raw) ?? .dragAnywhere
    }
    set {
        UserDefaults.standard.set(newValue.rawValue, forKey: "pg_controls")
    }
}
