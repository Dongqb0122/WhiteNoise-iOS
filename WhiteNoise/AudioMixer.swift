import AVFoundation
import MediaPlayer
import SwiftUI
import UIKit

struct MixItem: Codable, Hashable {
    var id: String
    var volume: Float
}

@MainActor
final class AudioMixer: ObservableObject {
    static let shared = AudioMixer()

    @Published private(set) var volumes: [String: Float] = [:]
    @Published private(set) var order: [String] = []
    @Published private(set) var isPlaying = false
    @Published var masterVolume: Float = 0.8 {
        didSet { applyAll(); UserDefaults.standard.set(masterVolume, forKey: "masterVolume") }
    }
    @Published private(set) var currentMixID: UUID?
    @Published private(set) var currentMixName: String?

    /// Controlled by the sleep timer for fade-out.
    var sleepFade: Float = 1 { didSet { applyAll() } }
    /// Optional timer info displayed on the lock screen.
    var timerInfo: (total: TimeInterval, elapsed: TimeInterval)? { didSet { updateNowPlaying() } }

    private var players: [String: AVAudioPlayer] = [:]
    private var pauseToken = 0
    private let fadeIn: TimeInterval = 1.5

    private init() {
        if let v = UserDefaults.standard.object(forKey: "masterVolume") as? Float { masterVolume = v }
        configureSession()
        setupRemoteCommands()
        observeInterruptions()
        restoreLastSession()
    }

    // MARK: - Queries
    var activeSounds: [Sound] { order.compactMap { SoundCatalog.sound(id: $0) } }
    var hasSounds: Bool { !order.isEmpty }
    var currentItems: [MixItem] { order.map { MixItem(id: $0, volume: volumes[$0] ?? 0.5) } }
    func isActive(_ id: String) -> Bool { volumes[id] != nil }
    func volume(for id: String) -> Float { volumes[id] ?? 0.5 }

    var displayTitle: String {
        if let n = currentMixName { return n }
        if order.isEmpty { return "未选择声音" }
        let names = activeSounds.prefix(3).map(\.name).joined(separator: " · ")
        return order.count > 3 ? names + " 等" : names
    }

    // MARK: - Editing
    func toggle(_ sound: Sound) {
        if isActive(sound.id) {
            remove(sound.id)
        } else {
            add(sound.id, volume: 0.5)
            if !isPlaying { play() }
        }
        markCustom()
    }

    func add(_ id: String, volume: Float) {
        guard volumes[id] == nil, let player = makePlayer(id) else { return }
        volumes[id] = volume
        order.append(id)
        players[id] = player
        if isPlaying {
            player.volume = 0
            player.play()
            player.setVolume(effective(id), fadeDuration: fadeIn)
        }
        persist()
        updateNowPlaying()
    }

