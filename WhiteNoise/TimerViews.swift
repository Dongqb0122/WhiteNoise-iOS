import SwiftUI

struct TimerTabView: View {
    @State private var mode = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("模式", selection: $mode) {
                        Text("睡眠定时").tag(0)
                        Text("番茄钟").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if mode == 0 { SleepTimerPanel() } else { PomodoroPanel() }
                }
                .padding()
                .padding(.bottom, 24)
            }
            .background(AppBackground())
            .navigationTitle(mode == 0 ? "定时关闭" : "番茄专注")
        }
    }
}

struct ProgressRing: View {
    var progress: Double
    var color: Color
    var lineWidth: CGFloat = 14

    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.0001, min(1, progress)))
                .stroke(AngularGradient(colors: [color.opacity(0.5), color], center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.5), value: progress)
        }
    }
}

// MARK: - Sleep timer
struct SleepTimerPanel: View {
    @EnvironmentObject var sleepTimer: SleepTimer
    @EnvironmentObject var mixer: AudioMixer
    @AppStorage("fadeOutSeconds") private var fadeOutSeconds: Double = 30
    @AppStorage("appTheme") private var themeRaw = AppTheme.obsidian.rawValue
    @State private var customHours = 0
    @State private var customMinutes = 40
    @State private var showCustom = false

    private let presets = [5, 10, 15, 20, 30, 45, 60, 90, 120]

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                let ringColor = AppTheme.current(themeRaw).accent
                ProgressRing(progress: sleepTimer.isActive ? sleepTimer.progress : 0, color: ringColor)
                VStack(spacing: 6) {
                    Image(systemName: "moon.zzz.fill").font(.title2).foregroundStyle(ringColor)
                    Text(sleepTimer.isActive ? formatTime(sleepTimer.remaining) : "--:--")
                        .font(.system(size: 46, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    if let end = sleepTimer.endDate {
                        Text("将于 \(end.formatted(date: .omitted, time: .shortened)) 停止播放")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text(mixer.hasSounds ? "选择时长，到点自动淡出关闭" : "先选择一些声音")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 250, height: 250)
            .padding(.vertical, 8)

            if sleepTimer.isActive {
                HStack(spacing: 12) {
                    Button("+5 分钟") { Haptics.tap(); sleepTimer.extend(minutes: 5) }.glassButton()
                    Button("+15 分钟") { Haptics.tap(); sleepTimer.extend(minutes: 15) }.glassButton()
                    Button("取消", role: .destructive) { Haptics.tap(); sleepTimer.cancel() }.glassButton()
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("快速设置").font(.headline)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(presets, id: \.self) { m in
                        Button {
                            Haptics.tap()
                            sleepTimer.start(minutes: m)
                        } label: {
                            Text(m >= 60 ? (m % 60 == 0 ? "\(m / 60) 小时" : "\(m / 60).5 小时") : "\(m) 分钟")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .glassCard(cornerRadius: 14, interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button {
                    withAnimation { showCustom.toggle() }
                } label: {
                    Label("自定义时长", systemImage: "slider.horizontal.below.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .glassButton()

                if showCustom {
                    HStack(spacing: 0) {
                        Picker("小时", selection: $customHours) {
                            ForEach(0..<13) { Text("\($0) 小时").tag($0) }
                        }
                        .pickerStyle(.wheel)
                        Picker("分钟", selection: $customMinutes) {
                            ForEach(0..<60) { Text("\($0) 分").tag($0) }
                        }
                        .pickerStyle(.wheel)
                    }
                    .frame(height: 140)
                    Button {
                        Haptics.tap()
                        sleepTimer.start(minutes: customHours * 60 + customMinutes)
                        withAnimation { showCustom = false }
                    } label: {
                        Text("开始定时").frame(maxWidth: .infinity)
                    }
                    .glassButton(prominent: true)
                    .disabled(customHours * 60 + customMinutes == 0)
                }
            }
            .padding()
            .glassCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("结束时淡出").font(.headline)
                Picker("淡出时长", selection: $fadeOutSeconds) {
                    Text("关闭").tag(0.0)
                    Text("10秒").tag(10.0)
                    Text("30秒").tag(30.0)
                    Text("1分").tag(60.0)
                    Text("3分").tag(180.0)
                    Text("5分").tag(300.0)
                }
                .pickerStyle(.segmented)
                Text("到点前声音会逐渐变小，避免突然安静把你吵醒。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            .glassCard()
        }
    }
}

// MARK: - Pomodoro
struct PomodoroPanel: View {
    @EnvironmentObject var pomo: PomodoroTimer
    @EnvironmentObject var mixer: AudioMixer

    private var phaseColor: Color {
        switch pomo.phase {
        case .focus: return Color(red: 0.89, green: 0.68, blue: 0.48)
        case .shortBreak: return Color(red: 0.52, green: 0.78, blue: 0.64)
        case .longBreak: return Color(red: 0.54, green: 0.76, blue: 0.80)
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                ProgressRing(progress: pomo.progress, color: phaseColor)
                VStack(spacing: 6) {
                    Label(pomo.phase.title, systemImage: pomo.phase.icon)
                        .font(.headline).foregroundStyle(phaseColor)
                    Text(formatTime(pomo.remaining))
                        .font(.system(size: 50, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    HStack(spacing: 6) {
                        ForEach(0..<max(1, pomo.roundsBeforeLong), id: \.self) { i in
                            Circle()
                                .fill(i < pomo.completedFocus % max(1, pomo.roundsBeforeLong) ? phaseColor : .white.opacity(0.2))
                                .frame(width: 8, height: 8)
                        }
                    }
                    Text("已完成 \(pomo.completedFocus) 个番茄").font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(width: 250, height: 250)
            .padding(.vertical, 8)

            HStack(spacing: 14) {
                Button { Haptics.tap(); pomo.reset() } label: {
                    Image(systemName: "arrow.counterclockwise").frame(width: 30, height: 30)
                }
                .glassButton()
                Button {
                    Haptics.tap(.medium)
                    pomo.isRunning ? pomo.pause() : pomo.start()
                } label: {
                    Label(pomo.isRunning ? "暂停" : "开始", systemImage: pomo.isRunning ? "pause.fill" : "play.fill")
                        .font(.headline)
                        .frame(width: 120, height: 30)
                }
                .glassButton(prominent: true)
                Button { Haptics.tap(); pomo.skip() } label: {
                    Image(systemName: "forward.end.fill").frame(width: 30, height: 30)
                }
                .glassButton()
            }

            VStack(spacing: 4) {
                Stepper("专注时长  \(pomo.focusMinutes) 分钟", value: $pomo.focusMinutes, in: 5...120, step: 5)
                Divider()
                Stepper("短休息  \(pomo.shortMinutes) 分钟", value: $pomo.shortMinutes, in: 1...30)
                Divider()
                Stepper("长休息  \(pomo.longMinutes) 分钟", value: $pomo.longMinutes, in: 5...60, step: 5)
                Divider()
                Stepper("每 \(pomo.roundsBeforeLong) 轮一次长休息", value: $pomo.roundsBeforeLong, in: 2...8)
                Divider()
                Toggle("专注时播放、休息时暂停白噪音", isOn: $pomo.controlSounds)
                Divider()
                Toggle("自动开始下一阶段", isOn: $pomo.autoStartNext)
            }
            .font(.subheadline)
            .padding()
            .glassCard()
            .disabled(pomo.isRunning)
        }
    }
}
