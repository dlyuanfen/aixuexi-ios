import SwiftUI

enum MathKind: String, CaseIterable, Identifiable {
    case addSub10, carryAdd, borrowSub, tens, hundred, compare, fillBlank
    case chain, mixed, counting, shapes, clock, money, pattern, wordProblem

    var id: String { rawValue }
    var title: String {
        switch self {
        case .addSub10: return "10以内加减"
        case .carryAdd: return "20以内进位加"
        case .borrowSub: return "20以内退位减"
        case .tens: return "整十数加减"
        case .hundred: return "100以内加减"
        case .compare: return "比大小"
        case .fillBlank: return "填空题"
        case .chain: return "连加连减"
        case .mixed: return "加减混合"
        case .counting: return "看图数数"
        case .shapes: return "认识图形"
        case .clock: return "认识钟表"
        case .money: return "认识人民币"
        case .pattern: return "找规律"
        case .wordProblem: return "应用题"
        }
    }
    var emoji: String {
        switch self {
        case .addSub10: return "🍎"
        case .carryAdd: return "🚀"
        case .borrowSub: return "🎈"
        case .tens: return "🔟"
        case .hundred: return "💯"
        case .compare: return "⚖️"
        case .fillBlank: return "🧩"
        case .chain: return "🚂"
        case .mixed: return "🎡"
        case .counting: return "👀"
        case .shapes: return "🔺"
        case .clock: return "🕐"
        case .money: return "💰"
        case .pattern: return "🌈"
        case .wordProblem: return "📖"
        }
    }
}

struct MathQuestion: Identifiable {
    let id = UUID()
    let kind: MathKind
    let prompt: String
    var emojiLine: String = ""
    var clockHour: Int? = nil
    var clockMinute: Int = 0
    let options: [String]
    let answer: String
    var speakText: String = ""
}

enum MathFactory {
    static func makeRound(kind: MathKind?, wrongKinds: Set<String>) -> [MathQuestion] {
        var kinds: [MathKind] = []
        if let kind {
            kinds = Array(repeating: kind, count: 10)
        } else {
            // 错题本里的题型优先出，再混合其他题型
            let wrong = MathKind.allCases.filter { wrongKinds.contains($0.rawValue) }.shuffled()
            let rest = MathKind.allCases.filter { !wrongKinds.contains($0.rawValue) }.shuffled()
            kinds = Array((wrong + rest + MathKind.allCases.shuffled()).prefix(10))
        }
        return kinds.map { make($0) }
    }

    static func makeWrongRound(wrongKinds: Set<String>) -> [MathQuestion] {
        let pool = MathKind.allCases.filter { wrongKinds.contains($0.rawValue) }
        guard !pool.isEmpty else { return makeRound(kind: nil, wrongKinds: []) }
        return (0..<10).map { _ in make(pool.randomElement()!) }
    }

    private static func numOptions(_ answer: Int, spread: Int = 3) -> [String] {
        var set: Set<Int> = [answer]
        while set.count < 4 {
            let delta = Int.random(in: 1...spread) * (Bool.random() ? 1 : -1)
            let candidate = answer + delta
            if candidate >= 0 { set.insert(candidate) }
        }
        return set.map(String.init).shuffled()
    }

    private static func q(_ kind: MathKind, _ prompt: String, answer: Int,
                          emojiLine: String = "", speak: String = "") -> MathQuestion {
        MathQuestion(kind: kind, prompt: prompt, emojiLine: emojiLine,
                     options: numOptions(answer), answer: "\(answer)",
                     speakText: speak.isEmpty ? prompt : speak)
    }

