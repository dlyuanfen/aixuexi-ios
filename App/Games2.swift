import SwiftUI

// MARK: - 新增小游戏（拼音 5 个 + 数学 5 个）

enum NewGame: String, Identifiable {
    case pinyinFish, pinyinTrain, toneRocket, pinyinApple, pinyinMemory
    case mathMole, mathBalloon, mathFish, makeTen, compareArena

    var id: String { rawValue }
    var isMath: Bool {
        switch self {
        case .mathMole, .mathBalloon, .mathFish, .makeTen, .compareArena: return true
        default: return false
        }
    }
    var title: String {
        switch self {
        case .pinyinFish: return "拼音钓鱼"
        case .pinyinTrain: return "拼音小火车"
        case .toneRocket: return "声调小火箭"
        case .pinyinApple: return "接拼音苹果"
        case .pinyinMemory: return "拼音记忆翻牌"
        case .mathMole: return "数字打地鼠"
        case .mathBalloon: return "数学气球"
        case .mathFish: return "数字钓鱼"
        case .makeTen: return "凑十苹果篮"
        case .compareArena: return "比大小擂台"
        }
    }
    var emoji: String {
        switch self {
        case .pinyinFish: return "🎣"
        case .pinyinTrain: return "🚂"
        case .toneRocket: return "🚀"
        case .pinyinApple: return "🍎"
        case .pinyinMemory: return "🃏"
        case .mathMole: return "🐹"
        case .mathBalloon: return "🎈"
        case .mathFish: return "🐠"
        case .makeTen: return "🧺"
        case .compareArena: return "🏆"
        }
    }
    var subtitle: String {
        switch self {
        case .pinyinFish: return "听发音，钓起带正确拼音的小鱼"
        case .pinyinTrain: return "听发音，点对车厢让火车出发"
        case .toneRocket: return "听一听是第几声，选对火箭升空"
        case .pinyinApple: return "听发音，接住带正确拼音的苹果"
        case .pinyinMemory: return "翻开卡片，把拼音和汉字配成一对"
        case .mathMole: return "算一算，敲中答案正确的地鼠"
        case .mathBalloon: return "算一算，点破答案正确的气球"
        case .mathFish: return "捞起算出来等于目标数的鱼"
        case .makeTen: return "再放几个苹果，正好凑成 10 个"
        case .compareArena: return "两个数字比一比，点更大的那个"
        }
    }
    var color: Color {
        switch self {
        case .pinyinFish, .mathFish: return Theme.blue
        case .pinyinTrain, .makeTen: return Theme.orange
        case .toneRocket, .compareArena: return Theme.purple
        case .pinyinApple, .mathBalloon: return Theme.pink
        case .pinyinMemory: return Theme.candy[5]
        case .mathMole: return Theme.green
        }
    }
    var intro: String {
        switch self {
        case .pinyinFish: return "拼音钓鱼。听一听，点带正确拼音的小鱼，把它钓上来。"
        case .pinyinTrain: return "拼音小火车。听一听，点带正确拼音的车厢，火车就出发啦。"
        case .toneRocket: return "声调小火箭。听一听是第几声，选对了火箭就升空。"
        case .pinyinApple: return "接拼音苹果。听一听，点带正确拼音的苹果，接住它。"
        case .pinyinMemory: return "拼音记忆翻牌。翻开两张卡片，把拼音和汉字配成一对。"
        case .mathMole: return "数字打地鼠。算一算，敲中答案正确的地鼠。"
        case .mathBalloon: return "数学气球。算一算，点破答案正确的气球。"
        case .mathFish: return "数字钓鱼。看一看目标数，捞起算出来等于它的鱼。"
        case .makeTen: return "凑十苹果篮。想一想，再放几个苹果，正好凑成十个。"
        case .compareArena: return "比大小擂台。两个数字比一比，点更大的那个。"
        }
    }
    var tileEmoji: String {
        switch self {
        case .pinyinFish, .mathFish: return "🐠"
        case .pinyinTrain: return "🚃"
        case .toneRocket: return "🚀"
        case .pinyinApple, .makeTen: return "🍎"
        case .mathMole: return "🐹"
        case .mathBalloon: return "🎈"
        case .compareArena: return "⭐"
        case .pinyinMemory: return "🃏"
        }
    }
}

