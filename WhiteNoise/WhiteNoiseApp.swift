import SwiftUI

@main
struct WhiteNoiseApp: App {
    @StateObject private var mixer = AudioMixer.shared
    @StateObject private var store = MixStore()
    @StateObject private var sleepTimer = SleepTimer.shared
    @StateObject private var pomodoro = PomodoroTimer()
    @AppStorage("appTheme") private var themeRaw = AppTheme.obsidian.rawValue

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(mixer)
                .environmentObject(store)
                .environmentObject(sleepTimer)
                .environmentObject(pomodoro)
                .preferredColorScheme(.dark)
                .tint(AppTheme.current(themeRaw).accent)
        }
    }
}

struct ContentView: View {
    @State private var tab = 0
    @State private var showMixer = false

    var body: some View {
        TabView(selection: $tab) {
            SoundsView().legacyMiniPlayer(show: $showMixer)
                .tabItem { Label("声音", systemImage: "square.grid.2x2.fill") }.tag(0)
            MixesView().legacyMiniPlayer(show: $showMixer)
                .tabItem { Label("混音", systemImage: "slider.horizontal.3") }.tag(1)
            TimerTabView().legacyMiniPlayer(show: $showMixer)
                .tabItem { Label("定时", systemImage: "timer") }.tag(2)
            BreathingView().legacyMiniPlayer(show: $showMixer)
                .tabItem { Label("呼吸", systemImage: "wind") }.tag(3)
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }.tag(4)
        }
        .modifier(BottomAccessoryModifier(showMixer: $showMixer))
        .sheet(isPresented: $showMixer) {
            NowMixingSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

// MARK: - Mini player
struct MiniPlayerBar: View {
    @Binding var showMixer: Bool
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var sleepTimer: SleepTimer

    var body: some View {
        HStack(spacing: 12) {
            Button { showMixer = true } label: {
                HStack(spacing: 10) {
                    ZStack {
                        if let first = mixer.activeSounds.first {
                            Image(systemName: first.icon)
                                .foregroundStyle(first.color)
                                .symbolEffect(.pulse, isActive: mixer.isPlaying)
                        } else {
                            Image(systemName: "waveform").foregroundStyle(.secondary)
                        }
                    }
                    .font(.title3)
                    .frame(width: 32, height: 32)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(mixer.displayTitle).font(.subheadline.weight(.semibold)).lineLimit(1)
                        HStack(spacing: 6) {
                            Text(mixer.hasSounds ? "\(mixer.order.count) 种声音" : "点选声音开始叠加")
                            if sleepTimer.isActive {
                                Label(formatTime(sleepTimer.remaining), systemImage: "moon.zzz.fill")
                                    .monospacedDigit()
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                Haptics.tap()
                mixer.togglePlayback()
            } label: {
                Image(systemName: mixer.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .frame(width: 36, height: 36)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .disabled(!mixer.hasSounds)
        }
    }
}

// MARK: - Now mixing sheet
struct NowMixingSheet: View {
    @EnvironmentObject var mixer: AudioMixer
    @EnvironmentObject var store: MixStore
    @EnvironmentObject var sleepTimer: SleepTimer
    @Environment(\.dismiss) private var dismiss
    @State private var showSave = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                        Slider(value: Binding(get: { Double(mixer.masterVolume) }, set: { mixer.masterVolume = Float($0) }))
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                    }
                } header: { Text("总音量") }

                Section {
                    if mixer.activeSounds.isEmpty {
                        Text("还没有选择声音，去「声音」页点选几个叠加吧").foregroundStyle(.secondary)
                    }
                    ForEach(mixer.activeSounds) { sound in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: sound.icon).foregroundStyle(sound.color).frame(width: 24)
                                Text(sound.name)
                                Spacer()
                                Text("\(Int(mixer.volume(for: sound.id) * 100))%")
                                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                            }
                            Slider(value: Binding(get: { Double(mixer.volume(for: sound.id)) },
                                                  set: { mixer.setVolume(Float($0), for: sound.id) }))
                                .tint(sound.color)
                        }
                        .swipeActions {
                            Button(role: .destructive) { mixer.remove(sound.id) } label: { Label("移除", systemImage: "trash") }
                        }
                    }
                } header: { Text("正在叠加 (\(mixer.order.count))") }

                Section {
                    Button { showSave = true } label: { Label("保存为混音组合", systemImage: "square.and.arrow.down") }
                        .disabled(!mixer.hasSounds)
                    Button { mixer.randomMix() } label: { Label("随机混音", systemImage: "shuffle") }
                    Menu {
                        ForEach([15, 30, 45, 60, 90, 120], id: \.self) { m in
                            Button("\(m) 分钟") { sleepTimer.start(minutes: m) }
                        }
                        if sleepTimer.isActive { Button("取消定时", role: .destructive) { sleepTimer.cancel() } }
                    } label: {
                        Label(sleepTimer.isActive ? "定时关闭 · \(formatTime(sleepTimer.remaining))" : "定时关闭", systemImage: "moon.zzz")
                    }
                    Button(role: .destructive) { mixer.clearAll() } label: { Label("清空全部", systemImage: "xmark.circle") }
                        .disabled(!mixer.hasSounds)
                }
            }
            .navigationTitle(mixer.displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { mixer.togglePlayback() } label: {
                        Image(systemName: mixer.isPlaying ? "pause.fill" : "play.fill")
                    }.disabled(!mixer.hasSounds)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showSave) { SaveMixSheet() }
        }
    }
}