    static func make(_ kind: MathKind) -> MathQuestion {
        switch kind {
        case .addSub10:
            if Bool.random() {
                let a = Int.random(in: 1...9)
                let b = Int.random(in: 1...(10 - a))
                return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
            }
            let a = Int.random(in: 2...10)
            let b = Int.random(in: 1...a)
            return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")

        case .carryAdd:
            let a = Int.random(in: 5...9)
            let b = Int.random(in: (11 - a)...9)
            return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")

        case .borrowSub:
            let a = Int.random(in: 11...18)
            let b = Int.random(in: (a - 10 + 1)...9)
            return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")

        case .tens:
            let a = Int.random(in: 1...9) * 10
            if Bool.random() {
                let b = Int.random(in: 1...((100 - a) / 10)) * 10
                return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
            }
            let b = Int.random(in: 1...(a / 10)) * 10
            return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")

        case .hundred:
            switch Int.random(in: 0...2) {
            case 0: // 两位数加一位数/整十数，不进位
                let a = Int.random(in: 21...89)
                let b = (Bool.random() && a % 10 < 9) ? Int.random(in: 1...(9 - a % 10))
                                      : Int.random(in: 1...max(1, (99 - a) / 10)) * 10
                return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
            case 1: // 两位数减一位数/整十数，不退位
                let a = Int.random(in: 21...99)
                let b = (Bool.random() && a % 10 > 0) ? Int.random(in: 1...(a % 10))
                                      : Int.random(in: 1...max(1, a / 10 - 1)) * 10
                return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")
            default: // 两位数加减两位数，不进位不退位
                let aTens = Int.random(in: 2...7), aOnes = Int.random(in: 1...8)
                let a = aTens * 10 + aOnes
                if Bool.random() {
                    let b = Int.random(in: 1...(9 - aTens)) * 10 + Int.random(in: 0...(9 - aOnes))
                    return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
                }
                let b = Int.random(in: 1...aTens) * 10 + Int.random(in: 0...aOnes)
                return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")
            }

        case .compare:
            let useExpr = Bool.random()
            let left: Int, right: Int, prompt: String, speak: String
            if useExpr {
                let a = Int.random(in: 2...9), b = Int.random(in: 2...9)
                left = a + b
                right = max(1, left + Int.random(in: -3...3))
                prompt = "\(a) + \(b) ○ \(right)"
                speak = "\(a)加\(b)和\(right)比大小"
            } else {
                left = Int.random(in: 1...100)
                right = Bool.random() ? left : Int.random(in: 1...100)
                prompt = "\(left) ○ \(right)"
                speak = "\(left)和\(right)比大小"
            }
            let answer = left > right ? ">" : (left < right ? "<" : "=")
            return MathQuestion(kind: kind, prompt: prompt,
                                options: [">", "<", "="], answer: answer, speakText: speak)

        case .fillBlank:
            switch Int.random(in: 0...3) {
            case 0:
                let b = Int.random(in: 2...9), c = Int.random(in: (b + 1)...18)
                return q(kind, "□ + \(b) = \(c)", answer: c - b, speak: "几加\(b)等于\(c)")
            case 1:
                let a = Int.random(in: 2...9), c = Int.random(in: (a + 1)...18)
                return q(kind, "\(a) + □ = \(c)", answer: c - a, speak: "\(a)加几等于\(c)")
            case 2:
                let b = Int.random(in: 2...9), c = Int.random(in: 1...9)
                return q(kind, "□ − \(b) = \(c)", answer: b + c, speak: "几减\(b)等于\(c)")
            default:
                let a = Int.random(in: 6...18), c = Int.random(in: 1...(a - 1))
                return q(kind, "\(a) − □ = \(c)", answer: a - c, speak: "\(a)减几等于\(c)")
            }

        case .chain:
            if Bool.random() {
                let a = Int.random(in: 1...8), b = Int.random(in: 1...8)
                let c = Int.random(in: 1...max(1, 20 - a - b))
                return q(kind, "\(a) + \(b) + \(c) = ?", answer: a + b + c,
                         speak: "\(a)加\(b)加\(c)等于几")
            }
            let a = Int.random(in: 10...20)
            let b = Int.random(in: 1...(a - 2))
            let c = Int.random(in: 1...(a - b))
            return q(kind, "\(a) − \(b) − \(c) = ?", answer: a - b - c,
                     speak: "\(a)减\(b)减\(c)等于几")

        case .mixed:
            if Bool.random() {
                let a = Int.random(in: 3...12), b = Int.random(in: 2...9)
                let c = Int.random(in: 1...(a + b))
                return q(kind, "\(a) + \(b) − \(c) = ?", answer: a + b - c,
                         speak: "\(a)加\(b)减\(c)等于几")
            }
            let a = Int.random(in: 8...18), b = Int.random(in: 1...(a - 1))
            let c = Int.random(in: 1...9)
            return q(kind, "\(a) − \(b) + \(c) = ?", answer: a - b + c,
                     speak: "\(a)减\(b)加\(c)等于几")

        case .counting:
            let emojis = ["🍎", "⭐", "🐟", "🌸", "🎈", "🐥", "🍬", "🦋", "🍓", "🐱"]
            let emoji = emojis.randomElement()!
            let n = Int.random(in: 3...15)
            let line = String(repeating: emoji, count: n)
            return q(kind, "数一数，有几个？", answer: n, emojiLine: line,
                     speak: "数一数，有几个")

        case .shapes:
            let shapes: [(String, String)] = [("🔺", "三角形"), ("🟠", "圆形"), ("🟩", "正方形"),
                          ("🟦", "长方形"), ("⭐", "五角星"), ("❤️", "爱心"), ("🔷", "菱形")]
            let target = shapes.randomElement()!
            var options = ["\(target.0) \(target.1)"]
            for shape in shapes.shuffled() where options.count < 4 {
                let text = "\(shape.0) \(shape.1)"
                if !options.contains(text) { options.append(text) }
            }
            return MathQuestion(kind: kind, prompt: "哪个是\(target.1)？",
                                options: options.shuffled(),
                                answer: "\(target.0) \(target.1)",
                                speakText: "哪个是\(target.1)")

        case .clock:
            let hour = Int.random(in: 1...12)
            let minute = Bool.random() ? 0 : 30
            let answer = minute == 0 ? "\(hour)时" : "\(hour)时半"
            var options: Set<String> = [answer]
            while options.count < 4 {
                let h = Int.random(in: 1...12)
                options.insert(Bool.random() ? "\(h)时" : "\(h)时半")
            }
            return MathQuestion(kind: kind, prompt: "钟表上是几时？",
                                clockHour: hour, clockMinute: minute,
                                options: Array(options).shuffled(), answer: answer,
                                speakText: "看一看钟表，现在是几时")

        case .money:
            switch Int.random(in: 0...4) {
            case 0:
                let yuan = [1, 2, 5, 10].randomElement()!
                return MathQuestion(kind: kind, prompt: "\(yuan)元 = □角",
                                    options: numOptions(yuan * 10, spread: 10),
                                    answer: "\(yuan * 10)", speakText: "\(yuan)元等于几角")
            case 1:
                let jiao = [10, 20, 50].randomElement()!
                return MathQuestion(kind: kind, prompt: "\(jiao)角 = □元",
                                    options: numOptions(jiao / 10, spread: 2),
                                    answer: "\(jiao / 10)", speakText: "\(jiao)角等于几元")
            case 2:
                let a = [1, 2, 5].randomElement()!, b = [1, 2, 5].randomElement()!
                return q(kind, "\(a)元 + \(b)元 = □元", answer: a + b,
                         speak: "\(a)元加\(b)元等于几元")
            case 3:
                let price = Int.random(in: 2...9)
                let paid = [10, 20].filter { $0 > price }.randomElement() ?? 10
                return q(kind, "买玩具\(price)元，付\(paid)元，找回□元",
                         answer: paid - price,
                         speak: "买玩具\(price)元，付\(paid)元，找回几元")
            default:
                let a = Int.random(in: 1...9)
                return MathQuestion(kind: kind, prompt: "5角 + 5角 = □",
                                    options: ["1元", "10元", "5元", "1角"].shuffled(),
                                    answer: "1元", speakText: "5角加5角等于多少")
                    .withEmoji("🪙 \(a)角硬币也要认一认哦")
            }

        case .pattern:
            if Bool.random() {
                let step = [1, 2, 5, 10].randomElement()!
                let start = Int.random(in: 1...20)
                let seq: [Int] = (0..<4).map { start + $0 * step }
                let answer = start + 4 * step
                return q(kind, "\(seq.map(String.init).joined(separator: "、"))、□",
                         answer: answer, speak: "找规律，下一个数是几")
            }
            let pairs: [(String, String)] = [("🔴", "🔵"), ("⭐", "🌙"), ("🍎", "🍐"), ("🐱", "🐶")]
            let pair = pairs.randomElement()!
            let seq = [pair.0, pair.1, pair.0, pair.1, pair.0]
            return MathQuestion(kind: kind, prompt: "下一个是什么？",
                                emojiLine: seq.joined(separator: " ") + " □",
                                options: [pair.0, pair.1, "🌸", "🎈"].shuffled(),
                                answer: pair.1, speakText: "找规律，下一个是什么")

        case .wordProblem:
            return wordProblem()
        }
    }