struct GameRound {
    let key: String
    let prompt: String
    let speak: String
    let options: [String]
    let answer: String
}

enum GameFactory {
    private static var pinyinPool: [ReadItem] {
        Curriculum.readItems.filter { $0.level == 1 }
    }

    /// 洗牌袋：优先出本局没出过的题，出完一轮才允许重复
    static func round(for game: NewGame, seen: Set<String>) -> GameRound {
        var last = make(game)
        var attempts = 0
        while seen.contains(last.key) && attempts < 40 {
            last = make(game)
            attempts += 1
        }
        return last
    }

    private static func make(_ game: NewGame) -> GameRound {
        switch game {
        case .pinyinFish, .pinyinTrain, .pinyinApple:
            return pinyinRound(game)
        case .toneRocket:
            return toneRound()
        case .mathMole:
            return arithmeticRound(game, maxSum: 10)
        case .mathBalloon:
            return arithmeticRound(game, maxSum: 20)
        case .mathFish:
            return mathFishRound()
        case .makeTen:
            return makeTenRound()
        case .compareArena:
            return compareRound()
        case .pinyinMemory:
            return pinyinRound(game)
        }
    }

    private static func pinyinRound(_ game: NewGame) -> GameRound {
        let pool = pinyinPool
        let target = pool.randomElement() ?? pool[0]
        var options: [String] = [target.pinyin]
        if let variant = QuizFactory.toneVariant(of: target.pinyin),
           variant != target.pinyin {
            options.append(variant)
        }
        for other in pool.shuffled() where options.count < 4 {
            if other.id != target.id && !options.contains(other.pinyin) {
                options.append(other.pinyin)
            }
        }
        let verb: String
        switch game {
        case .pinyinFish: verb = "钓起"
        case .pinyinTrain: verb = "点对车厢："
        default: verb = "接住"
        }
        return GameRound(
            key: "\(game.rawValue)-\(target.id)",
            prompt: "\(target.emoji) \(verb)「\(target.hanzi)」的拼音！",
            speak: target.hanzi,
            options: options.shuffled(),
            answer: target.pinyin)
    }

    /// 同一个音节的四种声调写法
    static func toneVariants(of pinyin: String) -> [String] {
        let groups: [[Character]] = [
            ["ā", "á", "ǎ", "à"], ["ē", "é", "ě", "è"],
            ["ī", "í", "ǐ", "ì"], ["ō", "ó", "ǒ", "ò"],
            ["ū", "ú", "ǔ", "ù"], ["ǖ", "ǘ", "ǚ", "ǜ"]
        ]
        let chars = Array(pinyin)
        for (index, ch) in chars.enumerated() {
            for group in groups where group.contains(ch) {
                return group.map { replacement in
                    var copy = chars
                    copy[index] = replacement
                    return String(copy)
                }
            }
        }
        return []
    }

    private static func toneRound() -> GameRound {
        let pool = pinyinPool.filter { toneVariants(of: $0.pinyin).count == 4 }
        let target = pool.randomElement() ?? pinyinPool[0]
        let options = toneVariants(of: target.pinyin)
        return GameRound(
            key: "tone-\(target.id)",
            prompt: "\(target.emoji)「\(target.hanzi)」是哪个声调？选对火箭升空！",
            speak: target.hanzi,
            options: options.isEmpty ? [target.pinyin] : options.shuffled(),
            answer: target.pinyin)
    }

