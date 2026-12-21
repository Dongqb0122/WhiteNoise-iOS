import SwiftUI

struct SoundsView: View {
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var store: MixStore
    @State private var search = ""
    @State private var filter = "all"
    @AppStorage("appTheme") private var themeRaw = AppTheme.obsidian.rawValue

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12)]

    struct SoundSection: Identifiable {
        let id: String
        let title: String
        let icon: String
        let color: Color
        let sounds: [Sound]
    }

    private var sections: [SoundSection] {
        let q = search.trimmingCharacters(in: .whitespaces)
        func match(_ s: Sound) -> Bool { q.isEmpty || s.name.localizedCaseInsensitiveContains(q) || s.id.localizedCaseInsensitiveContains(q) }
        if filter == "fav" {
            let favs = SoundCatalog.allSounds.filter { store.isFavorite($0.id) && match($0) }
            return [SoundSection(id: "fav", title: "收藏", icon: "star.fill", color: Color(red: 0.88, green: 0.77, blue: 0.48), sounds: favs)]
        }
        if filter == "active" {
            return [SoundSection(id: "active", title: "正在播放", icon: "speaker.wave.2.fill", color: Color(red: 0.50, green: 0.76, blue: 0.62), sounds: mixer.activeSounds.filter(match))]
        }
        return SoundCatalog.categories
            .filter { filter == "all" || $0.id == filter }
            .map { SoundSection(id: $0.id, title: $0.name, icon: $0.icon, color: $0.color, sounds: $0.sounds.filter(match)) }
            .filter { !$0.sounds.isEmpty }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    filterChips
                    ForEach(sections) { section in
                        SectionHeader(title: section.title, icon: section.icon, color: section.color)
                        if section.sounds.isEmpty {
                            Text(section.id == "fav" ? "长按任意声音即可加入收藏" : "暂无")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(section.sounds) { SoundTile(sound: $0) }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(AppBackground())
            .navigationTitle("白噪音")
            .searchable(text: $search, prompt: "搜索 \(SoundCatalog.allSounds.count) 种声音")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(AppTheme.allCases) { t in
                            Button {
                                Haptics.tap()
                                themeRaw = t.rawValue
                            } label: {
                                if themeRaw == t.rawValue {
                                    Label(t.title, systemImage: "checkmark")
                                } else {
                                    Text(t.title)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "circle.lefthalf.filled")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap(.medium)
                        mixer.randomMix()
                    } label: { Image(systemName: "shuffle") }
                    Button {
                        Haptics.tap()
                        mixer.clearAll()
                    } label: { Image(systemName: "xmark.circle") }
                        .disabled(!mixer.hasSounds)
                }
            }
        }
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("all", "全部", "square.grid.2x2")
                chip("fav", "收藏", "star.fill")
                if mixer.hasSounds { chip("active", "播放中", "speaker.wave.2.fill") }
                ForEach(SoundCatalog.categories) { c in chip(c.id, c.name, c.icon) }
            }
            .padding(.vertical, 4)
        }
    }

    private func chip(_ id: String, _ title: String, _ icon: String) -> some View {
        Button {
            withAnimation(.snappy) { filter = id }
        } label: {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .glassCapsule(tint: filter == id ? Color.accentColor.opacity(0.55) : nil)
        }
        .buttonStyle(.plain)
    }
}

struct SoundTile: View {
    let sound: Sound
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var store: MixStore

    private var active: Bool { mixer.isActive(sound.id) }

    var body: some View {
        VStack(spacing: 8) {
            Button {
                Haptics.tap()
                withAnimation(.snappy) { mixer.toggle(sound) }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: sound.icon)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(active ? sound.color : .white.opacity(0.85))
                        .symbolEffect(.pulse, isActive: active && mixer.isPlaying)
                        .frame(height: 32)
                    Text(sound.name)
                        .font(.footnote.weight(active ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(active ? .white : .white.opacity(0.8))
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if active {
                Slider(value: Binding(get: { Double(mixer.volume(for: sound.id)) },
                                      set: { mixer.setVolume(Float($0), for: sound.id) }))
                    .controlSize(.mini)
                    .tint(sound.color)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 104)
        .glassCard(cornerRadius: 22, tint: active ? sound.color.opacity(0.20) : nil, interactive: true)
        .overlay(alignment: .topTrailing) {
            if store.isFavorite(sound.id) {
                Image(systemName: "star.fill").font(.caption2).foregroundStyle(Color(red: 0.88, green: 0.77, blue: 0.48)).padding(8)
            }
        }
        .contextMenu {
            Button {
                store.toggleFavorite(sound.id)
            } label: {
                Label(store.isFavorite(sound.id) ? "取消收藏" : "收藏", systemImage: store.isFavorite(sound.id) ? "star.slash" : "star")
            }
            Button {
                mixer.toggle(sound)
            } label: {
                Label(active ? "移除" : "添加到混音", systemImage: active ? "minus.circle" : "plus.circle")
            }
        }
    }
}