    // 应用题：32 个情境模板（16 个情境 × 加/减），数字随机
    private static func wordProblem() -> MathQuestion {
        let contexts: [(String, String, String)] = [ // emoji, 物品, 减少动作
            ("🍎", "苹果", "吃掉了"), ("✏️", "铅笔", "送给了朋友"), ("🍬", "糖果", "吃掉了"),
            ("🎈", "气球", "飞走了"), ("⭐", "贴纸", "送给了朋友"), ("🧱", "积木", "拿走了"),
            ("🍊", "橘子", "吃掉了"), ("🍌", "香蕉", "吃掉了"), ("🐟", "小鱼", "游走了"),
            ("🐦", "小鸟", "飞走了"), ("🌸", "小花", "摘走了"), ("📖", "故事书", "借给了朋友"),
            ("🧽", "橡皮", "送给了朋友"), ("🔮", "弹珠", "拿走了"), ("🍪", "饼干", "吃掉了"),
            ("🍑", "桃子", "吃掉了")
        ]
        let names = ["小明", "小红", "小华", "小丽", "小刚", "小芳"]
        let context = contexts.randomElement()!
        let name = names.randomElement()!
        if Bool.random() {
            let a = Int.random(in: 3...15), b = Int.random(in: 2...9)
            let text = "\(name)有\(a)个\(context.1)，妈妈又给了他\(b)个，现在有几个？"
            return q(.wordProblem, text, answer: a + b,
                     emojiLine: context.0, speak: text)
        }
        let a = Int.random(in: 6...20), b = Int.random(in: 2...(a - 1))
        let text = "\(name)有\(a)个\(context.1)，\(context.2)\(b)个，还剩几个？"
        return q(.wordProblem, text, answer: a - b,
                 emojiLine: context.0, speak: text)
    }
}

