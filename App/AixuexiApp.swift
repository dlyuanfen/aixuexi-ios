import SwiftUI

@main
struct AixuexiApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}

struct RootView: View {
    @State private var module: String? // nil=模块首页, "pinyin"=拼音模块, "math"=数学模块

    var body: some View {
        Group {
            if module == "pinyin" {
                PinyinModuleView { module = nil }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if module == "math" {
                MathModuleView { module = nil }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if module == "games" {
                GamesParkView { module = nil }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                ModuleHomeView(openPinyin: { module = "pinyin" },
                               openMath: { module = "math" },
                               openGames: { module = "games" })
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: module)
    }
}

struct ModuleHomeView: View {
    @EnvironmentObject var store: Store
    let openPinyin: () -> Void
    let openMath: () -> Void
    let openGames: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    Text("📚")
                        .font(.system(size: 84))
                    Text("爱学习")
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.orange)
                    Text("⭐ 已经得了 \(store.stars) 颗星")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .padding(.top, 36)

                Button(action: openPinyin) {
                    moduleCard(emoji: "🔤", title: "拼音",
                               subtitle: "课程地图 · 拼音乐园 · 跟读闯关 · 练习",
                               color: Theme.blue, badge: "开始学习")
                }
                .buttonStyle(PressScaleStyle())


                Button(action: openMath) {
                    moduleCard(emoji: "🔢", title: "数学",
                               subtitle: "数学小练习 · 15 种题型 · 错题本",
                               color: Theme.green, badge: "开始学习")
                }
                .buttonStyle(PressScaleStyle())

                Button(action: openGames) {
                    moduleCard(emoji: "🎡", title: "游戏乐园",
                               subtitle: "小熊猫陪你玩 · 20 个游戏 · 拼音数学都有",
                               color: Theme.purple, badge: "开始玩")
                }
                .buttonStyle(PressScaleStyle())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 60)
        }
        .background(Theme.cream)
    }

    private func moduleCard(emoji: String, title: String, subtitle: String,
                            color: Color, badge: String) -> some View {
        HStack(spacing: 18) {
            Text(emoji).font(.system(size: 64))
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 18, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                    .multilineTextAlignment(.leading)
                Text(badge)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(color, in: Capsule())
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.title2.bold())
                .foregroundStyle(color)
        }
        .padding(26)
        .background(.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: color.opacity(0.2), radius: 16, y: 8)
    }
}

struct PinyinModuleView: View {
    let back: () -> Void
    @State private var tab = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 1: LearnView()
                case 2: ReadAloudView()
                case 3: QuizView()
                case 4: TrophyView()
                case 6: CourseMapView()
                case 7: BlendView()
                case 8: TestView()
                default: HomeView(tab: $tab)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 底栏只在拼音首页显示；进入学习子页面自动隐藏，不挡内容
            if tab == 0 {
                tabBar
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay(alignment: .topLeading) {
            HStack(spacing: 8) {
                topCapsule(icon: "chevron.left", label: "爱学习", action: back)
                if tab != 0 {
                    topCapsule(icon: "house.fill", label: "首页") {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { tab = 0 }
                    }
                }
            }
            .padding(.leading, 16)
            .padding(.top, 10)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: tab)
    }

    private func topCapsule(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                Text(label)
            }
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.ink.opacity(0.75))
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.55), lineWidth: 1))
            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        }
        .buttonStyle(PressScaleStyle())
    }

    private var tabBar: some View {
        HStack(spacing: 2) {
            tabItem(index: 0, icon: "house.fill", label: "首页")
            tabItem(index: 1, icon: "textformat.abc", label: "拼音")
            tabItem(index: 2, icon: "mic.fill", label: "跟读")
            tabItem(index: 3, icon: "pencil.and.list.clipboard", label: "练习")
            tabItem(index: 4, icon: "trophy.fill", label: "奖杯")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.55), lineWidth: 1))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
        .padding(.horizontal, 16)
    }

    private func tabItem(index: Int, icon: String, label: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { tab = index }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(label)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
            }
            .foregroundStyle(tab == index ? .white : Theme.ink.opacity(0.6))
            .frame(maxWidth: .infinity, minHeight: 42)
            .background(tab == index ? Theme.orange : .clear, in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}
