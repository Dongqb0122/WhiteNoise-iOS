import SwiftUI
import UIKit

struct MixIconBadge: View {
    let icon: MixIcon
    var size: CGFloat = 46
    var cornerRadius: CGFloat = 14
    var highlighted: Bool = false
    var pulsing: Bool = false

    var body: some View {
        ZStack {
            if let assetName = icon.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.13, green: 0.15, blue: 0.19),
                                Color(red: 0.08, green: 0.10, blue: 0.13)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        Circle()
                            .fill(icon.color.opacity(highlighted ? 0.34 : 0.18))
                            .blur(radius: size * 0.22)
                            .padding(size * 0.12)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))

                Image(systemName: icon.symbol)
                    .font(.system(size: size * 0.44, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(icon.color)
                    .symbolEffect(.pulse, isActive: pulsing)
            }
        }
        .frame(width: size, height: size)
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    highlighted ? icon.color.opacity(0.75) : Color.white.opacity(0.14),
                    lineWidth: highlighted ? 1.5 : 0.8
                )
        }
    }
}

struct MixesView: View {
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var store: MixStore
    @State private var showSave = false
    @State private var renaming: SavedMix?
    @State private var renameText = ""
    @State private var toast: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { showSave = true } label: {
                        Label("保存当前叠加为混音组合", systemImage: "plus.square.on.square")
                    }
                    .disabled(!mixer.hasSounds)
                    Button {
                        if let m = store.importMix(from: UIPasteboard.general.string ?? "") {
                            showToast("已导入「\(m.name)」")
                        } else {
                            showToast("剪贴板里没有有效的分享码")
                        }
                    } label: {
                        Label("从剪贴板导入分享码", systemImage: "doc.on.clipboard")
                    }
                }
                .listRowBackground(Color.white.opacity(0.055))

                Section {
                    if store.mixes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("还没有保存的混音").font(.subheadline.weight(.semibold))
                            Text("在「声音」页叠加多种声音、调好音量后，点上方按钮即可保存，以后一键播放。")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                    ForEach(store.mixes) { mix in
                        MixRow(mix: mix)
                            .contextMenu { contextMenu(for: mix, editable: true) }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { store.delete(mix) } label: { Label("删除", systemImage: "trash") }
                                Button { startRename(mix) } label: { Label("重命名", systemImage: "pencil") }.tint(.orange)
                            }
                    }
                    .onDelete { store.delete(at: $0) }
                    .onMove { store.move(from: $0, to: $1) }
                } header: {
                    Text("我的混音 (\(store.mixes.count))")
                }
                .listRowBackground(Color.white.opacity(0.055))

                Section {
                    ForEach(MixStore.presets) { mix in
                        MixRow(mix: mix)
                            .contextMenu { contextMenu(for: mix, editable: false) }
                    }
                } header: {
                    Text("推荐混音")
                }
                .listRowBackground(Color.white.opacity(0.055))
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("混音组合")
            .toolbar {
                if !store.mixes.isEmpty { EditButton() }
            }
            .sheet(isPresented: $showSave) { SaveMixSheet() }
            .alert("重命名", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("名称", text: $renameText)
                Button("取消", role: .cancel) { renaming = nil }
                Button("保存") {
                    if var m = renaming, !renameText.trimmingCharacters(in: .whitespaces).isEmpty {
                        m.name = renameText
                        store.update(m)
                    }
                    renaming = nil
                }
            }
            .overlay(alignment: .top) {
                if let toast {
                    Text(toast)
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .glassCapsule(interactive: false)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .padding(.top, 8)
                }
            }
        }
    }

    @ViewBuilder
    private func contextMenu(for mix: SavedMix, editable: Bool) -> some View {
        Button { mixer.load(mix) } label: { Label("播放", systemImage: "play.fill") }
        Button {
            UIPasteboard.general.string = store.shareCode(for: mix)
            showToast("分享码已复制，发给朋友即可导入")
        } label: { Label("复制分享码", systemImage: "square.and.arrow.up") }
        if editable {
            Button { startRename(mix) } label: { Label("重命名", systemImage: "pencil") }
            if mixer.hasSounds {
                Button {
                    var m = mix
                    m.sounds = mixer.currentItems
                    store.update(m)
                    showToast("已用当前声音更新「\(mix.name)」")
                } label: { Label("用当前叠加覆盖", systemImage: "arrow.triangle.2.circlepath") }
            }
            Button(role: .destructive) { store.delete(mix) } label: { Label("删除", systemImage: "trash") }
        } else {
            Button {
                store.saveCurrent(name: mix.name, iconID: mix.icon.id, items: mix.sounds)
                showToast("已添加到我的混音")
            } label: { Label("添加到我的混音", systemImage: "plus") }
        }
    }

    private func startRename(_ mix: SavedMix) {
        renameText = mix.name
        renaming = mix
    }

    private func showToast(_ text: String) {
        withAnimation(.snappy) { toast = text }
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation(.snappy) { toast = nil }
        }
    }
}

