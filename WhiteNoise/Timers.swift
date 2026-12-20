import AVFoundation
import Foundation
import UIKit
import UserNotifications

@MainActor
final class SleepTimer: ObservableObject {
    static let shared = SleepTimer()

    @Published private(set) var endDate: Date?
    @Published private(set) var total: TimeInterval = 0
    @Published private(set) var remaining: TimeInterval = 0

    private var timer: Timer?
    var isActive: Bool { endDate != nil }
    var progress: Double { total > 0 ? remaining / total : 0 }

    var fadeSeconds: Double { UserDefaults.standard.object(forKey: "fadeOutSeconds") as? Double ?? 30 }

    func start(seconds: TimeInterval) {
        guard seconds > 0 else { return }
        total = seconds
        endDate = Date().addingTimeInterval(seconds)
        remaining = seconds
        let mixer = AudioMixer.shared
        mixer.sleepFade = 1
        if !mixer.isPlaying { mixer.play() }
        startTicking()
        syncNowPlaying()
    }

    func start(minutes: Int) { start(seconds: TimeInterval(minutes * 60)) }

    func extend(minutes: Int) {
        guard let end = endDate else { start(minutes: minutes); return }
        let add = TimeInterval(minutes * 60)
        endDate = end.addingTimeInterval(add)
        total += add
        tick()
        syncNowPlaying()
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
        endDate = nil
        remaining = 0
        total = 0
        AudioMixer.shared.sleepFade = 1
        AudioMixer.shared.timerInfo = nil
    }

    private func startTicking() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.5, repeats: true) { _ in
            Task { @MainActor in SleepTimer.shared.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        let mixer = AudioMixer.shared
        let fade = fadeSeconds
        if fade > 0 && remaining < fade {
            mixer.sleepFade = Float(remaining / fade)
        } else if mixer.sleepFade != 1 {
            mixer.sleepFade = 1
        }
        if remaining <= 0 { finish() }
    }

    private func finish() {
        timer?.invalidate()
        timer = nil
        endDate = nil
        let mixer = AudioMixer.shared
        mixer.pause(fade: false)
        mixer.sleepFade = 1
        mixer.timerInfo = nil
        remaining = 0
        total = 0
    }

    private func syncNowPlaying() {
        AudioMixer.shared.timerInfo = (total, total - remaining)
    }
}

@MainActor
final class PomodoroTimer: ObservableObject {
    enum Phase: String {
        case focus, shortBreak, longBreak
        var title: String {
            switch self {
            case .focus: return "专注"
            case .shortBreak: return "短休息"
            case .longBreak: return "长休息"
            }
        }
        var icon: String {
            switch self {
            case .focus: return "brain.head.profile"
            case .shortBreak: return "cup.and.saucer.fill"
            case .longBreak: return "figure.mind.and.body"
            }
        }
    }

    @Published private(set) var phase: Phase = .focus
    @Published private(set) var remaining: TimeInterval = 25 * 60
    @Published private(set) var isRunning = false
    @Published private(set) var completedFocus = 0

    @Published var focusMinutes: Int { didSet { persist(); if !isRunning && phase == .focus { remaining = duration(for: .focus) } } }
    @Published var shortMinutes: Int { didSet { persist(); if !isRunning && phase == .shortBreak { remaining = duration(for: .shortBreak) } } }
    @Published var longMinutes: Int { didSet { persist(); if !isRunning && phase == .longBreak { remaining = duration(for: .longBreak) } } }
    @Published var roundsBeforeLong: Int { didSet { persist() } }
    @Published var controlSounds: Bool { didSet { persist() } }
    @Published var autoStartNext: Bool { didSet { persist() } }

    private var endDate: Date?
    private var timer: Timer?
    private var alarm: AVAudioPlayer?

    init() {
        let d = UserDefaults.standard
        focusMinutes = d.object(forKey: "pomo.focus") as? Int ?? 25
        shortMinutes = d.object(forKey: "pomo.short") as? Int ?? 5
        longMinutes = d.object(forKey: "pomo.long") as? Int ?? 15
        roundsBeforeLong = d.object(forKey: "pomo.rounds") as? Int ?? 4
        controlSounds = d.object(forKey: "pomo.controlSounds") as? Bool ?? true
        autoStartNext = d.object(forKey: "pomo.autoNext") as? Bool ?? false
        remaining = TimeInterval(focusMinutes * 60)
    }

    func duration(for p: Phase) -> TimeInterval {
        switch p {
        case .focus: return TimeInterval(focusMinutes * 60)
        case .shortBreak: return TimeInterval(shortMinutes * 60)
        case .longBreak: return TimeInterval(longMinutes * 60)
        }
    }

    var progress: Double {
        let d = duration(for: phase)
        return d > 0 ? 1 - remaining / d : 0
    }

    func start() {
        guard !isRunning else { return }
        endDate = Date().addingTimeInterval(remaining)
        isRunning = true
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        if controlSounds {
            let mixer = AudioMixer.shared
            if phase == .focus { if mixer.hasSounds && !mixer.isPlaying { mixer.play() } }
            else if mixer.isPlaying { mixer.pause() }
        }
        scheduleNotification()
    }

    func pause() {
        guard isRunning else { return }
        tick()
        isRunning = false
        timer?.invalidate()
        timer = nil
        endDate = nil
        cancelNotification()
    }

    func reset() {
        pause()
        phase = .focus
        completedFocus = 0
        remaining = duration(for: .focus)
    }

    func skip() {
        let wasRunning = isRunning
        pause()
        advance()
        if wasRunning || autoStartNext { start() }
    }

    private func tick() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining <= 0 { complete() }
    }

    private func complete() {
        timer?.invalidate()
        timer = nil
        endDate = nil
        isRunning = false
        playAlarm()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if phase == .focus { completedFocus += 1 }
        advance()
        if autoStartNext { start() }
        else if controlSounds && phase != .focus { AudioMixer.shared.pause() }
    }

    private func advance() {
        switch phase {
        case .focus:
            phase = (completedFocus > 0 && completedFocus % max(1, roundsBeforeLong) == 0) ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            phase = .focus
        }
        remaining = duration(for: phase)
    }

    private func playAlarm() {
        guard let url = Bundle.main.url(forResource: "alarm", withExtension: "mp3", subdirectory: "Sounds") else { return }
        alarm = try? AVAudioPlayer(contentsOf: url)
        alarm?.volume = 1
        alarm?.play()
    }

    private func scheduleNotification() {
        let center = UNUserNotificationCenter.current()
        let seconds = remaining
        let title = phase == .focus ? "专注完成 🎉" : "休息结束"
        let body = phase == .focus ? "休息一下吧，伸个懒腰。" : "准备开始下一轮专注。"
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted, seconds > 1 else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            center.add(UNNotificationRequest(identifier: "pomodoro", content: content, trigger: trigger))
        }
    }

    private func cancelNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["pomodoro"])
    }

    private func persist() {
        let d = UserDefaults.standard
        d.set(focusMinutes, forKey: "pomo.focus")
        d.set(shortMinutes, forKey: "pomo.short")
        d.set(longMinutes, forKey: "pomo.long")
        d.set(roundsBeforeLong, forKey: "pomo.rounds")
        d.set(controlSounds, forKey: "pomo.controlSounds")
        d.set(autoStartNext, forKey: "pomo.autoNext")
    }
}

enum Haptics {
    static var enabled: Bool { UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true }
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func success() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

func formatTime(_ t: TimeInterval) -> String {
    let s = Int(t.rounded(.up))
    let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%02d:%02d", m, sec)
}
