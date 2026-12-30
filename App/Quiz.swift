import SwiftUI

enum QuizKind: CaseIterable {
    case picturePick   // 看图选拼音
    case listenPick    // 听音选拼音
    case spell         // 拼一拼
    case tone          // 声调小侦探
}

struct QuizQuestion: Identifiable {
    let id = UUID()
    let kind: QuizKind
    let item: ReadItem
    let options: [String]
    let answer: String
    // 拼一拼专用
    let initialOptions: [String]
    let finalOptions: [String]
    let correctInitial: String
    let correctFinal: String
}

enum QuizFactory {
    static func makeRound(wrongIDs: Set<String>, seenIDs: Set<String> = []) -> [QuizQuestion] {
        let pool = Curriculum.readItems.filter { $0.level <= 2 }
        // 洗牌袋防重复：错题优先，其次没出过的，最后出过的；一轮内不重复
        let wrong = pool.filter { wrongIDs.contains($0.id) }.shuffled()
        let unseen = pool.filter { !wrongIDs.contains($0.id) && !seenIDs.contains($0.id) }.shuffled()
        let seen = pool.filter { !wrongIDs.contains($0.id) && seenIDs.contains($0.id) }.shuffled()
        let picked = Array((wrong + unseen + seen).prefix(10))
        let kinds = QuizKind.allCases
        return picked.enumerated().map { index, item in
            makeQuestion(item: item, kind: kinds[index % kinds.count], pool: pool)
        }
    }

    private static func makeQuestion(item: ReadItem, kind: QuizKind, pool: [ReadItem]) -> QuizQuestion {
        switch kind {
        case .picturePick, .listenPick:
            var options = [item.pinyin]
            // 声调干扰：把第一个带调字母换成别的声调
            if let toneVariant = toneVariant(of: item.pinyin), toneVariant != item.pinyin {
                options.append(toneVariant)
            }
            let others = pool.filter { $0.id != item.id && $0.pinyin != item.pinyin }.shuffled()
            for other in others where options.count < 3 {
                if !options.contains(other.pinyin) { options.append(other.pinyin) }
            }
            return QuizQuestion(kind: kind, item: item, options: options.shuffled(),
                                answer: item.pinyin, initialOptions: [], finalOptions: [],
                                correctInitial: "", correctFinal: "")
        case .spell:
            // 取第一个字拼读
            let firstHanzi = String(item.hanzi.prefix(1))
            let firstPinyin = item.pinyin.components(separatedBy: " ").first ?? item.pinyin
            let (initial, final) = splitSyllable(firstPinyin)
            let allInitials = Curriculum.initials.map(\.symbol)
            let allFinals = (Curriculum.singleFinals + Curriculum.compoundFinals + Curriculum.nasalFinals).map(\.symbol)
            var initialOptions = [initial]
            for candidate in allInitials.shuffled() where initialOptions.count < 4 {
                if !initialOptions.contains(candidate) { initialOptions.append(candidate) }
            }
            var finalOptions = [final]
            for candidate in allFinals.shuffled() where finalOptions.count < 4 {
                if !finalOptions.contains(candidate) { finalOptions.append(candidate) }
            }
            let spellItem = ReadItem(id: item.id, hanzi: firstHanzi, pinyin: firstPinyin,
                                     emoji: item.emoji, level: item.level)
            return QuizQuestion(kind: kind, item: spellItem, options: [], answer: firstPinyin,
                                initialOptions: initialOptions.shuffled(),
                                finalOptions: finalOptions.shuffled(),
                                correctInitial: initial, correctFinal: final)
        case .tone:
            let firstHanzi = String(item.hanzi.prefix(1))
            let firstPinyin = item.pinyin.components(separatedBy: " ").first ?? item.pinyin
            let toneItem = ReadItem(id: item.id, hanzi: firstHanzi, pinyin: firstPinyin,
                                    emoji: item.emoji, level: item.level)
            return QuizQuestion(kind: kind, item: toneItem,
                                options: ["第一声 ˉ", "第二声 ˊ", "第三声 ˇ", "第四声 ˋ"],
                                answer: toneName(of: firstPinyin),
                                initialOptions: [], finalOptions: [],
                                correctInitial: "", correctFinal: "")
        }
    }

