//
//  PlayerProfileManager.swift
//  PhantomGrid
//
//  Manages player initials and profiles for leaderboard entries.
//  Remembers who is playing so they never have to enter initials twice.
//

import Foundation

class PlayerProfileManager {
    static let shared = PlayerProfileManager()
    private init() {}

    private let key = "pg_player_initials"
    private let profilesKey = "pg_saved_profiles"

    /// Currently active player initials (3 uppercase chars)
    var currentInitials: String {
        get { UserDefaults.standard.string(forKey: key) ?? "" }
        set {
            let cleaned = String(newValue.uppercased().prefix(3))
            UserDefaults.standard.set(cleaned, forKey: key)
        }
    }

    /// Whether we have initials saved already
    var hasInitials: Bool {
        let i = currentInitials
        return i.count == 3 && !i.isEmpty
    }

    /// All saved profiles (for multi-player switching)
    var savedProfiles: [String] {
        get { UserDefaults.standard.stringArray(forKey: profilesKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: profilesKey) }
    }

    func saveProfile(_ initials: String) {
        let upper = String(initials.uppercased().prefix(3))
        currentInitials = upper
        var profiles = savedProfiles
        if !profiles.contains(upper) {
            profiles.append(upper)
            savedProfiles = profiles
        }
    }

    func clearCurrent() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
