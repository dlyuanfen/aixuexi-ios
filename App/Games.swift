import SwiftUI

// MARK: - 小游戏入口

struct GamesView: View {
    @EnvironmentObject var store: Store
    @State private var playing: String? // "mole" / "memory"

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("拼音小游戏")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.purple)
                    Text("⭐ 已经得了 \(store.stars) 颗星")
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .padding(.top, 20)

                gameCard(emoji: "🐹", title: "拼音打地鼠",
                         subtitle: "听发音，敲中正确的拼音地鼠，60 秒挑战！",
                         color: Theme.green) { playing = "mole" }
                gameCard(emoji: "🃏", title: "拼音找朋友",
                         subtitle: "翻牌配对，汉字和它的拼音是一对好朋友",
                         color: Theme.pink) { playing = "memory" }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .background(Theme.cream)
        .fullScreenCover(item: Binding(
            get: { playing.map { GameKind(id: $0) } },
            set: { playing = $0?.id }
        )) { kind in
            if kind.id == "mole" {
                WhackMoleView { playing = nil }
                    .environmentObject(store)
            } else {
                MemoryMatchView { playing = nil }
                    .environmentObject(store)
            }
        }
    }

    private struct GameKind: Identifiable { let id: String }

    private func gameCard(emoji: String, title: String, subtitle: String,
                          color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Text(emoji).font(.system(size: 56))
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
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(color)
            }
            .padding(24)
            .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: color.opacity(0.2), radius: 14, y: 6)
        }
        .buttonStyle(PressScaleStyle())
    }
}

private struct GameHeader: View {
    let title: String
    let color: Color
    let close: () -> Void
    var body: some View {
        HStack {
            Button(action: close) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                    Text("小游戏")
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
            Text(title)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(color)
            Spacer()
            Color.clear.frame(width: 96, height: 1)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }
}

// MARK: - 拼音打地鼠

struct WhackMoleView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void

    @State private var target: ReadItem?
    @State private var holes: [String?] = Array(repeating: nil, count: 9) // 每洞拼音
    @State private var score = 0
    @State private var hits = 0
    @State private var timeLeft = 60
    @State private var running = false
    @State private var finished = false
    @State private var earnedStars = 0
    @State private var feedback = ""
    @State private var showConfetti = false
    @State private var timer: Timer?

    private let pool = Curriculum.readItems.filter { $0.level <= 2 }

    var body: some View {
        VStack(spacing: 18) {
            GameHeader(title: "拼音打地鼠", color: Theme.green, close: close)

            HStack(spacing: 14) {
                pill("⏰ \(timeLeft) 秒", color: Theme.orange)
                pill("🏆 \(score) 分", color: Theme.blue)
                pill("⭐ \(store.stars)", color: Theme.purple)
            }

            if finished {
                resultCard
            } else {
                VStack(spacing: 10) {
                    Text(target.map { "\($0.emoji) 敲中「\($0.hanzi)」的拼音！" } ?? "准备好了吗？")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    if !feedback.isEmpty {
                        Text(feedback)
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.orange)
                    }
                }
                .frame(minHeight: 84)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3),
                          spacing: 14) {
                    ForEach(0..<9, id: \.self) { index in
                        holeView(index)
                    }
                }
                .padding(.horizontal, 20)

                if !running {
                    BigButton(title: "开始游戏", systemImage: "play.fill", color: Theme.green) {
                        startGame()
                    }
                    .padding(.horizontal, 20)
                } else {
                    BigButton(title: "再听一遍", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                        if let target { Speaker.shared.speak(target.hanzi, slow: true) }
                    }
                    .padding(.horizontal, 20)
                }
            }
            Spacer()
        }
        .background(Theme.sky)
        .overlay { if showConfetti { ConfettiView() } }
        .onDisappear { timer?.invalidate() }
    }

    private func pill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(color, in: Capsule())
            .shadow(color: color.opacity(0.35), radius: 8, y: 4)
    }

    private func holeView(_ index: Int) -> some View {
        Button {
            tapHole(index)
        } label: {
            ZStack {
                Ellipse()
                    .fill(Color(red: 0.55, green: 0.38, blue: 0.24))
                    .frame(height: 34)
                    .offset(y: 34)
                if let pinyin = holes[index] {
                    VStack(spacing: 2) {
                        Text("🐹").font(.system(size: 44))
                        Text(pinyin)
                            .font(.system(size: 21, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(.white, in: Capsule())
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 112)
            .background(Color(red: 0.85, green: 0.95, blue: 0.78),
                        in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .clipped()
        }
        .buttonStyle(PressScaleStyle())
    }

    private var resultCard: some View {
        VStack(spacing: 16) {
            Text("🎉").font(.system(size: 84))
            Text("时间到！")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("敲中 \(hits) 只地鼠，得 \(score) 分")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text("奖励 \(earnedStars) 颗星 ⭐")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.orange)
            BigButton(title: "再玩一次", systemImage: "arrow.counterclockwise", color: Theme.green) {
                startGame()
            }
            BigButton(title: "回小游戏", systemImage: "house.fill", color: Theme.purple) {
                close()
            }
        }
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.green.opacity(0.2), radius: 16, y: 8)
        .padding(.horizontal, 20)
    }

    private func startGame() {
        score = 0
        hits = 0
        timeLeft = 60
        finished = false
        running = true
        feedback = ""
        nextRound()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in tick() }
        }
    }

    private func tick() {
        guard running else { return }
        timeLeft -= 1
        if timeLeft <= 0 {
            finishGame()
        }
    }

    private func finishGame() {
        running = false
        finished = true
        timer?.invalidate()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            holes = Array(repeating: nil, count: 9)
        }
        earnedStars = max(1, hits / 2)
        store.addStars(earnedStars)
        showConfetti = true
        Speaker.shared.speak("游戏结束，你敲中了\(hits)只地鼠，真棒！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { showConfetti = false }
    }

    private func nextRound() {
        guard let newTarget = pool.randomElement() else { return }
        target = newTarget
        var options = [newTarget.pinyin]
        if let variant = QuizFactory.toneVariant(of: newTarget.pinyin), variant != newTarget.pinyin {
            options.append(variant)
        }
        for other in pool.shuffled() where options.count < 4 {
            if other.id != newTarget.id && !options.contains(other.pinyin) {
                options.append(other.pinyin)
            }
        }
        var newHoles: [String?] = Array(repeating: nil, count: 9)
        for (hole, option) in Array(0..<9).shuffled().prefix(options.count).enumerated() {
            newHoles[option] = options[hole]
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            holes = newHoles
        }
        Speaker.shared.speak(newTarget.hanzi, slow: true)
    }

    private func tapHole(_ index: Int) {
        guard running, let target, let pinyin = holes[index] else { return }
        if pinyin == target.pinyin {
            hits += 1
            score += 10
            feedback = "敲中啦！+10 分 🎉"
            Speaker.shared.speak("对啦！")
            nextRound()
        } else {
            score = max(0, score - 2)
            feedback = "哎呀，这只不是，再找找 👀"
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                holes[index] = nil
            }
        }
    }
}

