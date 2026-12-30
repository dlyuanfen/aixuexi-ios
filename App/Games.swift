import SwiftUI

// MARK: - 小游戏入口

struct GamesView: View {
    @EnvironmentObject var store: Store
    @State private var playing: String?

    private let pinyinNewGames: [NewGame] = [.pinyinFish, .pinyinTrain, .toneRocket, .pinyinApple, .pinyinMemory]
    private let mathNewGames: [NewGame] = [.mathMole, .mathBalloon, .mathFish, .makeTen, .compareArena]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("小游戏乐园")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.purple)
                    Text("⭐ 已经得了 \(store.stars) 颗星 · 一共 12 个游戏")
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .padding(.top, 20)

                sectionTitle("🔤 拼音游戏", color: Theme.blue)
                gameCard(emoji: "🐹", title: "拼音打地鼠",
                         subtitle: "听发音，敲中正确的拼音地鼠，60 秒挑战！",
                         color: Theme.green) { playing = "mole" }
                gameCard(emoji: "🎈", title: "拼音气球",
                         subtitle: "听发音，点破正确的拼音气球，60 秒挑战！",
                         color: Theme.pink) { playing = "balloon" }
                ForEach(pinyinNewGames) { game in
                    gameCard(emoji: game.emoji, title: game.title,
                             subtitle: game.subtitle + "，60 秒挑战！",
                             color: game.color) { playing = game.rawValue }
                }

                sectionTitle("🔢 数学游戏", color: Theme.green)
                ForEach(mathNewGames) { game in
                    gameCard(emoji: game.emoji, title: game.title,
                             subtitle: game.subtitle + "，60 秒挑战！",
                             color: game.color) { playing = game.rawValue }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(Theme.cream)
        .fullScreenCover(item: Binding(
            get: { playing.map { GameKind(id: $0) } },
            set: { playing = $0?.id }
        )) { kind in
            gameView(kind.id)
                .environmentObject(store)
        }
    }

    @ViewBuilder
    private func gameView(_ id: String) -> some View {
        if id == "mole" {
            WhackMoleView { playing = nil }
        } else if id == "balloon" {
            BalloonGameView { playing = nil }
        } else if id == NewGame.pinyinMemory.rawValue {
            PinyinMemoryView { playing = nil }
        } else if let game = NewGame(rawValue: id) {
            TimedChoiceGameView(game: game) { playing = nil }
        } else {
            WhackMoleView { playing = nil }
        }
    }

    private func sectionTitle(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 27, weight: .heavy, design: .rounded))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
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

struct GameHeader: View {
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

// MARK: - 拼音气球

struct BalloonGameView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void

    private struct Balloon: Identifiable {
        let id = UUID()
        let pinyin: String
        let isTarget: Bool
        var x: CGFloat          // 0...1 横向位置
        var progress: CGFloat   // 0 底部 → 1 顶部
        let speed: CGFloat      // 每秒进度
        let colorIndex: Int
        var popped = false
        var shake: CGFloat = 0
    }

    @State private var target: ReadItem?
    @State private var balloons: [Balloon] = []
    @State private var score = 0
    @State private var hits = 0
    @State private var timeLeft = 60
    @State private var running = false
    @State private var finished = false
    @State private var earnedStars = 0
    @State private var feedback = ""
    @State private var showConfetti = false
    @State private var spawnCountdown: Double = 0
    @State private var timer: Timer?
    @State private var secondTimer: Timer?

    private let pool = Curriculum.readItems.filter { $0.level == 1 }

