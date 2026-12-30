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
    /// 题目文本指纹：题型+题面+图行+钟表时刻，同轮内据此去重
    /// （数数/图形/钟表题面相同，靠图行或时刻区分）。
    private static func fingerprint(_ question: MathQuestion) -> String {
        "\(question.kind.rawValue)|\(question.prompt)|\(question.emojiLine)|\(question.clockHour ?? -1):\(question.clockMinute)"
    }

    /// 生成一题并保证与本轮已出题目文本不重复（最多重试 80 次；
    /// 极少数题型组合空间不足时接受最后一题，避免死循环）。
    private static func makeUnique(_ kind: MathKind, seen: inout Set<String>) -> MathQuestion {
        var question = make(kind)
        var attempts = 0
        while seen.contains(fingerprint(question)) && attempts < 80 {
            question = make(kind)
            attempts += 1
        }
        seen.insert(fingerprint(question))
        return question
    }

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
        var seen: Set<String> = []
        var questions: [MathQuestion] = []
        for kind in kinds { questions.append(makeUnique(kind, seen: &seen)) }
        return questions
    }

    static func makeWrongRound(wrongKinds: Set<String>) -> [MathQuestion] {
        let pool = MathKind.allCases.filter { wrongKinds.contains($0.rawValue) }
        guard !pool.isEmpty else { return makeRound(kind: nil, wrongKinds: []) }
        var seen: Set<String> = []
        var questions: [MathQuestion] = []
        for _ in 0..<10 { questions.append(makeUnique(pool.randomElement()!, seen: &seen)) }
        return questions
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
                let a = Int.random(in: 0...9)
                let b = Int.random(in: 1...(10 - a))
                return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
            }
            let a = Int.random(in: 1...10)
            let b = Int.random(in: 1...a)
            return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")

        case .carryAdd:
            let a = Int.random(in: 3...9)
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
                let a = Int.random(in: 11...89)
                let b = (Bool.random() && a % 10 < 9) ? Int.random(in: 1...(9 - a % 10))
                                      : Int.random(in: 1...max(1, (99 - a) / 10)) * 10
                return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
            case 1: // 两位数减一位数/整十数，不退位
                let a = Int.random(in: 11...99)
                let b = (Bool.random() && a % 10 > 0) ? Int.random(in: 1...(a % 10))
                                      : Int.random(in: 1...max(1, a / 10 - 1)) * 10
                return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")
            default: // 两位数加减两位数，不进位不退位
                let aTens = Int.random(in: 1...8), aOnes = Int.random(in: 0...8)
                let a = aTens * 10 + aOnes
                if Bool.random() {
                    let b = Int.random(in: 1...(9 - aTens)) * 10 + Int.random(in: 0...(9 - aOnes))
                    return q(kind, "\(a) + \(b) = ?", answer: a + b, speak: "\(a)加\(b)等于几")
                }
                let b = Int.random(in: 1...aTens) * 10 + Int.random(in: 0...aOnes)
                return q(kind, "\(a) − \(b) = ?", answer: a - b, speak: "\(a)减\(b)等于几")
            }

        case .compare:
            let left: Int, right: Int, prompt: String, speak: String
            switch Int.random(in: 0...2) {
            case 0: // 加法式比大小
                let a = Int.random(in: 2...15), b = Int.random(in: 2...9)
                left = a + b
                right = max(1, left + Int.random(in: -4...4))
                prompt = "\(a) + \(b) ○ \(right)"
                speak = "\(a)加\(b)和\(right)比大小"
            case 1: // 减法式比大小
                let a = Int.random(in: 8...20), b = Int.random(in: 2...(a - 1))
                left = a - b
                right = max(1, left + Int.random(in: -4...4))
                prompt = "\(a) − \(b) ○ \(right)"
                speak = "\(a)减\(b)和\(right)比大小"
            default: // 纯数比大小（100 以内，含相等）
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
                let b = Int.random(in: 2...9), c = Int.random(in: (b + 1)...20)
                return q(kind, "□ + \(b) = \(c)", answer: c - b, speak: "几加\(b)等于\(c)")
            case 1:
                let a = Int.random(in: 2...9), c = Int.random(in: (a + 1)...20)
                return q(kind, "\(a) + □ = \(c)", answer: c - a, speak: "\(a)加几等于\(c)")
            case 2:
                let b = Int.random(in: 2...9), c = Int.random(in: 1...9)
                return q(kind, "□ − \(b) = \(c)", answer: b + c, speak: "几减\(b)等于\(c)")
            default:
                let a = Int.random(in: 6...20), c = Int.random(in: 1...(a - 1))
                return q(kind, "\(a) − □ = \(c)", answer: a - c, speak: "\(a)减几等于\(c)")
            }

        case .chain:
            if Bool.random() {
                let a = Int.random(in: 1...9), b = Int.random(in: 1...9)
                let c = Int.random(in: 1...max(1, 20 - a - b))
                return q(kind, "\(a) + \(b) + \(c) = ?", answer: a + b + c,
                         speak: "\(a)加\(b)加\(c)等于几")
            }
            let a = Int.random(in: 12...20)
            let b = Int.random(in: 1...(a - 2))
            let c = Int.random(in: 1...(a - b))
            return q(kind, "\(a) − \(b) − \(c) = ?", answer: a - b - c,
                     speak: "\(a)减\(b)减\(c)等于几")

        case .mixed:
            if Bool.random() {
                let a = Int.random(in: 3...15), b = Int.random(in: 2...9)
                let c = Int.random(in: max(1, a + b - 20)...(a + b))
                return q(kind, "\(a) + \(b) − \(c) = ?", answer: a + b - c,
                         speak: "\(a)加\(b)减\(c)等于几")
            }
            let a = Int.random(in: 8...20), b = Int.random(in: 1...(a - 1))
            let c = Int.random(in: 1...9)
            return q(kind, "\(a) − \(b) + \(c) = ?", answer: a - b + c,
                     speak: "\(a)减\(b)加\(c)等于几")

        case .counting:
            let emojis = ["🍎", "⭐", "🐟", "🌸", "🎈", "🐥", "🍬", "🦋", "🍓", "🐱",
                          "🍌", "🐶", "🌙", "🍊", "🐰", "🌻", "🍇", "🐢", "🎁", "🚗"]
            let emoji = emojis.randomElement()!
            let n = Int.random(in: 2...20)
            let line = String(repeating: emoji, count: n)
            return q(kind, "数一数，有几个？", answer: n, emojiLine: line,
                     speak: "数一数，有几个")

        case .shapes:
            let shapes: [(String, String)] = [("🔺", "三角形"), ("🟠", "圆形"), ("🟩", "正方形"),
                          ("🟦", "长方形"), ("⭐", "五角星"), ("❤️", "爱心"), ("🔷", "菱形"),
                          ("🥚", "椭圆形"), ("🌙", "月牙形"), ("⬡", "六边形"), ("⬟", "五边形"),
                          ("🪭", "扇形")]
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
            switch Int.random(in: 0...5) {
            case 0:
                let yuan = [1, 2, 5, 10].randomElement()!
                return MathQuestion(kind: kind, prompt: "\(yuan)元 = □角",
                                    options: numOptions(yuan * 10, spread: 10),
                                    answer: "\(yuan * 10)", speakText: "\(yuan)元等于几角")
            case 1:
                let jiao = [10, 20, 30, 50, 80].randomElement()!
                return MathQuestion(kind: kind, prompt: "\(jiao)角 = □元",
                                    options: numOptions(jiao / 10, spread: 2),
                                    answer: "\(jiao / 10)", speakText: "\(jiao)角等于几元")
            case 2:
                let a = [1, 2, 5, 10].randomElement()!, b = [1, 2, 5, 10].randomElement()!
                return q(kind, "\(a)元 + \(b)元 = □元", answer: a + b,
                         speak: "\(a)元加\(b)元等于几元")
            case 3:
                let price = Int.random(in: 2...19)
                return q(kind, "买玩具\(price)元，付20元，找回□元",
                         answer: 20 - price,
                         speak: "买玩具\(price)元，付20元，找回几元")
            case 4:
                let a = Int.random(in: 1...9)
                return MathQuestion(kind: kind, prompt: "\(a)角 + \(10 - a)角 = □",
                                    options: ["1元", "10元", "5元", "1角"].shuffled(),
                                    answer: "1元", speakText: "\(a)角加\(10 - a)角等于多少")
            default:
                let a = Int.random(in: 1...9)
                return q(kind, "1元 − \(a)角 = □角", answer: 10 - a,
                         speak: "1元减\(a)角等于几角")
            }

        case .pattern:
            switch Int.random(in: 0...3) {
            case 0: // 递增数列
                let step = [1, 2, 3, 5, 10].randomElement()!
                let start = Int.random(in: 1...20)
                let seq: [Int] = (0..<4).map { start + $0 * step }
                return q(kind, "\(seq.map(String.init).joined(separator: "、"))、□",
                         answer: start + 4 * step, speak: "找规律，下一个数是几")
            case 1: // 递减数列
                let step = [1, 2, 3, 5, 10].randomElement()!
                let start = Int.random(in: (4 * step + 1)...60)
                let seq: [Int] = (0..<4).map { start - $0 * step }
                return q(kind, "\(seq.map(String.init).joined(separator: "、"))、□",
                         answer: start - 4 * step, speak: "找规律，下一个数是几")
            case 2: // ABAB 图案
                let pairs: [(String, String)] = [("🔴", "🔵"), ("⭐", "🌙"), ("🍎", "🍐"),
                                                 ("🐱", "🐶"), ("🌸", "🌻"), ("🍓", "🍇"),
                                                 ("🐥", "🐰"), ("🎈", "🎁")]
                let pair = pairs.randomElement()!
                let seq = [pair.0, pair.1, pair.0, pair.1, pair.0]
                return MathQuestion(kind: kind, prompt: "下一个是什么？",
                                    emojiLine: seq.joined(separator: " ") + " □",
                                    options: [pair.0, pair.1, "🌈", "🚗"].shuffled(),
                                    answer: pair.1, speakText: "找规律，下一个是什么")
            default: // ABCABC 图案
                let triples: [(String, String, String)] = [("🔴", "🟡", "🔵"), ("🍎", "🍌", "🍇"),
                                                           ("⭐", "🌙", "☀️"), ("🐱", "🐶", "🐰"),
                                                           ("🌸", "🌻", "🌷"), ("🍓", "🍊", "🍐")]
                let triple = triples.randomElement()!
                let seq = [triple.0, triple.1, triple.2, triple.0, triple.1]
                var options = [triple.2]
                for emoji in [triple.0, triple.1, "🌈", "🚗"] where options.count < 4 {
                    if !options.contains(emoji) { options.append(emoji) }
                }
                return MathQuestion(kind: kind, prompt: "下一个是什么？",
                                    emojiLine: seq.joined(separator: " ") + " □",
                                    options: options.shuffled(),
                                    answer: triple.2, speakText: "找规律，下一个是什么")
            }

        case .wordProblem:
            return wordProblem()
        }
    }

    // 应用题：50 个情境（每个情境含加、减两种问法，共 100 个模板），
    // 12 个人名轮换，数字随机且结果控制在 20 以内。
    private static func wordProblem() -> MathQuestion {
        let contexts: [(String, String, String)] = [ // emoji, 加法模板, 减法模板
            ("🍎", "{name}有{a}个苹果，妈妈又买了{b}个，现在有几个？", "{name}有{a}个苹果，吃掉了{b}个，还剩几个？"),
            ("✏️", "{name}有{a}支铅笔，爸爸又买了{b}支，现在有几支？", "{name}有{a}支铅笔，送给了同桌{b}支，还剩几支？"),
            ("🍬", "{name}有{a}颗糖果，奶奶又给了{name}{b}颗，现在有几颗？", "{name}有{a}颗糖果，吃掉了{b}颗，还剩几颗？"),
            ("🎈", "{name}有{a}个气球，妈妈又吹了{b}个，现在有几个？", "{name}有{a}个气球，飞走了{b}个，还剩几个？"),
            ("⭐", "{name}有{a}张贴纸，老师又奖励了{b}张，现在有几张？", "{name}有{a}张贴纸，送给了朋友{b}张，还剩几张？"),
            ("🧱", "盒子里有{a}块积木，哥哥又放进去{b}块，现在有几块？", "盒子里有{a}块积木，{name}拿出{b}块搭城堡，盒子里还剩几块？"),
            ("🍊", "{name}有{a}个橘子，爷爷又摘了{b}个，现在有几个？", "{name}有{a}个橘子，吃掉了{b}个，还剩几个？"),
            ("🍌", "{name}有{a}根香蕉，妈妈又买了{b}根，现在有几根？", "{name}有{a}根香蕉，吃掉了{b}根，还剩几根？"),
            ("🐟", "池塘里有{a}条小鱼，又游来了{b}条，现在有几条？", "池塘里有{a}条小鱼，游走了{b}条，还剩几条？"),
            ("🐦", "树上有{a}只小鸟，又飞来了{b}只，现在有几只？", "树上有{a}只小鸟，飞走了{b}只，还剩几只？"),
            ("🌸", "花园里开了{a}朵小花，又开了{b}朵，现在有几朵？", "花园里有{a}朵小花，{name}摘了{b}朵送给妈妈，还剩几朵？"),
            ("📖", "{name}有{a}本故事书，妈妈又买了{b}本，现在有几本？", "{name}有{a}本故事书，借给了朋友{b}本，还剩几本？"),
            ("🧽", "{name}有{a}块橡皮，又买了{b}块，现在有几块？", "{name}有{a}块橡皮，送给了朋友{b}块，还剩几块？"),
            ("🔮", "{name}有{a}颗弹珠，朋友又给了{name}{b}颗，现在有几颗？", "{name}有{a}颗弹珠，送给了朋友{b}颗，还剩几颗？"),
            ("🍪", "{name}有{a}块饼干，妈妈又烤了{b}块，现在有几块？", "{name}有{a}块饼干，吃掉了{b}块，还剩几块？"),
            ("🍑", "{name}有{a}个桃子，奶奶又摘了{b}个，现在有几个？", "{name}有{a}个桃子，吃掉了{b}个，还剩几个？"),
            ("🍓", "{name}摘了{a}颗草莓，又摘了{b}颗，一共摘了几颗？", "{name}有{a}颗草莓，吃掉了{b}颗，还剩几颗？"),
            ("🍒", "{name}有{a}颗樱桃，妈妈又买了{b}颗，现在有几颗？", "{name}有{a}颗樱桃，吃掉了{b}颗，还剩几颗？"),
            ("🥚", "鸡窝里有{a}个鸡蛋，母鸡又下了{b}个，现在有几个？", "鸡窝里有{a}个鸡蛋，妈妈拿走{b}个做菜，还剩几个？"),
            ("🖍️", "{name}有{a}支蜡笔，又买了{b}支，现在有几支？", "{name}有{a}支蜡笔，借给了同学{b}支，还剩几支？"),
            ("📓", "老师发了{a}个本子，又发了{b}个，{name}一共有几个本子？", "{name}有{a}个本子，写完了{b}个，还剩几个？"),
            ("🃏", "{name}收集了{a}张卡片，朋友又给了{name}{b}张，现在有几张？", "{name}有{a}张卡片，送给了朋友{b}张，还剩几张？"),
            ("✉️", "爷爷有{a}张邮票，又买了{b}张，现在有几张？", "爷爷有{a}张邮票，贴在信封上用掉了{b}张，还剩几张？"),
            ("🪙", "存钱罐里有{a}枚硬币，{name}又放进去{b}枚，现在有几枚？", "存钱罐里有{a}枚硬币，{name}取出{b}枚买笔，还剩几枚？"),
            ("🔘", "盒子里有{a}颗纽扣，妈妈又放进去{b}颗，现在有几颗？", "盒子里有{a}颗纽扣，妈妈缝在衣服上用掉了{b}颗，还剩几颗？"),
            ("🐚", "{name}在海边捡了{a}个贝壳，又捡了{b}个，一共捡了几个？", "{name}有{a}个贝壳，送给了朋友{b}个，还剩几个？"),
            ("🪨", "{name}捡了{a}块小石头，又捡了{b}块，一共捡了几块？", "{name}有{a}块小石头，摆造型用掉了{b}块，还剩几块？"),
            ("🍃", "{name}捡了{a}片树叶，又捡了{b}片，一共捡了几片？", "{name}有{a}片树叶，做标本用掉了{b}片，还剩几片？"),
            ("🪶", "{name}捡了{a}根羽毛，又捡了{b}根，一共捡了几根？", "{name}有{a}根羽毛，做毽子用掉了{b}根，还剩几根？"),
            ("⚽", "{name}借了{a}个皮球，又借了{b}个，一共借了几个？", "{name}借了{a}个皮球，还回去{b}个，还剩几个？"),
            ("🚗", "{name}有{a}辆玩具车，爸爸又买了{b}辆，现在有几辆？", "{name}有{a}辆玩具车，送给了弟弟{b}辆，还剩几辆？"),
            ("🐱", "院子里有{a}只小猫，又跑来了{b}只，现在有几只？", "院子里有{a}只小猫，跑走了{b}只，还剩几只？"),
            ("🐶", "公园里有{a}只小狗，又跑来了{b}只，现在有几只？", "公园里有{a}只小狗，跑走了{b}只，还剩几只？"),
            ("🦋", "花丛中有{a}只蝴蝶，又飞来了{b}只，现在有几只？", "花丛中有{a}只蝴蝶，飞走了{b}只，还剩几只？"),
            ("🐝", "花丛中有{a}只蜜蜂，又飞来了{b}只，现在有几只？", "花丛中有{a}只蜜蜂，飞走了{b}只，还剩几只？"),
            ("🐥", "鸡妈妈有{a}只小鸡，又孵出了{b}只，现在有几只？", "鸡窝边有{a}只小鸡，{b}只跑到草地上玩，窝边还剩几只？"),
            ("🦆", "河里有{a}只小鸭，又游来了{b}只，现在有几只？", "河里有{a}只小鸭，游走了{b}只，还剩几只？"),
            ("🐰", "笼子里有{a}只兔子，妈妈又买了{b}只，现在有几只？", "笼子里有{a}只兔子，跑出来{b}只，笼子里还剩几只？"),
            ("🍞", "{name}家有{a}个面包，妈妈又烤了{b}个，现在有几个？", "{name}家有{a}个面包，吃掉了{b}个，还剩几个？"),
            ("🥟", "妈妈包了{a}个饺子，又包了{b}个，一共包了几个？", "盘子里有{a}个饺子，{name}吃掉了{b}个，还剩几个？"),
            ("🥛", "{name}家有{a}盒牛奶，妈妈又买了{b}盒，现在有几盒？", "{name}家有{a}盒牛奶，喝掉了{b}盒，还剩几盒？"),
            ("🧃", "{name}有{a}瓶果汁，又买了{b}瓶，现在有几瓶？", "{name}有{a}瓶果汁，喝掉了{b}瓶，还剩几瓶？"),
            ("🏮", "{name}做了{a}个灯笼，又做了{b}个，一共做了几个？", "{name}做了{a}个灯笼，送给了朋友{b}个，还剩几个？"),
            ("🧧", "{name}收到了{a}个红包，又收到了{b}个，一共收到几个？", "{name}收到了{a}个红包，拆开了{b}个，还剩几个没拆？"),
            ("🎁", "{name}收到了{a}个礼物，又收到了{b}个，一共收到几个？", "{name}有{a}个礼物，送给了朋友{b}个，还剩几个？"),
            ("🧢", "衣柜里有{a}顶帽子，妈妈又买了{b}顶，现在有几顶？", "衣柜里有{a}顶帽子，送给了朋友{b}顶，还剩几顶？"),
            ("☂️", "{name}家有{a}把雨伞，又买了{b}把，现在有几把？", "{name}家有{a}把雨伞，借给了同学{b}把，还剩几把？"),
            ("🥄", "桌上摆了{a}把勺子，妈妈又摆了{b}把，现在有几把？", "桌上有{a}把勺子，{name}收走了{b}把，还剩几把？"),
            ("🥣", "桌上摆了{a}个碗，妈妈又摆了{b}个，现在有几个？", "桌上有{a}个碗，{name}收走了{b}个，还剩几个？"),
            ("🌻", "花园里开了{a}朵向日葵，又开了{b}朵，现在有几朵？", "花园里有{a}朵向日葵，摘走了{b}朵，还剩几朵？")
        ]
        let names = ["小明", "小红", "小华", "小丽", "小刚", "小芳",
                     "小强", "小梅", "小军", "小雪", "小杰", "小玲"]
        let context = contexts.randomElement()!
        let name = names.randomElement()!
        func fill(_ template: String, _ a: Int, _ b: Int) -> String {
            template.replacingOccurrences(of: "{name}", with: name)
                .replacingOccurrences(of: "{a}", with: "\(a)")
                .replacingOccurrences(of: "{b}", with: "\(b)")
        }
        if Bool.random() {
            let a = Int.random(in: 3...15)
            let b = Int.random(in: 2...min(9, 20 - a))
            let text = fill(context.1, a, b)
            return q(.wordProblem, text, answer: a + b,
                     emojiLine: context.0, speak: text)
        }
        let a = Int.random(in: 6...20), b = Int.random(in: 2...(a - 1))
        let text = fill(context.2, a, b)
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
                    if mode == 4 {
                        GamesView()
                    } else {
                        MathQuizView(kind: mode == 2 ? selectedKind : nil,
                                     wrongOnly: mode == 3) { mode = 0 }
                    }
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

                BigButton(title: "数学小游戏", systemImage: "gamecontroller.fill",
                          color: Theme.purple) { mode = 4 }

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