    private static func numberOptions(answer: Int, count: Int = 4) -> [String] {
        var set: Set<Int> = [answer]
        var guardCount = 0
        while set.count < count && guardCount < 60 {
            guardCount += 1
            let delta = Int.random(in: 1...3) * (Bool.random() ? 1 : -1)
            let candidate = answer + delta
            if candidate >= 0 && candidate <= 99 { set.insert(candidate) }
        }
        return set.map { String($0) }.shuffled()
    }

    private static func arithmeticRound(_ game: NewGame, maxSum: Int) -> GameRound {
        let isAdd = Bool.random()
        let a: Int
        let b: Int
        let answer: Int
        let symbol: String
        if isAdd {
            a = Int.random(in: 2...max(3, maxSum - 2))
            b = Int.random(in: 1...max(1, maxSum - a))
            answer = a + b
            symbol = "+"
        } else {
            a = Int.random(in: 3...maxSum)
            b = Int.random(in: 1...(a - 1))
            answer = a - b
            symbol = "-"
        }
        let prompt = "\(a) \(symbol) \(b) = ?"
        return GameRound(
            key: "\(game.rawValue)-\(prompt)",
            prompt: prompt,
            speak: "\(a)\(isAdd ? "加" : "减")\(b)等于几",
            options: numberOptions(answer: answer),
            answer: String(answer))
    }

    private static func expression(for value: Int) -> String {
        if value >= 2 && Bool.random() {
            let a = Int.random(in: 1...(value - 1))
            return "\(a) + \(value - a)"
        }
        let b = Int.random(in: 1...9)
        return "\(value + b) - \(b)"
    }

    private static func mathFishRound() -> GameRound {
        let target = Int.random(in: 3...18)
        var options: [String] = [expression(for: target)]
        var usedValues: Set<Int> = [target]
        var guardCount = 0
        while options.count < 4 && guardCount < 60 {
            guardCount += 1
            let delta = Int.random(in: 1...4) * (Bool.random() ? 1 : -1)
            let value = target + delta
            if value >= 1 && !usedValues.contains(value) {
                usedValues.insert(value)
                options.append(expression(for: value))
            }
        }
        return GameRound(
            key: "mathFish-\(target)-\(options.joined(separator: ","))",
            prompt: "🎯 捞起等于 \(target) 的鱼！",
            speak: "捞起等于\(target)的鱼",
            options: options.shuffled(),
            answer: options.first ?? "")
    }

    private static func makeTenRound() -> GameRound {
        let n = Int.random(in: 1...9)
        let apples = String(repeating: "🍎", count: n)
        return GameRound(
            key: "makeTen-\(n)",
            prompt: "\(apples)\n篮子里有 \(n) 个，再放几个凑成 10 个？",
            speak: "篮子里有\(n)个苹果，再放几个，正好凑成十个",
            options: numberOptions(answer: 10 - n),
            answer: String(10 - n))
    }

    private static func compareRound() -> GameRound {
        var a = Int.random(in: 3...50)
        var b = Int.random(in: 3...50)
        while b == a { b = Int.random(in: 3...50) }
        if Bool.random() { swap(&a, &b) }
        let answer = max(a, b)
        return GameRound(
            key: "compare-\(a)-\(b)",
            prompt: "🏆 点一点更大的数字！",
            speak: "\(a)和\(b)，哪个更大",
            options: [String(a), String(b)],
            answer: String(answer))
    }
}

// MARK: - 通用限时点选游戏

struct TimedChoiceGameView: View {
    @EnvironmentObject var store: Store
    let game: NewGame
    let close: () -> Void

    @State private var round: GameRound?
    @State private var seenKeys: Set<String> = []
    @State private var wrongPicks: Set<String> = []
    @State private var score = 0
    @State private var hits = 0
    @State private var timeLeft = 60
    @State private var running = false
    @State private var finished = false
    @State private var earnedStars = 0
    @State private var feedback = ""
    @State private var showConfetti = false
    @State private var locked = false
    @State private var correctPick: String?
    @State private var shakeCounts: [String: Int] = [:]
    @State private var timer: Timer?