extension MathQuestion {
    func withEmoji(_ line: String) -> MathQuestion {
        var copy = self
        copy.emojiLine = line
        return copy
    }
}

struct ClockView: View {
    let hour: Int
    let minute: Int

    var body: some View {
        ZStack {
            Circle()
                .fill(.white)
                .overlay(Circle().strokeBorder(Theme.blue.opacity(0.5), lineWidth: 6))
                .frame(width: 200, height: 200)
                .shadow(color: Theme.blue.opacity(0.2), radius: 12, y: 6)
            ForEach(0..<12, id: \.self) { i in
                Text("\(i == 0 ? 12 : i)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .offset(y: -78)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            // 时针
            RoundedRectangle(cornerRadius: 5)
                .fill(Theme.orange)
                .frame(width: 10, height: 56)
                .offset(y: -24)
                .rotationEffect(.degrees(Double(hour % 12) * 30 + Double(minute) * 0.5))
            // 分针
            RoundedRectangle(cornerRadius: 4)
                .fill(Theme.blue)
                .frame(width: 7, height: 80)
                .offset(y: -34)
                .rotationEffect(.degrees(Double(minute) * 6))
            Circle().fill(Theme.ink).frame(width: 14, height: 14)
        }
        .frame(width: 210, height: 210)
    }
}

struct MathModuleView: View {
    @EnvironmentObject var store: Store
    let back: () -> Void
    @State private var selectedKind: MathKind?
    @State private var mode: Int = 0 // 0 首页 1 混合 2 单题型 3 错题本

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                if mode == 0 {
                    mathHome
                } else {
                    MathQuizView(kind: mode == 2 ? selectedKind : nil,
                                 wrongOnly: mode == 3) { mode = 0 }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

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
            .padding(.bottom, 14)
        }
    }

    private var mathHome: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("数学小练习")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.green)
                    Text("⭐ 已经得了 \(store.stars) 颗星")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .padding(.top, 24)

                BigButton(title: "混合练习（10题）", systemImage: "shuffle",
                          color: Theme.green) { mode = 1 }

                if !store.mathWrongKinds.isEmpty {
                    BigButton(title: "错题本再练（\(store.mathWrongKinds.count)种题型）",
                              systemImage: "book.fill", color: Theme.pink) { mode = 3 }
                }

