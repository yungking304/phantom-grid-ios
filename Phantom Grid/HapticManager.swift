//
//  HapticManager.swift
//  PhantomGrid
//
//  Centralized haptic feedback using UIKit feedback generators.
//

import UIKit

class HapticManager {
    static let shared = HapticManager()
    private init() {}

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    func prepare() {
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
        notification.prepare()
    }

    func collectOrb() {
        lightImpact.impactOccurred(intensity: 0.6)
    }
    func dig() {
        mediumImpact.impactOccurred(intensity: 0.8)
    }
    func trapEnemy() {
        mediumImpact.impactOccurred(intensity: 1.0)
    }
    func playerDeath() {
        heavyImpact.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            self.heavyImpact.impactOccurred(intensity: 0.6)
        }
    }
    func levelComplete() {
        let delays = [0.0, 0.08, 0.16, 0.24, 0.32]
        let intensities: [CGFloat] = [0.3, 0.5, 0.6, 0.8, 1.0]
        for (i, delay) in delays.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self.lightImpact.impactOccurred(intensity: intensities[i])
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            self.heavyImpact.impactOccurred()
        }
    }
    func holeWarning() {
        lightImpact.impactOccurred(intensity: 0.3)
    }
    func buttonTap() {
        lightImpact.impactOccurred(intensity: 0.4)
    }
}