// MARK: - 拼音找朋友（翻牌配对）

struct MemoryMatchView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void

    private struct Card: Identifiable {
        let id = UUID()
        let pairID: String
        let text: String
        let isPinyin: Bool
        var faceUp = false
        var matched = false
    }

    @State private var cards: [Card] = []
    @State private var firstPick: Int?
    @State private var moves = 0
    @State private var matchedPairs = 0
    @State private var finished = false
    @State private var showConfetti = false
    @State private var lockBoard = false

    private let pairCount = 6

    var body: some View {
        VStack(spacing: 18) {
            GameHeader(title: "拼音找朋友", color: Theme.pink, close: close)

            HStack(spacing: 14) {
                Text("🃏 配对 \(matchedPairs) / \(pairCount)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Theme.pink, in: Capsule())
                Text("👆 翻了 \(moves) 次")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Theme.blue, in: Capsule())
            }

            if finished {
                resultCard
            } else {
                Text("翻开两张牌，汉字和拼音配成一对！")
                    .font(.system(size: 21, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3),
                          spacing: 14) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                        cardView(index: index, card: card)
                    }
                }
                .padding(.horizontal, 20)

                BigButton(title: "换一局", systemImage: "shuffle", color: Theme.orange) {
                    startGame()
                }
                .padding(.horizontal, 20)
            }
            Spacer()
        }
        .background(Theme.cream)
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { if cards.isEmpty { startGame() } }
    }

    private func cardView(index: Int, card: Card) -> some View {
        Button {
            tapCard(index)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(card.matched ? Theme.green.opacity(0.25)
                          : card.faceUp ? .white : Theme.purple)
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                if card.faceUp || card.matched {
                    Text(card.text)
                        .font(.system(size: card.isPinyin ? 26 : 40,
                                      weight: .heavy, design: .rounded))
                        .foregroundStyle(card.isPinyin ? Theme.blue : Theme.ink)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .padding(6)
                } else {
                    Text("⭐").font(.system(size: 42))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 112)
            .rotation3DEffect(.degrees(card.faceUp || card.matched ? 0 : 0),
                              axis: (x: 0, y: 1, z: 0))
            .scaleEffect(card.matched ? 0.96 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: card.faceUp)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: card.matched)
        }
        .buttonStyle(PressScaleStyle())
    }

    private var resultCard: some View {
        VStack(spacing: 16) {
            Text("🏆").font(.system(size: 84))
            Text("全部配对成功！")
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("一共翻了 \(moves) 次，奖励 5 颗星 ⭐")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.orange)
                .multilineTextAlignment(.center)
            BigButton(title: "再玩一局", systemImage: "arrow.counterclockwise", color: Theme.pink) {
                startGame()
            }
            BigButton(title: "回小游戏", systemImage: "house.fill", color: Theme.purple) {
                close()
            }
        }
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.pink.opacity(0.2), radius: 16, y: 8)
        .padding(.horizontal, 20)
    }

    private func startGame() {
        let pool = Curriculum.readItems.filter { $0.level <= 2 }
        let picked = Array(pool.shuffled().prefix(pairCount))
        var deck: [Card] = []
        for item in picked {
            deck.append(Card(pairID: item.id, text: "\(item.emoji) \(item.hanzi)", isPinyin: false))
            deck.append(Card(pairID: item.id, text: item.pinyin, isPinyin: true))
        }
        cards = deck.shuffled()
        firstPick = nil
        moves = 0
        matchedPairs = 0
        finished = false
        lockBoard = false
    }

    private func tapCard(_ index: Int) {
        guard !lockBoard, !finished,
              cards.indices.contains(index),
              !cards[index].faceUp, !cards[index].matched else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            cards[index].faceUp = true
        }
        guard let first = firstPick else {
            firstPick = index
            return
        }
        firstPick = nil
        moves += 1
        if cards[first].pairID == cards[index].pairID {
            matchedPairs += 1
            Speaker.shared.speak("配对成功！")
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                cards[first].matched = true
                cards[index].matched = true
            }
            if matchedPairs >= pairCount {
                finished = true
                store.addStars(5)
                showConfetti = true
                Speaker.shared.speak("全部配对成功，你真厉害！")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { showConfetti = false }
            }
        } else {
            lockBoard = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    cards[first].faceUp = false
                    cards[index].faceUp = false
                }
                lockBoard = false
            }
        }
    }
}