                Text("选一种题型练一练")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                          spacing: 14) {
                    ForEach(Array(MathKind.allCases.enumerated()), id: \.element.id) { index, kind in
                        Button {
                            selectedKind = kind
                            mode = 2
                        } label: {
                            VStack(spacing: 8) {
                                Text(kind.emoji).font(.system(size: 44))
                                Text(kind.title)
                                    .font(.system(size: 21, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 128)
                            .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .shadow(color: Theme.candy[index % Theme.candy.count].opacity(0.2),
                                    radius: 10, y: 5)
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 110)
        }
        .background(Theme.cream)
    }
}

struct MathQuizView: View {
    @EnvironmentObject var store: Store
    let kind: MathKind?
    let wrongOnly: Bool
    let exit: () -> Void

    @State private var questions: [MathQuestion] = []
    @State private var index = 0
    @State private var selected: String?
    @State private var feedback = ""
    @State private var roundCorrect = 0
    @State private var finished = false
    @State private var showConfetti = false
    @State private var answeredCurrent = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(kind?.title ?? (wrongOnly ? "错题本再练" : "数学小练习"))
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.green)
                    .padding(.top, 20)

                if finished {
                    reportCard
                } else if let question = current {
                    Text("第 \(index + 1) 题 / 共 \(questions.count) 题   ⭐ \(store.stars)")
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                    questionCard(question)
                    optionsArea(question)
                    if !feedback.isEmpty {
                        Text(feedback)
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.orange)
                            .multilineTextAlignment(.center)
                    }
                    if answeredCurrent {
                        BigButton(title: index + 1 >= questions.count ? "看成绩单" : "下一题",
                                  systemImage: "arrow.right.circle.fill", color: Theme.green) {
                            advance()
                        }
                    }
                }

                Button("回到数学首页") { exit() }
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.55))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 110)
        }
        .background(Theme.sky)
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { if questions.isEmpty { startRound() } }
    }

    private var current: MathQuestion? {
        questions.indices.contains(index) ? questions[index] : nil
    }

    private var reportCard: some View {
        VStack(spacing: 18) {
            Text("🏆").font(.system(size: 90))
            Text("练习完成！")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("答对 \(roundCorrect) / \(questions.count) 题")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.blue)
            Text(roundCorrect >= 8 ? "太厉害了，你是数学小达人！" :
                 roundCorrect >= 5 ? "很不错，继续加油！" : "没关系，错题会再练，慢慢来！")
                .font(.system(size: 21, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.7))
                .multilineTextAlignment(.center)
            BigButton(title: "再来一轮", systemImage: "arrow.counterclockwise",
                      color: Theme.green) { startRound() }
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.green.opacity(0.18), radius: 16, y: 8)
    }

    private func questionCard(_ question: MathQuestion) -> some View {
        VStack(spacing: 16) {
            Text(question.kind.emoji).font(.system(size: 44))
            if let hour = question.clockHour {
                ClockView(hour: hour, minute: question.clockMinute)
            }
            if !question.emojiLine.isEmpty {
                Text(question.emojiLine)
                    .font(.system(size: 40))
                    .multilineTextAlignment(.center)
                    .lineSpacing(8)
            }
            Text(question.prompt)
                .font(.system(size: question.prompt.count > 14 ? 28 : 44,
                              weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Button {
                Speaker.shared.speak(question.speakText, slow: true)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "speaker.wave.2.fill")
                    Text("听题目")
                }
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Theme.orange, in: Capsule())
            }
            .buttonStyle(PressScaleStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.green.opacity(0.15), radius: 16, y: 8)
    }

    private func optionsArea(_ question: MathQuestion) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
            ForEach(question.options, id: \.self) { option in
                Button {
                    guard !answeredCurrent else { return }
                    selected = option
                    judge(question: question, correct: option == question.answer)
                } label: {
                    Text(option)
                        .font(.system(size: option.count > 4 ? 26 : 36,
                                      weight: .bold, design: .rounded))
                        .foregroundStyle(optionColor(option, question: question).1)
                        .frame(maxWidth: .infinity, minHeight: 84)
                        .background(optionColor(option, question: question).0,
                                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                }
                .buttonStyle(PressScaleStyle())
            }
        }
    }

    private func optionColor(_ option: String, question: MathQuestion) -> (Color, Color) {
        if answeredCurrent && option == question.answer { return (Theme.green, .white) }
        if selected == option && option != question.answer { return (Theme.pink.opacity(0.35), Theme.ink) }
        if selected == option { return (Theme.green, .white) }
        return (.white, Theme.ink)
    }

    private func judge(question: MathQuestion, correct: Bool) {
        answeredCurrent = true
        store.recordMath(kind: question.kind, correct: correct)
        if correct {
            roundCorrect += 1
            feedback = "答对啦！+1 颗星 🎉"
            showConfetti = true
            Speaker.shared.speak("答对啦，真棒！")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { showConfetti = false }
        } else {
            feedback = "差一点点，正确答案是 \(question.answer)，记住它哦！"
            Speaker.shared.speak("没关系，正确答案是\(question.answer)")
        }
    }

    private func advance() {
        if index + 1 >= questions.count {
            finished = true
            Speaker.shared.speak("练习完成，你真棒！")
        } else {
            index += 1
            selected = nil
            feedback = ""
            answeredCurrent = false
        }
    }

    private func startRound() {
        questions = wrongOnly
            ? MathFactory.makeWrongRound(wrongKinds: store.mathWrongKinds)
            : MathFactory.makeRound(kind: kind, wrongKinds: store.mathWrongKinds)
        index = 0
        selected = nil
        feedback = ""
        roundCorrect = 0
        finished = false
        answeredCurrent = false
    }
}