    static func splitSyllable(_ syllable: String) -> (String, String) {
        let toneless = PinyinMatch.tonelessPinyin(syllable).replacingOccurrences(of: " ", with: "")
        let initials = ["zh", "ch", "sh", "b", "p", "m", "f", "d", "t", "n", "l",
                        "g", "k", "h", "j", "q", "x", "r", "z", "c", "s", "y", "w"]
        for initial in initials where toneless.hasPrefix(initial) && toneless.count > initial.count {
            return (initial, String(toneless.dropFirst(initial.count)))
        }
        return ("", toneless)
    }

    static func toneName(of syllable: String) -> String {
        let tone1: Set<Character> = ["ā", "ē", "ī", "ō", "ū", "ǖ"]
        let tone2: Set<Character> = ["á", "é", "í", "ó", "ú", "ǘ"]
        let tone3: Set<Character> = ["ǎ", "ě", "ǐ", "ǒ", "ǔ", "ǚ"]
        let tone4: Set<Character> = ["à", "è", "ì", "ò", "ù", "ǜ"]
        for ch in syllable {
            if tone1.contains(ch) { return "第一声 ˉ" }
            if tone2.contains(ch) { return "第二声 ˊ" }
            if tone3.contains(ch) { return "第三声 ˇ" }
            if tone4.contains(ch) { return "第四声 ˋ" }
        }
        return "第一声 ˉ"
    }

    static func toneVariant(of pinyin: String) -> String? {
        let groups: [[Character]] = [
            ["ā", "á", "ǎ", "à", "a"], ["ē", "é", "ě", "è", "e"],
            ["ī", "í", "ǐ", "ì", "i"], ["ō", "ó", "ǒ", "ò", "o"],
            ["ū", "ú", "ǔ", "ù", "u"], ["ǖ", "ǘ", "ǚ", "ǜ", "ü"]
        ]
        var chars = Array(pinyin)
        for (index, ch) in chars.enumerated() {
            for group in groups where group.contains(ch) {
                let alternatives = group.filter { $0 != ch }
                if let replacement = alternatives.randomElement() {
                    chars[index] = replacement
                    return String(chars)
                }
            }
        }
        return nil
    }
}