    var body: some View {
        VStack(spacing: 16) {
            GameHeader(title: game.title, color: game.color, close: close)

            HStack(spacing: 14) {
                pill("⏰ \(timeLeft) 秒", color: Theme.orange)
                pill("🏆 \(score) 分", color: Theme.blue)
                pill("⭐ \(store.stars)", color: Theme.purple)
            }

            if finished {
                resultCard
            } else {
                VStack(spacing: 8) {
                    Text(round?.prompt ?? game.subtitle)
                        .font(.system(size: 29, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    if !feedback.isEmpty {
                        Text(feedback)
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.orange)
                    }
                }
                .frame(minHeight: 96)
                .padding(.horizontal, 16)

                if let round {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16),
                                        GridItem(.flexible(), spacing: 16)],
                              spacing: 16) {
                        ForEach(Array(round.options.enumerated()), id: \.element) { index, option in
                            optionTile(option, index: index)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                if !running {
                    BigButton(title: "开始游戏", systemImage: "play.fill", color: game.color) {
                        startGame()
                    }
                    .padding(.horizontal, 20)
                } else {
                    BigButton(title: "再听一遍", systemImage: "speaker.wave.2.fill",
                              color: Theme.orange) {
                        if let round { Speaker.shared.speak(round.speak, slow: true) }
                    }
                    .padding(.horizontal, 20)
                }
            }
            Spacer()
        }
        .background { ZStack { game.isMath ? Theme.cream : Theme.sky; FloatingSkyView() } }
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { Speaker.shared.speak(game.intro) }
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

    private func optionTile(_ option: String, index: Int) -> some View {
        let isWrong = wrongPicks.contains(option)
        let isCorrect = correctPick == option
        return Button {
            pick(option)
        } label: {
            VStack(spacing: 6) {
                AnimatedTileEmoji(game: game, index: index,
                                  isCorrectPick: isCorrect, isWrong: isWrong)
                Text(option)
                    .font(.system(size: game == .compareArena ? 44 : 30,
                                  weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.85), in: Capsule())
            }
            .frame(maxWidth: .infinity, minHeight: 140)
            .background(
                LinearGradient(colors: [game.color.opacity(isCorrect ? 0.55 : 0.35),
                                        game.color.opacity(0.14)],
                               startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(isCorrect ? Theme.green : .white.opacity(0.6),
                                  lineWidth: isCorrect ? 4 : 1.5))
            .shadow(color: game.color.opacity(0.22), radius: 10, y: 5)
            .opacity(isWrong ? 0.35 : 1)
            .scaleEffect(isCorrect ? 1.06 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.6), value: isCorrect)
        }
        .buttonStyle(PressScaleStyle())
        .shake(trigger: shakeCounts[option] ?? 0)
        .disabled(isWrong || !running || locked)
    }

    private var resultCard: some View {
        VStack(spacing: 16) {
            Text(game.emoji).font(.system(size: 84))
            Text("时间到！")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("答对 \(hits) 次，得 \(score) 分")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text("奖励 \(earnedStars) 颗星 ⭐")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.orange)
            BigButton(title: "再玩一次", systemImage: "arrow.counterclockwise", color: game.color) {
                startGame()
            }
            BigButton(title: "回小游戏", systemImage: "house.fill", color: Theme.purple) {
                close()
            }
        }
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: game.color.opacity(0.2), radius: 16, y: 8)
        .padding(.horizontal, 20)
    }

