import SwiftUI

struct BreathStep: Hashable {
    enum Kind { case inhale, hold, exhale, holdOut }
    let kind: Kind
    let seconds: Int

    var title: String {
        switch kind {
        case .inhale: return "吸气"
        case .hold, .holdOut: return "屏息"
        case .exhale: return "呼气"
        }
    }
    var scale: CGFloat {
        switch kind {
        case .inhale, .hold: return 1.0
        case .exhale, .holdOut: return 0.55
        }
    }
}

struct BreathPattern: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let steps: [BreathStep]

    static let all: [BreathPattern] = [
        BreathPattern(id: "box", name: "箱式呼吸", detail: "4-4-4-4 · 缓解压力、集中注意力",
                      steps: [.init(kind: .inhale, seconds: 4), .init(kind: .hold, seconds: 4), .init(kind: .exhale, seconds: 4), .init(kind: .holdOut, seconds: 4)]),
        BreathPattern(id: "478", name: "4-7-8 呼吸", detail: "4-7-8 · 帮助快速入睡",
                      steps: [.init(kind: .inhale, seconds: 4), .init(kind: .hold, seconds: 7), .init(kind: .exhale, seconds: 8)]),
        BreathPattern(id: "calm", name: "平静呼吸", detail: "4-6 · 延长呼气，放松身心",
                      steps: [.init(kind: .inhale, seconds: 4), .init(kind: .exhale, seconds: 6)]),
        BreathPattern(id: "coherent", name: "共振呼吸", detail: "5-5 · 每分钟 6 次，平衡心率",
                      steps: [.init(kind: .inhale, seconds: 5), .init(kind: .exhale, seconds: 5)]),
    ]
}

struct BreathingView: View {
    @State private var pattern = BreathPattern.all[0]
    @State private var running = false
    @State private var stepIndex = 0
    @State private var countdown = 0
    @State private var scale: CGFloat = 0.55
    @State private var cycles = 0
    @AppStorage("appTheme") private var themeRaw = AppTheme.obsidian.rawValue

    private var currentStep: BreathStep? { running ? pattern.steps[stepIndex] : nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    ZStack {
                        let orbTint = AppTheme.current(themeRaw).accent
                        Circle()
                            .fill(RadialGradient(colors: [orbTint.opacity(0.45), orbTint.opacity(0.14), .clear],
                                                 center: .center, startRadius: 10, endRadius: 155))
                            .frame(width: 280, height: 280)
                            .scaleEffect(scale)
                            .blur(radius: 10)
                        Circle()
                            .frame(width: 280, height: 280)
                            .foregroundStyle(.clear)
                            .glassCard(cornerRadius: 140)
                            .scaleEffect(scale * 0.85)
                        VStack(spacing: 6) {
                            Text(currentStep?.title ?? "准备好了吗")
                                .font(.title2.weight(.semibold))
                            if running {
                                Text("\(countdown)")
                                    .font(.system(size: 44, weight: .light, design: .rounded))
                                    .monospacedDigit()
                                    .contentTransition(.numericText())
                            }
                        }
                    }
                    .frame(height: 320)

                    Text(running ? "已完成 \(cycles) 轮" : pattern.detail)
                        .font(.subheadline).foregroundStyle(.secondary)

                    Button {
                        Haptics.tap(.medium)
                        running.toggle()
                    } label: {
                        Label(running ? "结束" : "开始练习", systemImage: running ? "stop.fill" : "play.fill")
                            .font(.headline)
                            .frame(width: 180, height: 32)
                    }
                    .glassButton(prominent: true)

                    VStack(spacing: 10) {
                        ForEach(BreathPattern.all) { p in
                            Button {
                                running = false
                                pattern = p
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.name).font(.body.weight(.semibold))
                                        Text(p.detail).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if p.id == pattern.id {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accentColor)
                                    }
                                }
                                .padding()
                                .glassCard(cornerRadius: 16, tint: p.id == pattern.id ? Color.accentColor.opacity(0.25) : nil, interactive: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
            .background(AppBackground())
            .navigationTitle("呼吸练习")
            .task(id: running) {
                if running { await runLoop() } else { reset() }
            }
            .onDisappear { running = false }
        }
    }

    private func reset() {
        withAnimation(.easeInOut(duration: 0.8)) { scale = 0.55 }
        stepIndex = 0
        cycles = 0
    }

    private func runLoop() async {
        cycles = 0
        while !Task.isCancelled {
            for (i, step) in pattern.steps.enumerated() where step.seconds > 0 {
                stepIndex = i
                Haptics.tap(.soft)
                withAnimation(.easeInOut(duration: Double(step.seconds))) { scale = step.scale }
                var left = step.seconds
                while left > 0 {
                    withAnimation { countdown = left }
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    if Task.isCancelled { return }
                    left -= 1
                }
            }
            cycles += 1
        }
    }
}
