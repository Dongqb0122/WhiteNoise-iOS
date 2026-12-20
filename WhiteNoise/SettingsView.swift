import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var store: MixStore
    @AppStorage("mixWithOthers") private var mixWithOthers = false
    @AppStorage("restoreLast") private var restoreLast = true
    @AppStorage("haptics") private var haptics = true
    @AppStorage("fadeOutSeconds") private var fadeOutSeconds: Double = 30
    @State private var confirmClear = false

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                        Slider(value: Binding(get: { Double(mixer.masterVolume) }, set: { mixer.masterVolume = Float($0) }))
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                    }
                } header: { Text("总音量") }

                Section {
                    Toggle("与其他 App 同时播放", isOn: $mixWithOthers)
                        .onChange(of: mixWithOthers) { _, _ in mixer.configureSession() }
                    Toggle("启动时恢复上次的声音", isOn: $restoreLast)
                    Picker("定时结束淡出", selection: $fadeOutSeconds) {
                        Text("关闭").tag(0.0)
                        Text("10 秒").tag(10.0)
                        Text("30 秒").tag(30.0)
                        Text("1 分钟").tag(60.0)
                        Text("3 分钟").tag(180.0)
                        Text("5 分钟").tag(300.0)
                    }
                } header: { Text("播放") } footer: {
                    Text("开启「与其他 App 同时播放」后可以边听音乐/播客边叠加白噪音，但锁屏控制将不可用。支持后台播放、锁屏与控制中心控制、来电打断后自动恢复。")
                }

                Section {
                    Toggle("触感反馈", isOn: $haptics)
                } header: { Text("交互") }

                Section {
                    LabeledContent("声音总数", value: "\(SoundCatalog.allSounds.count) 种")
                    LabeledContent("我的混音", value: "\(store.mixes.count) 个")
                    LabeledContent("收藏声音", value: "\(store.favorites.count) 个")
                    Button("清空所有收藏与混音", role: .destructive) { confirmClear = true }
                } header: { Text("数据") }

                Section {
                    LabeledContent("版本", value: version)
                    Link(destination: URL(string: "https://github.com/remvze/moodist")!) {
                        Label("声音素材：Moodist (MIT)", systemImage: "link")
                    }
                } header: { Text("关于") } footer: {
                    Text("声音素材来自开源项目 Moodist，主要采用 CC0 / Pixabay 等免费授权。双耳节拍需佩戴耳机效果最佳。")
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("设置")
            .confirmationDialog("确定清空所有收藏与混音？", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("清空", role: .destructive) {
                    store.mixes.removeAll()
                    store.favorites.removeAll()
                }
            }
        }
    }
}