    private func startGame() {
        score = 0
        hits = 0
        timeLeft = 60
        finished = false
        running = true
        feedback = ""
        seenKeys = []
        nextRound()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in tick() }
        }
    }

    private func tick() {
        guard running else { return }
        timeLeft -= 1
        if timeLeft <= 0 { finishGame() }
    }

    private func nextRound() {
        let newRound = GameFactory.round(for: game, seen: seenKeys)
        seenKeys.insert(newRound.key)
        round = newRound
        wrongPicks = []
        correctPick = nil
        locked = false
        Speaker.shared.speak(newRound.speak, slow: true)
    }

    private func pick(_ option: String) {
        guard running, !locked, let round else { return }
        if option == round.answer {
            locked = true
            correctPick = option
            hits += 1
            score += 10
            feedback = "对啦！+10 分 🎉"
            Speaker.shared.speak("对啦！")
            showConfetti = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { showConfetti = false }
            // 留一点时间看火箭升空/火车开走/气球爆炸动画
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
                if running { nextRound() }
            }
        } else {
            // 错了不惩罚：这张变淡 + 抖一抖，再找找
            wrongPicks.insert(option)
            shakeCounts[option] = (shakeCounts[option] ?? 0) + 1
            feedback = "哎呀，这个不是，再找找 👀"
            Speaker.shared.speak("再想想")
        }
    }

    private func finishGame() {
        running = false
        finished = true
        timer?.invalidate()
        earnedStars = max(1, hits / 2)
        store.addStars(earnedStars)
        showConfetti = true
        Speaker.shared.speak("游戏结束，你答对了\(hits)次，真棒！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { showConfetti = false }
    }
}

// MARK: - 拼音记忆翻牌

