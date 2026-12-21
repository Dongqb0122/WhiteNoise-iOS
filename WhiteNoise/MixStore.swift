import Foundation
import SwiftUI

struct MixIcon: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let color: Color
    let assetName: String?

    init(id: String, name: String, symbol: String, color: Color, assetName: String? = nil) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.color = color
        self.assetName = assetName
    }

    static func == (l: MixIcon, r: MixIcon) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    /// Bespoke 3D frosted glass icons generated with Nano Banana.
    static let glass3D: [MixIcon] = [
        MixIcon(id: "3d_rain", name: "立体雨云", symbol: "cloud.rain.fill", color: Color(red: 0.56, green: 0.74, blue: 0.90), assetName: "Mix3DRain"),
        MixIcon(id: "3d_campfire", name: "立体篝火", symbol: "flame.fill", color: Color(red: 0.89, green: 0.72, blue: 0.48), assetName: "Mix3DCampfire"),
        MixIcon(id: "3d_moon", name: "立体弦月", symbol: "moon.stars.fill", color: Color(red: 0.80, green: 0.84, blue: 0.92), assetName: "Mix3DMoon"),
    ]

    /// Unified frosted-glass vector icons replacing all emojis.
    static let symbols: [MixIcon] = [
        MixIcon(id: "rain", name: "雨声", symbol: "cloud.rain.fill", color: Color(red: 0.52, green: 0.73, blue: 0.90)),
        MixIcon(id: "waves", name: "海浪", symbol: "water.waves", color: Color(red: 0.46, green: 0.74, blue: 0.84)),
        MixIcon(id: "campfire", name: "篝火", symbol: "flame.fill", color: Color(red: 0.90, green: 0.68, blue: 0.44)),
        MixIcon(id: "forest", name: "森林", symbol: "tree.fill", color: Color(red: 0.50, green: 0.77, blue: 0.60)),
        MixIcon(id: "cafe", name: "咖啡", symbol: "cup.and.saucer.fill", color: Color(red: 0.84, green: 0.73, blue: 0.56)),
        MixIcon(id: "moon", name: "月夜", symbol: "moon.stars.fill", color: Color(red: 0.78, green: 0.83, blue: 0.93)),
        MixIcon(id: "sleep", name: "安眠", symbol: "moon.zzz.fill", color: Color(red: 0.66, green: 0.74, blue: 0.90)),
        MixIcon(id: "meditation", name: "冥想", symbol: "figure.mind.and.body", color: Color(red: 0.54, green: 0.78, blue: 0.74)),
        MixIcon(id: "library", name: "阅读", symbol: "books.vertical.fill", color: Color(red: 0.82, green: 0.74, blue: 0.58)),
        MixIcon(id: "focus", name: "专注", symbol: "lamp.desk.fill", color: Color(red: 0.86, green: 0.78, blue: 0.56)),
        MixIcon(id: "tent", name: "露营", symbol: "tent.fill", color: Color(red: 0.62, green: 0.76, blue: 0.62)),
        MixIcon(id: "snow", name: "雪夜", symbol: "snowflake", color: Color(red: 0.68, green: 0.84, blue: 0.94)),
        MixIcon(id: "bird", name: "鸟鸣", symbol: "bird.fill", color: Color(red: 0.64, green: 0.80, blue: 0.88)),
        MixIcon(id: "headphones", name: "声场", symbol: "headphones", color: Color(red: 0.70, green: 0.72, blue: 0.86)),
        MixIcon(id: "blossom", name: "花风", symbol: "camera.macro", color: Color(red: 0.84, green: 0.64, blue: 0.70)),
        MixIcon(id: "storm", name: "雷雨", symbol: "cloud.bolt.rain.fill", color: Color(red: 0.76, green: 0.72, blue: 0.56)),
        MixIcon(id: "train", name: "列车", symbol: "train.side.front.car", color: Color(red: 0.62, green: 0.72, blue: 0.86)),
        MixIcon(id: "city", name: "城市", symbol: "building.2.fill", color: Color(red: 0.74, green: 0.76, blue: 0.82)),
    ]

    static let all: [MixIcon] = glass3D + symbols
    private static let byID: [String: MixIcon] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    /// Maps legacy saved emoji strings from v1.0 mixes / share codes to modern icon IDs.
    private static let legacyEmojiMap: [String: String] = [
        "\u{1F327}\u{FE0F}": "rain", "\u{1F327}": "rain",
        "\u{1F30A}": "waves",
        "\u{1F525}": "campfire",
        "\u{1F332}": "forest",
        "\u{2615}\u{FE0F}": "cafe", "\u{2615}": "cafe",
        "\u{1F319}": "moon",
        "\u{1F634}": "sleep",
        "\u{1F9D8}": "meditation",
        "\u{1F4DA}": "library",
        "\u{1F4BB}": "focus",
        "\u{1F3D5}\u{FE0F}": "tent", "\u{1F3D5}": "tent",
        "\u{2744}\u{FE0F}": "snow", "\u{2744}": "snow",
        "\u{1F426}": "bird",
        "\u{1F3A7}": "headphones",
        "\u{1F338}": "blossom",
        "\u{26C8}\u{FE0F}": "storm", "\u{26C8}": "storm",
        "\u{1F682}": "train",
        "\u{1F3D9}\u{FE0F}": "city", "\u{1F3D9}": "city",
    ]

    static func resolve(_ raw: String) -> MixIcon {
        if let icon = byID[raw] { return icon }
        if let mapped = legacyEmojiMap[raw], let icon = byID[mapped] { return icon }
        return byID["moon"] ?? symbols[0]
    }
}