    var body: some View {
        VStack(spacing: 14) {
            GameHeader(title: "拼音气球", color: Theme.pink, close: close)

            HStack(spacing: 14) {
                pill("⏰ \(timeLeft) 秒", color: Theme.orange)
                pill("🏆 \(score) 分", color: Theme.blue)
                pill("⭐ \(store.stars)", color: Theme.purple)
            }

            if finished {
                resultCard
                Spacer()
            } else {
                VStack(spacing: 6) {
                    Text(target.map { "\($0.emoji) 点破「\($0.hanzi)」的气球！" } ?? "准备好了吗？")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    if !feedback.isEmpty {
                        Text(feedback)
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.orange)
                    }
                }
                .frame(minHeight: 76)

                playField
                    .padding(.horizontal, 16)

                if !running {
                    BigButton(title: "开始游戏", systemImage: "play.fill", color: Theme.pink) {
                        startGame()
                    }
                    .padding(.horizontal, 20)
                } else {
                    BigButton(title: "再听一遍", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                        if let target { Speaker.shared.speak(target.hanzi, slow: true) }
                    }
                    .padding(.horizontal, 20)
                }
                Spacer(minLength: 8)
            }
        }
        .background(Theme.sky)
        .overlay { if showConfetti { ConfettiView() } }
        .onDisappear {
            timer?.invalidate()
            secondTimer?.invalidate()
        }
    }

    private var playField: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.sky, .white],
                                         startPoint: .top, endPoint: .bottom))
                ForEach(balloons) { balloon in
                    balloonView(balloon)
                        .position(x: balloon.x * geo.size.width,
                                  y: geo.size.height * (1 - balloon.progress))
                }
            }
            .clipped()
        }
        .frame(maxHeight: .infinity)
    }

    private func balloonView(_ balloon: Balloon) -> some View {
        let color = Theme.candy[balloon.colorIndex % Theme.candy.count]
        return Button {
            tapBalloon(balloon.id)
        } label: {
            VStack(spacing: 0) {
                ZStack {
                    Ellipse()
                        .fill(color)
                        .frame(width: 92, height: 108)
                        .shadow(color: color.opacity(0.4), radius: 8, y: 5)
                    Ellipse()
                        .fill(.white.opacity(0.35))
                        .frame(width: 26, height: 40)
                        .offset(x: -22, y: -26)
                    Text(balloon.popped ? "💥" : balloon.pinyin)
                        .font(.system(size: balloon.popped ? 44 : 24,
                                      weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                Triangle()
                    .fill(color)
                    .frame(width: 14, height: 10)
                Rectangle()
                    .fill(Theme.ink.opacity(0.35))
                    .frame(width: 2, height: 34)
            }
            .scaleEffect(balloon.popped ? 1.5 : 1)
            .opacity(balloon.popped ? 0 : 1)
            .offset(x: balloon.shake)
        }
        .buttonStyle(.plain)
    }

    private struct Triangle: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.closeSubpath()
            return path
        }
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

    private var resultCard: some View {
        VStack(spacing: 16) {
            Text("🎈").font(.system(size: 84))
            Text("时间到！")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("点破 \(hits) 个气球，得 \(score) 分")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text("奖励 \(earnedStars) 颗星 ⭐")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.orange)
            BigButton(title: "再玩一次", systemImage: "arrow.counterclockwise", color: Theme.pink) {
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

    // MARK: 游戏逻辑

    private func startGame() {
        score = 0
        hits = 0
        timeLeft = 60
        finished = false
        running = true
        feedback = ""
        balloons = []
        spawnCountdown = 0
        nextTarget()
        timer?.invalidate()
        secondTimer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            Task { @MainActor in step() }
        }
        secondTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in tickSecond() }
        }
    }

    private func tickSecond() {
        guard running else { return }
        timeLeft -= 1
        if timeLeft <= 0 { finishGame() }
    }

    /// 难度：时间越少，气球越快、生成越密
    private var difficulty: Double { Double(60 - timeLeft) / 60 }

    private func step() {
        guard running else { return }
        let dt: CGFloat = 0.05
        let speedBoost = CGFloat(1 + difficulty * 0.9)
        for i in balloons.indices {
            balloons[i].progress += balloons[i].speed * speedBoost * dt
        }
        let before = balloons.count
        balloons.removeAll { $0.progress > 1.08 && !$0.popped }
        if balloons.count != before, !balloons.contains(where: { $0.isTarget && !$0.popped }) {
            // 目标气球飘走了，不扣分，再放一个
            spawnBalloon(isTarget: true)
        }
        spawnCountdown -= 0.05
        let maxBalloons = 4 + Int(difficulty * 4)
        if spawnCountdown <= 0, balloons.count < maxBalloons {
            spawnBalloon(isTarget: false)
            spawnCountdown = 1.1 - difficulty * 0.55
        }
    }

    private func spawnBalloon(isTarget: Bool) {
        guard let target else { return }
        let pinyin: String
        if isTarget {
            pinyin = target.pinyin
        } else if let variant = QuizFactory.toneVariant(of: target.pinyin),
                  variant != target.pinyin, Bool.random() {
            pinyin = variant
        } else {
            pinyin = pool.randomElement()?.pinyin ?? target.pinyin
            if pinyin == target.pinyin { return }
        }
        balloons.append(Balloon(
            pinyin: pinyin,
            isTarget: isTarget,
            x: CGFloat.random(in: 0.14...0.86),
            progress: -0.05,
            speed: CGFloat.random(in: 0.055...0.085),
            colorIndex: Int.random(in: 0..<Theme.candy.count)
        ))
    }

    private func nextTarget() {
        guard let newTarget = pool.randomElement() else { return }
        target = newTarget
        balloons.removeAll()
        spawnBalloon(isTarget: true)
        spawnBalloon(isTarget: false)
        spawnBalloon(isTarget: false)
        Speaker.shared.speak(newTarget.hanzi, slow: true)
    }

    private func tapBalloon(_ id: UUID) {
        guard running, let index = balloons.firstIndex(where: { $0.id == id }),
              !balloons[index].popped else { return }
        if balloons[index].isTarget {
            hits += 1
            score += 10
            feedback = "点破啦！+10 分 🎉"
            Speaker.shared.speak("对啦！")
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                balloons[index].popped = true
            }
            showConfetti = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { showConfetti = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                if running { nextTarget() }
            }
        } else {
            feedback = "哎呀，这个不是，再找找 👀"
            withAnimation(.spring(response: 0.12, dampingFraction: 0.25)) {
                balloons[index].shake = 12
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                if let i = balloons.firstIndex(where: { $0.id == id }) {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.4)) {
                        balloons[i].shake = 0
                    }
                }
            }
        }
    }

    private func finishGame() {
        running = false
        finished = true
        timer?.invalidate()
        secondTimer?.invalidate()
        balloons = []
        earnedStars = max(1, hits / 2)
        store.addStars(earnedStars)
        showConfetti = true
        Speaker.shared.speak("游戏结束，你点破了\(hits)个气球，真棒！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { showConfetti = false }
    }
}
