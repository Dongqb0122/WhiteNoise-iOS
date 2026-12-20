import Foundation
import SwiftUI

struct SavedMix: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var emoji: String
    var sounds: [MixItem]
    var createdAt = Date()

    var soundNames: String {
        sounds.compactMap { SoundCatalog.sound(id: $0.id)?.name }.joined(separator: " · ")
    }
}

@MainActor
final class MixStore: ObservableObject {
    @Published var mixes: [SavedMix] = [] { didSet { save() } }
    @Published var favorites: Set<String> = [] { didSet { save() } }

    static let emojis = ["🌧️", "🌊", "🔥", "🌲", "☕️", "🌙", "😴", "🧘", "📚", "💻", "🏕️", "❄️", "🐦", "🎧", "🌸", "⛈️", "🚂", "🏙️"]

    static let presets: [SavedMix] = [
        SavedMix(name: "雨夜安眠", emoji: "🌧️", sounds: [.init(id: "rain/light-rain", volume: 0.7), .init(id: "rain/rain-on-window", volume: 0.5), .init(id: "rain/thunder", volume: 0.25)]),
        SavedMix(name: "林间篝火", emoji: "🔥", sounds: [.init(id: "nature/campfire", volume: 0.7), .init(id: "animals/crickets", volume: 0.35), .init(id: "nature/wind-in-trees", volume: 0.3), .init(id: "animals/owl", volume: 0.2)]),
        SavedMix(name: "海边日落", emoji: "🌊", sounds: [.init(id: "nature/waves", volume: 0.75), .init(id: "animals/seagulls", volume: 0.25), .init(id: "nature/wind", volume: 0.2)]),
        SavedMix(name: "雨天咖啡馆", emoji: "☕️", sounds: [.init(id: "places/cafe", volume: 0.6), .init(id: "rain/light-rain", volume: 0.45), .init(id: "things/vinyl-effect", volume: 0.25)]),
        SavedMix(name: "深度专注", emoji: "💻", sounds: [.init(id: "noise/brown-noise", volume: 0.45), .init(id: "binaural/binaural-beta", volume: 0.3), .init(id: "things/keyboard", volume: 0.2)]),
        SavedMix(name: "图书馆自习", emoji: "📚", sounds: [.init(id: "places/library", volume: 0.6), .init(id: "things/paper", volume: 0.25), .init(id: "things/clock", volume: 0.15)]),
        SavedMix(name: "森林清晨", emoji: "🌲", sounds: [.init(id: "animals/birds", volume: 0.6), .init(id: "nature/river", volume: 0.45), .init(id: "animals/woodpecker", volume: 0.15)]),
        SavedMix(name: "帐篷听雨", emoji: "🏕️", sounds: [.init(id: "rain/rain-on-tent", volume: 0.7), .init(id: "nature/howling-wind", volume: 0.2), .init(id: "rain/thunder", volume: 0.2)]),
        SavedMix(name: "冥想禅修", emoji: "🧘", sounds: [.init(id: "things/singing-bowl", volume: 0.45), .init(id: "binaural/binaural-theta", volume: 0.3), .init(id: "things/wind-chimes", volume: 0.25), .init(id: "nature/droplets", volume: 0.25)]),
        SavedMix(name: "夜行列车", emoji: "🚂", sounds: [.init(id: "transport/inside-a-train", volume: 0.65), .init(id: "rain/rain-on-window", volume: 0.35)]),
        SavedMix(name: "婴儿安睡", emoji: "😴", sounds: [.init(id: "noise/white-noise", volume: 0.5), .init(id: "things/ceiling-fan", volume: 0.3), .init(id: "animals/cat-purring", volume: 0.2)]),
        SavedMix(name: "雪夜小屋", emoji: "❄️", sounds: [.init(id: "nature/campfire", volume: 0.55), .init(id: "nature/howling-wind", volume: 0.4), .init(id: "things/clock", volume: 0.15)]),
    ]

    init() { load() }

    // MARK: Mixes
    @discardableResult
    func saveCurrent(name: String, emoji: String, items: [MixItem]) -> SavedMix {
        let mix = SavedMix(name: name, emoji: emoji, sounds: items)
        mixes.insert(mix, at: 0)
        return mix
    }

    func update(_ mix: SavedMix) {
        if let i = mixes.firstIndex(where: { $0.id == mix.id }) { mixes[i] = mix }
    }

    func delete(_ mix: SavedMix) { mixes.removeAll { $0.id == mix.id } }
    func delete(at offsets: IndexSet) { mixes.remove(atOffsets: offsets) }
    func move(from: IndexSet, to: Int) { mixes.move(fromOffsets: from, toOffset: to) }
    func isSaved(_ mix: SavedMix) -> Bool { mixes.contains { $0.id == mix.id } }

    // MARK: Favorites
    func isFavorite(_ id: String) -> Bool { favorites.contains(id) }
    func toggleFavorite(_ id: String) {
        if favorites.contains(id) { favorites.remove(id) } else { favorites.insert(id) }
    }

    // MARK: Share codes
    private struct ShareMix: Codable { var n: String; var e: String; var s: [MixItem] }

    func shareCode(for mix: SavedMix) -> String {
        let payload = ShareMix(n: mix.name, e: mix.emoji, s: mix.sounds)
        let data = (try? JSONEncoder().encode(payload)) ?? Data()
        return "WN1:" + data.base64EncodedString()
    }

    func importMix(from text: String) -> SavedMix? {
        guard let range = text.range(of: "WN1:") else { return nil }
        let code = text[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        let b64 = String(code.prefix { !$0.isWhitespace })
        guard let data = Data(base64Encoded: b64),
              let p = try? JSONDecoder().decode(ShareMix.self, from: data) else { return nil }
        let valid = p.s.filter { SoundCatalog.sound(id: $0.id) != nil }
        guard !valid.isEmpty else { return nil }
        let mix = SavedMix(name: p.n, emoji: p.e, sounds: valid)
        mixes.insert(mix, at: 0)
        return mix
    }

    // MARK: Persistence
    private var loading = false
    private func save() {
        guard !loading else { return }
        let d = UserDefaults.standard
        if let data = try? JSONEncoder().encode(mixes) { d.set(data, forKey: "savedMixes") }
        d.set(Array(favorites), forKey: "favorites")
    }

    private func load() {
        loading = true
        defer { loading = false }
        let d = UserDefaults.standard
        if let data = d.data(forKey: "savedMixes"), let m = try? JSONDecoder().decode([SavedMix].self, from: data) {
            mixes = m
        }
        favorites = Set(d.stringArray(forKey: "favorites") ?? [])
    }
}
