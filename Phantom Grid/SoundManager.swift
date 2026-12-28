//
//  SoundManager.swift
//  PhantomGrid
//
//  Synthesized audio for game events using AVAudioEngine.
//  Generates tones programmatically — no asset files needed.
//
//  Uses a fixed pool of player nodes to avoid attaching/detaching
//  nodes from the audio engine graph at runtime (which causes crashes).
//

import AVFoundation

class SoundManager {
    
    static let shared = SoundManager()
    
    private var engine: AVAudioEngine?
    private let sampleRate: Double = 44100.0
    private let format: AVAudioFormat
    
    // Fixed pool of player nodes — avoids attach/detach crashes
    private let poolSize = 6
    private var playerNodes: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    
    // Serial queue to protect audio graph mutations
    private let audioQueue = DispatchQueue(label: "com.phantomgrid.audio")
    
    var soundEnabled: Bool = true
    private var isSetUp = false
    
    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
    }
    
    /// Call this after the audio session has been configured
    func setUp() {
        audioQueue.sync {
            guard !isSetUp else { return }
            
            let eng = AVAudioEngine()
            
            // Create a fixed pool of player nodes, all pre-attached
            for _ in 0..<poolSize {
                let node = AVAudioPlayerNode()
                eng.attach(node)
                eng.connect(node, to: eng.mainMixerNode, format: format)
                playerNodes.append(node)
            }
            
            do {
                try eng.start()
                engine = eng
                isSetUp = true
            } catch {
                print("SoundManager: failed to start audio engine: \(error)")
            }
        }
    }
    
    // MARK: - Waveform Types
    enum Waveform {
        case sine
        case sawtooth
        case square
    }
    
    // MARK: - Tone Generation
    
    /// Generate a PCM buffer containing a single tone
    private func generateTone(frequency: Double, duration: Double, waveform: Waveform, volume: Float = 0.25) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard frameCount > 0 else { return nil }
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        guard let floatData = buffer.floatChannelData?[0] else { return nil }
        
        let twoPi = 2.0 * Double.pi
        let fadeFrames = max(1, min(Int(0.005 * sampleRate), Int(frameCount) / 4))
        
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let phase = frequency * t
            let sample: Double
            
            switch waveform {
            case .sine:
                sample = sin(twoPi * phase)
            case .sawtooth:
                sample = 2.0 * (phase - floor(phase + 0.5))
            case .square:
                sample = sin(twoPi * phase) >= 0 ? 1.0 : -1.0
            }
            
            // Apply fade envelope to avoid clicks
            let envelope: Double
            if i < fadeFrames {
                envelope = Double(i) / Double(fadeFrames)
            } else if i > Int(frameCount) - fadeFrames {
                envelope = Double(Int(frameCount) - i) / Double(fadeFrames)
            } else {
                envelope = 1.0
            }
            
            floatData[i] = Float(sample * envelope * Double(volume))
        }
        
        return buffer
    }
    
    /// Concatenate multiple tone specs into a single buffer
    private func generateCombinedBuffer(_ tones: [(frequency: Double, duration: Double, waveform: Waveform, volume: Float)]) -> AVAudioPCMBuffer? {
        let totalDuration = tones.reduce(0.0) { $0 + $1.duration }
        let totalFrames = AVAudioFrameCount(totalDuration * sampleRate)
        guard totalFrames > 0 else { return nil }
        guard let combined = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames) else { return nil }
        combined.frameLength = totalFrames
        
        guard let outData = combined.floatChannelData?[0] else { return nil }
        
        var offset = 0
        for tone in tones {
            guard let toneBuffer = generateTone(frequency: tone.frequency, duration: tone.duration, waveform: tone.waveform, volume: tone.volume) else { continue }
            guard let toneData = toneBuffer.floatChannelData?[0] else { continue }
            let count = Int(toneBuffer.frameLength)
            for i in 0..<count {
                if offset + i < Int(totalFrames) {
                    outData[offset + i] = toneData[i]
                }
            }
            offset += count
        }
        
        return combined
    }
    
    /// Play a sequence of tones using the next available player from the pool
    private func playToneSequence(_ tones: [(frequency: Double, duration: Double, waveform: Waveform, volume: Float)]) {
        guard soundEnabled, isSetUp else { return }
        guard let engine = engine, engine.isRunning else { return }
        
        // Generate a single combined buffer (avoids scheduling multiple buffers)
        guard let buffer = generateCombinedBuffer(tones) else { return }
        
        audioQueue.async { [weak self] in
            guard let self = self else { return }
            
            // Round-robin through the pool
            let player = self.playerNodes[self.nextPlayerIndex]
            self.nextPlayerIndex = (self.nextPlayerIndex + 1) % self.poolSize
            
            // Stop any currently playing sound on this node and schedule new one
            player.stop()
            player.scheduleBuffer(buffer, completionHandler: nil)
            player.play()
        }
    }
    
    // MARK: - Game Sound Effects
    
    /// Bright ascending two-tone chime when collecting gold
    func playCollect() {
        playToneSequence([
            (frequency: 880, duration: 0.08, waveform: .sine, volume: 0.2),
            (frequency: 1320, duration: 0.08, waveform: .sine, volume: 0.2)
        ])
    }
    
    /// Low crunch thud when digging a brick
    func playDig() {
        playToneSequence([
            (frequency: 120, duration: 0.12, waveform: .sawtooth, volume: 0.2),
            (frequency: 80, duration: 0.10, waveform: .sawtooth, volume: 0.15)
        ])
    }
    
    /// Descending blip when enemy falls in a hole
    func playTrap() {
        playToneSequence([
            (frequency: 200, duration: 0.06, waveform: .square, volume: 0.15),
            (frequency: 150, duration: 0.06, waveform: .square, volume: 0.12)
        ])
    }
    
    /// Three-note falling buzz on player death
    func playDeath() {
        playToneSequence([
            (frequency: 440, duration: 0.15, waveform: .sawtooth, volume: 0.2),
            (frequency: 220, duration: 0.20, waveform: .sawtooth, volume: 0.2),
            (frequency: 110, duration: 0.30, waveform: .sawtooth, volume: 0.18)
        ])
    }
    
    /// Rising power screech for level complete teleport
    func playTeleport() {
        var tones: [(frequency: Double, duration: Double, waveform: Waveform, volume: Float)] = []
        let startFreq = 200.0
        let endFreq = 1400.0
        for i in 0..<7 {
            let freq = startFreq + (endFreq - startFreq) * Double(i) / 6.0
            tones.append((frequency: freq, duration: 0.08, waveform: .sawtooth, volume: 0.18))
        }
        tones.append((frequency: 2000, duration: 0.30, waveform: .sine, volume: 0.2))
        playToneSequence(tones)
    }
    
    /// Three-note ascending fanfare for level up
    func playLevelUp() {
        playToneSequence([
            (frequency: 523, duration: 0.20, waveform: .sine, volume: 0.2),
            (frequency: 784, duration: 0.20, waveform: .sine, volume: 0.2),
            (frequency: 1047, duration: 0.20, waveform: .sine, volume: 0.22)
        ])
    }
}