    func remove(_ id: String) {
        if let p = players[id] {
            p.setVolume(0, fadeDuration: 0.4)
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 450_000_000)
                p.stop()
            }
        }
        players[id] = nil
        volumes[id] = nil
        order.removeAll { $0 == id }
        if order.isEmpty {
            isPlaying = false
            currentMixID = nil
            currentMixName = nil
        }
        persist()
        updateNowPlaying()
    }

    func setVolume(_ v: Float, for id: String) {
        guard volumes[id] != nil else { return }
        volumes[id] = v
        if isPlaying { players[id]?.volume = effective(id) }
        persist()
    }

    func clearAll() {
        players.values.forEach { $0.stop() }
        players.removeAll()
        volumes.removeAll()
        order.removeAll()
        isPlaying = false
        currentMixID = nil
        currentMixName = nil
        persist()
        updateNowPlaying()
    }

    func load(_ mix: SavedMix, autoplay: Bool = true) {
        clearAll()
        for item in mix.sounds { add(item.id, volume: item.volume) }
        currentMixID = mix.id
        currentMixName = mix.name
        if autoplay { play() }
        updateNowPlaying()
    }

    func markAs(_ mix: SavedMix) {
        currentMixID = mix.id
        currentMixName = mix.name
        updateNowPlaying()
    }

    func markCustom() {
        currentMixID = nil
        currentMixName = nil
    }

    func randomMix() {
        let pool = SoundCatalog.allSounds.filter { $0.categoryID != "binaural" }
        let count = Int.random(in: 2...4)
        clearAll()
        for s in pool.shuffled().prefix(count) {
            add(s.id, volume: Float.random(in: 0.3...0.8))
        }
        currentMixName = "随机混音"
        play()
        updateNowPlaying()
    }

    // MARK: - Transport
    func play() {
        guard hasSounds else { return }
        pauseToken += 1
        activateSession()
        let start = (players.values.first?.deviceCurrentTime ?? 0) + 0.05
        for (id, p) in players {
            if !p.isPlaying {
                p.volume = 0
                p.play(atTime: start)
            }
            p.setVolume(effective(id), fadeDuration: fadeIn)
        }
        isPlaying = true
        updateNowPlaying()
    }

    func pause(fade: Bool = true) {
        guard isPlaying else { return }
        isPlaying = false
        pauseToken += 1
        let token = pauseToken
        let ps = Array(players.values)
        if fade {
            ps.forEach { $0.setVolume(0, fadeDuration: 0.6) }
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 650_000_000)
                guard let self, self.pauseToken == token, !self.isPlaying else { return }
                ps.forEach { $0.pause() }
            }
        } else {
            ps.forEach { $0.pause() }
        }
        updateNowPlaying()
    }

    func togglePlayback() { isPlaying ? pause() : play() }

    // MARK: - Internals
    private func effective(_ id: String) -> Float {
        (volumes[id] ?? 0) * masterVolume * sleepFade
    }

    private func applyAll() {
        guard isPlaying else { return }
        for (id, p) in players { p.volume = effective(id) }
    }

    private func makePlayer(_ id: String) -> AVAudioPlayer? {
        guard let sound = SoundCatalog.sound(id: id), let url = SoundCatalog.url(for: sound) else { return nil }
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
        p.numberOfLoops = -1
        p.volume = 0
        p.prepareToPlay()
        return p
    }

    func configureSession() {
        let mix = UserDefaults.standard.bool(forKey: "mixWithOthers")
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: mix ? [.mixWithOthers] : [])
    }

    private func activateSession() {
        configureSession()
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func observeInterruptions() {
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { note in
            guard let info = note.userInfo,
                  let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            var shouldResume = false
            if let optRaw = info[AVAudioSessionInterruptionOptionKey] as? UInt {
                shouldResume = AVAudioSession.InterruptionOptions(rawValue: optRaw).contains(.shouldResume)
            }
            Task { @MainActor in
                let mixer = AudioMixer.shared
                switch type {
                case .began:
                    if mixer.isPlaying {
                        mixer.wasInterrupted = true
                        mixer.pause(fade: false)
                    }
                case .ended:
                    if mixer.wasInterrupted && shouldResume { mixer.play() }
                    mixer.wasInterrupted = false
                @unknown default: break
                }
            }
        }
    }
    private var wasInterrupted = false

    private func setupRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { _ in
            Task { @MainActor in AudioMixer.shared.play() }
            return .success
        }
        c.pauseCommand.addTarget { _ in
            Task { @MainActor in AudioMixer.shared.pause() }
            return .success
        }
        c.togglePlayPauseCommand.addTarget { _ in
            Task { @MainActor in AudioMixer.shared.togglePlayback() }
            return .success
        }
        c.nextTrackCommand.isEnabled = false
        c.previousTrackCommand.isEnabled = false
    }

    func updateNowPlaying() {
        guard hasSounds else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: displayTitle,
            MPMediaItemPropertyArtist: "白噪音 · \(order.count) 种声音叠加",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if let t = timerInfo {
            info[MPMediaItemPropertyPlaybackDuration] = t.total
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = t.elapsed
        }
        if let img = UIImage(named: "Artwork") {
            info[MPMediaItemPropertyArtwork] = Self.makeArtwork(img)
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    nonisolated private static func makeArtwork(_ img: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: img.size) { _ in img }
    }

    // MARK: - Persistence
    private struct LastSession: Codable { var items: [MixItem] }

    private func persist() {
        if let data = try? JSONEncoder().encode(LastSession(items: currentItems)) {
            UserDefaults.standard.set(data, forKey: "lastSession")
        }
    }

    private func restoreLastSession() {
        let restore = UserDefaults.standard.object(forKey: "restoreLast") as? Bool ?? true
        guard restore,
              let data = UserDefaults.standard.data(forKey: "lastSession"),
              let s = try? JSONDecoder().decode(LastSession.self, from: data) else { return }
        for item in s.items { add(item.id, volume: item.volume) }
    }
}
