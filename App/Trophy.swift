import SwiftUI

struct TrophyView: View {
    @EnvironmentObject var store: Store

    private var badges: [(String, String, Bool)] {
        [
            ("🌱", "拼音新星\n读对 1 个", store.completedReadIDs.count >= 1),
            ("⭐", "星星收藏家\n50 颗星", store.stars >= 50),
            ("🎤", "跟读小达人\n读对 20 个", store.completedReadIDs.count >= 20),
            ("✏️", "练习小能手\n做对 30 题", store.quizCorrect >= 30),
            ("🔥", "坚持学习\n连续 3 天", store.streakDays >= 3),
            ("🏆", "拼音冠军\n读对 50 个", store.completedReadIDs.count >= 50),
            ("🔢", "数学小达人\n做对 30 题", store.mathCorrect >= 30),
        ]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("奖杯墙")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.purple)
                    .padding(.top, 20)

                VStack(spacing: 10) {
                    Text("🏆").font(.system(size: 88))
                    Text("\(store.stars) 颗星")
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.orange)
                }
                .frame(maxWidth: .infinity)
                .padding(28)
                .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
                .shadow(color: Theme.purple.opacity(0.16), radius: 16, y: 8)

                HStack(spacing: 14) {
                    statCard(emoji: "🎤", value: "\(store.completedReadIDs.count)", label: "跟读读对")
                    statCard(emoji: "✏️", value: store.accuracyText, label: "练习正确率")
                    statCard(emoji: "🔥", value: "\(store.streakDays) 天", label: "连续学习")
                }

                Text("我的徽章")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(Array(badges.enumerated()), id: \.offset) { _, badge in
                        VStack(spacing: 8) {
                            Text(badge.0)
                                .font(.system(size: 48))
                                .opacity(badge.2 ? 1 : 0.25)
                                .grayscale(badge.2 ? 0 : 1)
                            Text(badge.1)
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.ink.opacity(badge.2 ? 0.85 : 0.4))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 132)
                        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                    }
                }

                if !store.wrongItemIDs.isEmpty {
                    Text("错题本里有 \(store.wrongItemIDs.count) 个，做练习时会先练它们哦！")
                        .font(.system(size: 18, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .background(Theme.cream)
    }

    private func statCard(emoji: String, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Text(emoji).font(.system(size: 36))
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(label)
                .font(.system(size: 15, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.6))
        }
        .frame(maxWidth: .infinity, minHeight: 122)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}
