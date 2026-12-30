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
            } else {
                ModuleHomeView(openPinyin: { module = "pinyin" },
                               openMath: { module = "math" })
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
                               subtitle: "拼音乐园 · 跟读闯关 · 练习 · 小游戏",
                               color: Theme.blue, badge: "开始学习")
                }
                .buttonStyle(PressScaleStyle())

                if !Speaker.hasEnhancedVoice {
                    Text("小提示：到「设置 → 辅助功能 → 朗读内容 → 声音」下载中文增强语音，朗读会更清楚好听。")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 10)
                }

                Button(action: openMath) {
                    moduleCard(emoji: "🔢", title: "数学",
                               subtitle: "数学小练习 · 15 种题型 · 错题本",
                               color: Theme.green, badge: "开始学习")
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
                case 5: GamesView()
                default: HomeView(tab: $tab)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 10) {
                HStack {
                    Button(action: back) {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                            Text("爱学习")
                        }
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.75))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                    }
                    .buttonStyle(PressScaleStyle())
                    Spacer()
                }
                .padding(.horizontal, 20)

                tabBar
            }
            .padding(.bottom, 14)
        }
    }

    private var tabBar: some View {
        HStack(spacing: 4) {
            tabItem(index: 0, icon: "house.fill", label: "首页")
            tabItem(index: 1, icon: "textformat.abc", label: "拼音")
            tabItem(index: 2, icon: "mic.fill", label: "跟读")
            tabItem(index: 3, icon: "pencil.and.list.clipboard", label: "练习")
            tabItem(index: 5, icon: "gamecontroller.fill", label: "游戏")
            tabItem(index: 4, icon: "trophy.fill", label: "奖杯")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.55), lineWidth: 1))
        .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
        .padding(.horizontal, 20)
    }

    private func tabItem(index: Int, icon: String, label: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { tab = index }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                Text(label)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
            .foregroundStyle(tab == index ? .white : Theme.ink.opacity(0.6))
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(tab == index ? Theme.orange : .clear, in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}