struct MixRow: View {
    let mix: SavedMix
    @EnvironmentObject var mixer: AudioMixer

    private var isCurrent: Bool { mixer.currentMixID == mix.id }

    var body: some View {
        Button {
            Haptics.tap()
            if isCurrent { mixer.togglePlayback() } else { mixer.load(mix) }
        } label: {
            HStack(spacing: 14) {
                MixIconBadge(
                    icon: mix.icon,
                    size: 46,
                    cornerRadius: 14,
                    highlighted: isCurrent,
                    pulsing: isCurrent && mixer.isPlaying
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(mix.name).font(.body.weight(.semibold))
                    HStack(spacing: 4) {
                        ForEach(mix.sounds.prefix(5), id: \.id) { item in
                            if let s = SoundCatalog.sound(id: item.id) {
                                Image(systemName: s.icon).font(.caption2).foregroundStyle(s.color)
                            }
                        }
                        Text(mix.soundNames).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: isCurrent && mixer.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.title)
                    .foregroundStyle(isCurrent ? Color.accentColor : .white.opacity(0.68))
                    .symbolEffect(.pulse, isActive: isCurrent && mixer.isPlaying)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct SaveMixSheet: View {
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var store: MixStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var iconID = "3d_moon"

    var body: some View {
        NavigationStack {
            Form {
                Section("名称") {
                    TextField("例如：雨夜读书", text: $name)
                }

                Section("立体玻璃图标") {
                    HStack(spacing: 14) {
                        ForEach(MixIcon.glass3D) { item in
                            VStack(spacing: 6) {
                                MixIconBadge(icon: item, size: 56, cornerRadius: 16, highlighted: iconID == item.id)
                                Text(item.name)
                                    .font(.caption2)
                                    .foregroundStyle(iconID == item.id ? .white : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                Haptics.tap()
                                iconID = item.id
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("精选图标") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 12) {
                        ForEach(MixIcon.symbols) { item in
                            MixIconBadge(icon: item, size: 44, cornerRadius: 13, highlighted: iconID == item.id)
                                .onTapGesture {
                                    Haptics.tap()
                                    iconID = item.id
                                }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("包含的声音") {
                    ForEach(mixer.activeSounds) { s in
                        HStack {
                            Image(systemName: s.icon).foregroundStyle(s.color).frame(width: 24)
                            Text(s.name)
                            Spacer()
                            Text("\(Int(mixer.volume(for: s.id) * 100))%").foregroundStyle(.secondary).monospacedDigit()
                        }
                    }
                }
            }
            .navigationTitle("保存混音")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let n = name.trimmingCharacters(in: .whitespaces)
                        let mix = store.saveCurrent(name: n.isEmpty ? "我的混音 \(store.mixes.count + 1)" : n,
                                                    iconID: iconID, items: mixer.currentItems)
                        mixer.markAs(mix)
                        Haptics.success()
                        dismiss()
                    }
                    .disabled(!mixer.hasSounds)
                }
            }
        }
        .presentationDetents([.large])
    }
}
