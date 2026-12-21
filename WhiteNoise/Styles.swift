import SwiftUI

// MARK: - Ambient Theme
enum AppTheme: String, CaseIterable, Identifiable {
    case obsidian
    case warm
    case mist
    case pure

    var id: String { rawValue }

    var title: String {
        switch self {
        case .obsidian: return "极简墨韵"
        case .warm: return "暖夜微光"
        case .mist: return "雾林静湖"
        case .pure: return "深邃暗夜"
        }
    }

    var subtitle: String {
        switch self {
        case .obsidian: return "暗丝绒墨雾"
        case .warm: return "微醺暖光"
        case .mist: return "北欧暮林"
        case .pure: return "极简纯黑"
        }
    }

    var imageName: String? {
        switch self {
        case .obsidian: return "ThemeObsidian"
        case .warm: return "ThemeWarm"
        case .mist: return "ThemeMist"
        case .pure: return nil
        }
    }

    var accent: Color {
        switch self {
        case .obsidian: return Color(red: 0.78, green: 0.85, blue: 0.94)
        case .warm: return Color(red: 0.89, green: 0.76, blue: 0.58)
        case .mist: return Color(red: 0.64, green: 0.82, blue: 0.80)
        case .pure: return Color(red: 0.72, green: 0.80, blue: 0.90)
        }
    }

    var topScrim: Double {
        switch self {
        case .obsidian: return 0.20
        case .warm: return 0.14
        case .mist: return 0.64
        case .pure: return 0
        }
    }

    var midScrim: Double {
        switch self {
        case .obsidian: return 0.28
        case .warm: return 0.22
        case .mist: return 0.44
        case .pure: return 0
        }
    }

    var bottomScrim: Double {
        switch self {
        case .obsidian: return 0.40
        case .warm: return 0.34
        case .mist: return 0.50
        case .pure: return 0
        }
    }

    static func current(_ raw: String) -> AppTheme {
        AppTheme(rawValue: raw) ?? .obsidian
    }
}

// MARK: - Background
struct AppBackground: View {
    @AppStorage("appTheme") private var themeRaw = AppTheme.obsidian.rawValue

    private var theme: AppTheme { AppTheme.current(themeRaw) }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.055, blue: 0.07),
                    Color(red: 0.08, green: 0.09, blue: 0.11)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            if let imageName = theme.imageName {
                GeometryReader { proxy in
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                }
                .transition(.opacity)

                LinearGradient(
                    stops: [
                        .init(color: Color(red: 0.04, green: 0.05, blue: 0.07).opacity(theme.topScrim), location: 0.0),
                        .init(color: Color(red: 0.04, green: 0.05, blue: 0.07).opacity(theme.midScrim), location: 0.5),
                        .init(color: Color(red: 0.03, green: 0.04, blue: 0.06).opacity(theme.bottomScrim), location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.35), value: themeRaw)
    }
}

// MARK: - Glass helpers
extension View {
    @ViewBuilder
    func glassCard(cornerRadius: CGFloat = 20, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(Self.makeGlass(tint: tint, interactive: interactive),
                             in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self.background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        if let tint {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(tint)
                        }
                    }
                    .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.10), lineWidth: 0.8))
            }
        }
    }

    @ViewBuilder
    func glassCapsule(tint: Color? = nil, interactive: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(Self.makeGlass(tint: tint, interactive: interactive), in: Capsule())
        } else {
            self.background(Capsule().fill(.ultraThinMaterial).overlay(Capsule().fill(tint ?? .clear)))
        }
    }

    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent { self.buttonStyle(.glassProminent) } else { self.buttonStyle(.glass) }
        } else {
            if prominent { self.buttonStyle(.borderedProminent) } else { self.buttonStyle(.bordered) }
        }
    }

    @available(iOS 26.0, *)
    static func makeGlass(tint: Color?, interactive: Bool) -> Glass {
        var g = Glass.regular
        if let tint { g = g.tint(tint) }
        if interactive { g = g.interactive() }
        return g
    }

    /// Mini player for iOS < 26 (iOS 26 uses tabViewBottomAccessory).
    @ViewBuilder
    func legacyMiniPlayer(show: Binding<Bool>) -> some View {
        if #available(iOS 26.0, *) {
            self
        } else {
            self.safeAreaInset(edge: .bottom) {
                MiniPlayerBar(showMixer: show)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .glassCard(cornerRadius: 26)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 4)
            }
        }
    }
}

struct BottomAccessoryModifier: ViewModifier {
    @Binding var showMixer: Bool
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .tabViewBottomAccessory {
                    MiniPlayerBar(showMixer: $showMixer).padding(.horizontal, 14)
                }
                .tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

struct SectionHeader: View {
    let title: String
    let icon: String
    var color: Color = .white
    var body: some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
    }
}