struct SavedMix: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    /// Stores icon ID (e.g. "rain", "3d_moon"). Kept named `emoji` for v1.0 Codable compatibility.
    var emoji: String
    var sounds: [MixItem]
    var createdAt = Date()

    var icon: MixIcon { MixIcon.resolve(emoji) }

    var soundNames: String {
        sounds.compactMap { SoundCatalog.sound(id: $0.id)?.name }.joined(separator: " · ")
    }
}

@MainActor
final class MixStore: ObservableObject {
    @Published var mixes: [SavedMix] = [] { didSet { save() } }
    @Published var favorites: Set<String> = [] { didSet { save() } }

    static let presets: [SavedMix] = [
        SavedMix(name: "雨夜安眠", emoji: "rain", sounds: [.init(id: "rain/light-rain", volume: 0.7), .init(id: "rain/rain-on-window", volume: 0.5), .init(id: "rain/thunder", volume: 0.25)]),
        SavedMix(name: "林间篝火", emoji: "campfire", sounds: [.init(id: "nature/campfire", volume: 0.7), .init(id: "animals/crickets", volume: 0.35), .init(id: "nature/wind-in-trees", volume: 0.3), .init(id: "animals/owl", volume: 0.2)]),
        SavedMix(name: "海边日落", emoji: "waves", sounds: [.init(id: "nature/waves", volume: 0.75), .init(id: "animals/seagulls", volume: 0.25), .init(id: "nature/wind", volume: 0.2)]),
        SavedMix(name: "雨天咖啡馆", emoji: "cafe", sounds: [.init(id: "places/cafe", volume: 0.6), .init(id: "rain/light-rain", volume: 0.45), .init(id: "things/vinyl-effect", volume: 0.25)]),
        SavedMix(name: "深度专注", emoji: "focus", sounds: [.init(id: "noise/brown-noise", volume: 0.45), .init(id: "binaural/binaural-beta", volume: 0.3), .init(id: "things/keyboard", volume: 0.2)]),
        SavedMix(name: "图书馆自习", emoji: "library", sounds: [.init(id: "places/library", volume: 0.6), .init(id: "things/paper", volume: 0.25), .init(id: "things/clock", volume: 0.15)]),
        SavedMix(name: "森林清晨", emoji: "forest", sounds: [.init(id: "animals/birds", volume: 0.6), .init(id: "nature/river", volume: 0.45), .init(id: "animals/woodpecker", volume: 0.15)]),
        SavedMix(name: "帐篷听雨", emoji: "tent", sounds: [.init(id: "rain/rain-on-tent", volume: 0.7), .init(id: "nature/howling-wind", volume: 0.2), .init(id: "rain/thunder", volume: 0.2)]),
        SavedMix(name: "冥想禅修", emoji: "meditation", sounds: [.init(id: "things/singing-bowl", volume: 0.45), .init(id: "binaural/binaural-theta", volume: 0.3), .init(id: "things/wind-chimes", volume: 0.25), .init(id: "nature/droplets", volume: 0.25)]),
        SavedMix(name: "夜行列车", emoji: "train", sounds: [.init(id: "transport/inside-a-train", volume: 0.65), .init(id: "rain/rain-on-window", volume: 0.35)]),
        SavedMix(name: "婴儿安睡", emoji: "sleep", sounds: [.init(id: "noise/white-noise", volume: 0.5), .init(id: "things/ceiling-fan", volume: 0.3), .init(id: "animals/cat-purring", volume: 0.2)]),
        SavedMix(name: "雪夜小屋", emoji: "snow", sounds: [.init(id: "nature/campfire", volume: 0.55), .init(id: "nature/howling-wind", volume: 0.4), .init(id: "things/clock", volume: 0.15)]),
    ]

    init() { load() }

    // MARK: Mixes
    @discardableResult
    func saveCurrent(name: String, iconID: String, items: [MixItem]) -> SavedMix {
        let mix = SavedMix(name: name, emoji: iconID, sounds: items)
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
        let payload = ShareMix(n: mix.name, e: mix.icon.id, s: mix.sounds)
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
        let mix = SavedMix(name: p.n, emoji: MixIcon.resolve(p.e).id, sounds: valid)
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