struct QuizView: View {
    @EnvironmentObject var store: Store
    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var selected: String?
    @State private var pickedInitial: String?
    @State private var pickedFinal: String?
    @State private var feedback = ""
    @State private var roundCorrect = 0
    @State private var finished = false
    @State private var showConfetti = false
    @State private var answeredCurrent = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("拼音小练习")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.pink)
                    .padding(.top, 20)

                if finished {
                    reportCard
                } else if let question = current {
                    Text("第 \(index + 1) 题 / 共 \(questions.count) 题   ⭐ \(store.stars)")
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                    questionCard(question)
                    answerArea(question)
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
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(Theme.sky)
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { if questions.isEmpty { startRound() } }
    }

    private var current: QuizQuestion? {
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
            Text(roundCorrect >= 8 ? "太厉害了，你是拼音小达人！" :
                 roundCorrect >= 5 ? "很不错，继续加油！" : "没关系，错题会再练，慢慢来！")
                .font(.system(size: 21, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.7))
                .multilineTextAlignment(.center)
            BigButton(title: "再来一轮", systemImage: "arrow.counterclockwise", color: Theme.pink) {
                startRound()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.pink.opacity(0.18), radius: 16, y: 8)
    }

    private func questionCard(_ question: QuizQuestion) -> some View {
        VStack(spacing: 14) {
            switch question.kind {
            case .picturePick:
                Text(question.item.emoji).font(.system(size: 84))
                Text(question.item.hanzi)
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("它的拼音是哪个？")
                    .font(.system(size: 22, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
            case .listenPick:
                Text("👂").font(.system(size: 84))
                Text("听一听，你听到的是哪个拼音？")
                    .font(.system(size: 22, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
                    .multilineTextAlignment(.center)
                BigButton(title: "听发音", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                    Speaker.shared.speak(question.item.hanzi, slow: true)
                }
            case .spell:
                Text(question.item.emoji).font(.system(size: 84))
                Text(question.item.hanzi)
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("选声母和韵母，拼出它的拼音")
                    .font(.system(size: 22, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
            case .tone:
                Text("🕵️").font(.system(size: 84))
                Text("听一听，这个字是第几声？")
                    .font(.system(size: 22, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.65))
                BigButton(title: "听发音", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                    Speaker.shared.speak(question.item.hanzi, slow: true)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.pink.opacity(0.15), radius: 16, y: 8)
    }

    @ViewBuilder
    private func answerArea(_ question: QuizQuestion) -> some View {
        if question.kind == .spell {
            VStack(spacing: 16) {
                Text("声母")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                chipRow(options: question.initialOptions, picked: pickedInitial, color: Theme.blue) {
                    pickedInitial = $0
                    checkSpell(question)
                }
                Text("韵母")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                chipRow(options: question.finalOptions, picked: pickedFinal, color: Theme.green) {
                    pickedFinal = $0
                    checkSpell(question)
                }
                if let initial = pickedInitial, let final = pickedFinal {
                    Text("\(initial) + \(final) = \(initial)\(final)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.purple)
                }
            }
        } else {
            VStack(spacing: 14) {
                ForEach(question.options, id: \.self) { option in
                    Button {
                        guard !answeredCurrent else { return }
                        selected = option
                        judge(question: question, correct: option == question.answer)
                    } label: {
                        Text(option)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(optionColor(option, question: question).1)
                            .frame(maxWidth: .infinity, minHeight: 76)
                            .background(optionColor(option, question: question).0,
                                        in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
        }
    }

    private func chipRow(options: [String], picked: String?, color: Color,
                         onPick: @escaping (String) -> Void) -> some View {
        HStack(spacing: 12) {
            ForEach(options, id: \.self) { option in
                Button {
                    guard !answeredCurrent else { return }
                    onPick(option)
                } label: {
                    Text(option.isEmpty ? "无" : option)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(picked == option ? .white : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 68)
                        .background(picked == option ? color : .white,
                                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
                }
                .buttonStyle(PressScaleStyle())
            }
        }
    }

    private func optionColor(_ option: String, question: QuizQuestion) -> (Color, Color) {
        if answeredCurrent && option == question.answer { return (Theme.green, .white) }
        if selected == option && option != question.answer { return (Theme.pink.opacity(0.35), Theme.ink) }
        if selected == option { return (Theme.green, .white) }
        return (.white, Theme.ink)
    }

    private func checkSpell(_ question: QuizQuestion) {
        guard let initial = pickedInitial, let final = pickedFinal, !answeredCurrent else { return }
        judge(question: question,
              correct: initial == question.correctInitial && final == question.correctFinal)
    }

    private func judge(question: QuizQuestion, correct: Bool) {
        answeredCurrent = true
        store.recordQuiz(itemID: question.item.id, correct: correct)
        if correct {
            roundCorrect += 1
            feedback = "答对啦！+1 颗星 🎉"
            showConfetti = true
            Speaker.shared.speak("答对啦，真棒！")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { showConfetti = false }
        } else {
            feedback = "差一点点，正确答案是 \(question.answer)，记住它哦！"
            Speaker.shared.speak("没关系，正确答案是\(question.item.hanzi)")
        }
    }

    private func advance() {
        if index + 1 >= questions.count {
            finished = true
            Speaker.shared.speak("练习完成，你真棒！")
        } else {
            index += 1
            selected = nil
            pickedInitial = nil
            pickedFinal = nil
            feedback = ""
            answeredCurrent = false
        }
    }

    private func startRound() {
        questions = QuizFactory.makeRound(wrongIDs: store.wrongItemIDs, seenIDs: store.seenItemIDs)
        store.markSeen(questions.map { $0.item.id })
        index = 0
        selected = nil
        pickedInitial = nil
        pickedFinal = nil
        feedback = ""
        roundCorrect = 0
        finished = false
        answeredCurrent = false
    }
}