struct PinyinMemoryView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void

    private struct Card: Identifiable {
        let id = UUID()
        let pairID: String
        let face: String      // 拼音或汉字
        let isPinyin: Bool
        var flipped = false
        var matched = false
    }

    @State private var cards: [Card] = []
    @State private var firstPick: UUID?
    @State private var pairsFound = 0
    @State private var score = 0
    @State private var timeLeft = 90
    @State private var running = false
    @State private var finished = false
    @State private var earnedStars = 0
    @State private var feedback = ""
    @State private var showConfetti = false
    @State private var locked = false
    @State private var timer: Timer?

    private let pairCount = 6

    var body: some View {
        VStack(spacing: 16) {
            GameHeader(title: "拼音记忆翻牌", color: Theme.candy[5], close: close)

            HStack(spacing: 14) {
                pill("⏰ \(timeLeft) 秒", color: Theme.orange)
                pill("🃏 \(pairsFound)/\(pairCount) 对", color: Theme.blue)
                pill("⭐ \(store.stars)", color: Theme.purple)
            }

            if finished {
                resultCard
            } else {
                Text(feedback.isEmpty ? "翻开两张，把拼音和汉字配成一对！" : feedback)
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 64)
                    .padding(.horizontal, 16)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3),
                          spacing: 14) {
                    ForEach(cards) { card in
                        cardView(card)
                    }
                }
                .padding(.horizontal, 20)

                if !running {
                    BigButton(title: "开始游戏", systemImage: "play.fill", color: Theme.candy[5]) {
                        startGame()
                    }
                    .padding(.horizontal, 20)
                }
            }
            Spacer()
        }
        .background { ZStack { Theme.sky; FloatingSkyView() } }
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { Speaker.shared.speak(NewGame.pinyinMemory.intro) }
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

    private func cardView(_ card: Card) -> some View {
        let faceUp = card.flipped || card.matched
        return Button {
            flip(card.id)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(card.matched ? Theme.green.opacity(0.3)
                          : (faceUp ? Color.white : Theme.purple))
                    .shadow(color: Theme.purple.opacity(0.25), radius: 8, y: 4)
                if faceUp {
                    VStack(spacing: 2) {
                        Text(card.face)
                            .font(.system(size: card.isPinyin ? 27 : 38,
                                          weight: .heavy, design: .rounded))
                            .foregroundStyle(card.isPinyin ? Theme.purple : Theme.ink)
                        if card.matched {
                            Text("⭐").font(.system(size: 20))
                        }
                    }
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
                        let t = context.date.timeIntervalSinceReferenceDate
                        Text("⭐").font(.system(size: 38))
                            .scaleEffect(CGFloat(1 + 0.14 * sin(t * 3 + Double(card.face.count))))
                            .rotationEffect(.degrees(sin(t * 2 + Double(card.face.count)) * 12))
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 104)
            .rotation3DEffect(.degrees(faceUp ? 180 : 0), axis: (x: 0, y: 1, z: 0),
                              perspective: 0.45)
            .scaleEffect(card.matched ? 1.07 : 1)
            .animation(.spring(response: 0.45, dampingFraction: 0.72), value: faceUp)
            .animation(.spring(response: 0.4, dampingFraction: 0.55), value: card.matched)
        }
        .buttonStyle(PressScaleStyle())
        .disabled(!running || locked || card.flipped || card.matched)
    }

    private var resultCard: some View {
        VStack(spacing: 16) {
            Text("🃏").font(.system(size: 84))
            Text(pairsFound == pairCount ? "全部配对成功！" : "时间到！")
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("找到 \(pairsFound) 对，得 \(score) 分")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text("奖励 \(earnedStars) 颗星 ⭐")
                .font(.system(size: 23, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.orange)
            BigButton(title: "再玩一次", systemImage: "arrow.counterclockwise", color: Theme.candy[5]) {
                startGame()
            }
            BigButton(title: "回小游戏", systemImage: "house.fill", color: Theme.purple) {
                close()
            }
        }
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.candy[5].opacity(0.25), radius: 16, y: 8)
        .padding(.horizontal, 20)
    }

    private func startGame() {
        let pool = Curriculum.readItems.filter { $0.level == 1 }.shuffled()
        var picked: [ReadItem] = []
        var usedPinyin: Set<String> = []
        for item in pool where picked.count < pairCount {
            if !usedPinyin.contains(item.pinyin) {
                usedPinyin.insert(item.pinyin)
                picked.append(item)
            }
        }
        var newCards: [Card] = []
        for item in picked {
            newCards.append(Card(pairID: item.id, face: item.pinyin, isPinyin: true))
            newCards.append(Card(pairID: item.id, face: "\(item.emoji)\(item.hanzi)", isPinyin: false))
        }
        cards = newCards.shuffled()
        firstPick = nil
        pairsFound = 0
        score = 0
        timeLeft = 90
        finished = false
        running = true
        feedback = ""
        locked = false
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in tick() }
        }
    }

    private func tick() {
        guard running else { return }
        timeLeft -= 1
        if timeLeft <= 0 { finishGame() }
    }

    private func flip(_ id: UUID) {
        guard running, !locked,
              let index = cards.firstIndex(where: { $0.id == id }),
              !cards[index].flipped, !cards[index].matched else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            cards[index].flipped = true
        }
        guard let first = firstPick else {
            firstPick = id
            return
        }
        firstPick = nil
        guard let firstIndex = cards.firstIndex(where: { $0.id == first }) else { return }
        if cards[firstIndex].pairID == cards[index].pairID {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.55)) {
                cards[firstIndex].matched = true
                cards[index].matched = true
            }
            pairsFound += 1
            score += 20
            feedback = "配对成功！+20 分 🎉"
            Speaker.shared.speak("对啦！")
            showConfetti = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { showConfetti = false }
            if pairsFound == pairCount {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { finishGame() }
            }
        } else {
            locked = true
            feedback = "不是一对，记住它们的位置 👀"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    if let i = cards.firstIndex(where: { $0.id == first }) { cards[i].flipped = false }
                    if let i = cards.firstIndex(where: { $0.id == id }) { cards[i].flipped = false }
                }
                locked = false
            }
        }
    }

    private func finishGame() {
        guard running || !finished else { return }
        running = false
        finished = true
        timer?.invalidate()
        earnedStars = max(1, pairsFound)
        store.addStars(earnedStars)
        showConfetti = true
        Speaker.shared.speak("游戏结束，你找到了\(pairsFound)对，真棒！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { showConfetti = false }
    }
}
