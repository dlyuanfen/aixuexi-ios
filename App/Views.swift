import SwiftUI

enum Theme {
    static let cream = Color(red: 1.0, green: 0.973, blue: 0.902)
    static let sky = Color(red: 0.941, green: 0.973, blue: 1.0)
    static let orange = Color(red: 1.0, green: 0.667, blue: 0.247)
    static let green = Color(red: 0.353, green: 0.784, blue: 0.471)
    static let blue = Color(red: 0.275, green: 0.51, blue: 0.863)
    static let pink = Color(red: 1.0, green: 0.42, blue: 0.62)
    static let purple = Color(red: 0.55, green: 0.45, blue: 0.95)
    static let ink = Color(red: 0.235, green: 0.196, blue: 0.157)
    static let candy: [Color] = [orange, green, blue, pink, purple,
                                 Color(red: 0.98, green: 0.75, blue: 0.25),
                                 Color(red: 0.25, green: 0.78, blue: 0.78)]
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

struct ConfettiPiece: Identifiable {
    let id: Int
    let x: CGFloat
    let color: Color
    let delay: Double
    let size: CGFloat
    let fallY: CGFloat
}

struct ConfettiView: View {
    @State private var animate = false
    private let pieces: [ConfettiPiece] = ConfettiView.makePieces()

    private static func makePieces() -> [ConfettiPiece] {
        var result: [ConfettiPiece] = []
        for i in 0..<36 {
            let x: CGFloat = CGFloat((i * 37) % 360) - 180
            let color: Color = Theme.candy[i % Theme.candy.count]
            let delay: Double = Double(i % 7) * 0.05
            let size: CGFloat = CGFloat(10 + (i % 4) * 5)
            let fallY: CGFloat = CGFloat(120 + (i * 53) % 200)
            result.append(ConfettiPiece(id: i, x: x, color: color,
                                        delay: delay, size: size, fallY: fallY))
        }
        return result
    }

    var body: some View {
        ZStack {
            ForEach(pieces) { piece in
                Circle()
                    .fill(piece.color)
                    .frame(width: piece.size, height: piece.size)
                    .offset(x: animate ? piece.x : 0,
                            y: animate ? piece.fallY : -160)
                    .opacity(animate ? 0 : 1)
                    .animation(.easeOut(duration: 1.4).delay(piece.delay), value: animate)
            }
        }
        .allowsHitTesting(false)
        .onAppear { animate = true }
    }
}

struct BigButton: View {
    let title: String
    let systemImage: String
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.system(size: 26, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(color, in: Capsule())
            .shadow(color: color.opacity(0.35), radius: 10, y: 5)
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @Binding var tab: Int

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("拼音小达人")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.orange)
                    Text("⭐ 已经得了 \(store.stars) 颗星")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .padding(.top, 24)

                entryCard(emoji: "🗺️", title: "拼音课程", subtitle: "63 课课程地图，认读练拼一步步学",
                          color: Theme.orange) { tab = 6 }
                entryCard(emoji: "🧩", title: "拼读小课堂", subtitle: "声母韵母拼一拼，拼读表点读",
                          color: Theme.purple) { tab = 7 }
                entryCard(emoji: "📝", title: "拼音测验", subtitle: "单元测验和综合测验，成绩单记下来",
                          color: Theme.pink) { tab = 8 }
                entryCard(emoji: "🔤", title: "拼音乐园", subtitle: "声母、韵母、整体认读，点一点就发音",
                          color: Theme.blue) { tab = 1 }
                entryCard(emoji: "🎤", title: "跟读闯关", subtitle: "听一听，再大声读出来，读对有表扬",
                          color: Theme.green) { tab = 2 }
                entryCard(emoji: "✏️", title: "拼音小练习", subtitle: "看图选、听音选、拼一拼、声调侦探",
                          color: Theme.pink) { tab = 3 }
                entryCard(emoji: "🎮", title: "小游戏乐园", subtitle: "拼音和数学共 12 个游戏，边玩边学",
                          color: Theme.purple) { tab = 5 }
                entryCard(emoji: "🏆", title: "奖杯墙", subtitle: "星星、徽章都在这里",
                          color: Theme.orange) { tab = 4 }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 96)
        }
        .background(Theme.cream)
    }

    private func entryCard(emoji: String, title: String, subtitle: String,
                           color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Text(emoji).font(.system(size: 52))
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(subtitle)
                        .font(.system(size: 17, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.title3.bold())
                    .foregroundStyle(color)
            }
            .padding(22)
            .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: color.opacity(0.18), radius: 14, y: 6)
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct LearnView: View {
    @State private var selected: PinyinCard?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                header
                section(title: "声母", cards: Curriculum.initials)
                section(title: "单韵母", cards: Curriculum.singleFinals)
                section(title: "复韵母", cards: Curriculum.compoundFinals)
                section(title: "鼻韵母", cards: Curriculum.nasalFinals)
                section(title: "整体认读", cards: Curriculum.wholeSyllables)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(Theme.sky)
        .sheet(item: $selected) { card in
            CardDetailView(card: card)
                .presentationDetents([.medium])
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("拼音乐园")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text("点一点卡片，听听它怎么读")
                .font(.system(size: 18, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.6))
        }
        .padding(.top, 20)
    }

    private func section(title: String, cards: [PinyinCard]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 14)], spacing: 14) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    Button {
                        Speaker.shared.speak(card.spokenText, slow: true)
                        selected = card
                    } label: {
                        VStack(spacing: 6) {
                            Text(card.emoji).font(.system(size: 30))
                            Text(card.symbol)
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.candy[index % Theme.candy.count])
                            Text(card.example)
                                .font(.system(size: 17, design: .rounded))
                                .foregroundStyle(Theme.ink.opacity(0.65))
                        }
                        .frame(maxWidth: .infinity, minHeight: 118)
                        .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
        }
    }
}

struct CardDetailView: View {
    let card: PinyinCard
    @State private var blendActive = -1
    var body: some View {
        VStack(spacing: 18) {
            Text(card.emoji).font(.system(size: 72))
            Text(card.symbol)
                .font(.system(size: 84, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text("\(card.example)  \(card.examplePinyin)")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(card.hint)
                .font(.system(size: 20, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.65))
            BlendStripView(segments: BlendSpeech.segments(pinyin: card.examplePinyin,
                                                          hanzi: card.example),
                           activeIndex: blendActive, color: Theme.blue)
            BigButton(title: "慢慢拼读", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                Speaker.shared.speakSegments(
                    BlendSpeech.segments(pinyin: card.examplePinyin, hanzi: card.example)
                ) { blendActive = $0 }
            }
            .padding(.horizontal, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream)
    }
}
