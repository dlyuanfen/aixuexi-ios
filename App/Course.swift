import SwiftUI

// MARK: - 课程结构（63 课：单韵母→声母→复韵母→鼻韵母→整体认读）

struct CourseUnit: Identifiable {
    let id: String
    let title: String
    let emoji: String
    let color: Color
    let cards: [PinyinCard]
}

enum CourseData {
    static let units: [CourseUnit] = [
        CourseUnit(id: "single", title: "单韵母", emoji: "🌈", color: Theme.orange, cards: Curriculum.singleFinals),
        CourseUnit(id: "initial", title: "声母", emoji: "🚀", color: Theme.blue, cards: Curriculum.initials),
        CourseUnit(id: "compound", title: "复韵母", emoji: "🎈", color: Theme.pink, cards: Curriculum.compoundFinals),
        CourseUnit(id: "nasal", title: "鼻韵母", emoji: "🌟", color: Theme.purple, cards: Curriculum.nasalFinals),
        CourseUnit(id: "whole", title: "整体认读", emoji: "🏆", color: Theme.green, cards: Curriculum.wholeSyllables)
    ]
    static var allLessons: [(unit: CourseUnit, card: PinyinCard)] {
        units.flatMap { unit in unit.cards.map { (unit, $0) } }
    }
    static func isUnlocked(_ card: PinyinCard, completed: Set<String>) -> Bool {
        let lessons = allLessons
        guard let index = lessons.firstIndex(where: { $0.card.id == card.id }) else { return false }
        if index == 0 { return true }
        return completed.contains(lessons[index - 1].card.id) || completed.contains(card.id)
    }
}

// MARK: - 通用选择题

struct MCQuestion: Identifiable {
    let id = UUID()
    let prompt: String
    let speakText: String?
    let options: [String]
    let answer: String
    /// 慢速拆读段（拼读类题目）：非空时示范音按段慢读并高亮
    var blendSegments: [SpeechSegment] = []
}

/// 拆读过程条：r — en — 人 — rén，播放哪段高亮哪段
struct BlendStripView: View {
    let segments: [SpeechSegment]
    let activeIndex: Int
    var color: Color = Theme.purple

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                if index > 0 {
                    Text(index == segments.count - 1 ? "=" : "—")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.4))
                }
                Text(segment.display)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(activeIndex == index ? .white : Theme.ink)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(activeIndex == index ? color : .white,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .scaleEffect(activeIndex == index ? 1.12 : 1.0)
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: activeIndex)
    }
}

struct MCQuestionView: View {
    let question: MCQuestion
    let onAnswer: (Bool) -> Void
    @State private var picked: String?
    @State private var feedback = ""
    @State private var blendActive = -1

    private func playDemo() {
        if !question.blendSegments.isEmpty {
            Speaker.shared.speakSegments(question.blendSegments) { blendActive = $0 }
        } else if let text = question.speakText {
            Speaker.shared.speak(text, slow: true)
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            Text(question.prompt)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            if !question.blendSegments.isEmpty {
                BlendStripView(segments: question.blendSegments, activeIndex: blendActive)
            }
            if question.speakText != nil || !question.blendSegments.isEmpty {
                BigButton(title: "听一听", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                    playDemo()
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                      spacing: 14) {
                ForEach(question.options, id: \.self) { option in
                    Button { pick(option) } label: {
                        Text(option)
                            .font(.system(size: 30, weight: .heavy, design: .rounded))
                            .foregroundStyle(picked == option ? .white : Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 76)
                            .background(optionColor(option), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
            if !feedback.isEmpty {
                Text(feedback)
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.orange)
            }
        }
        .onAppear { playDemo() }
    }

    private func optionColor(_ option: String) -> Color {
        guard let picked else { return .white }
        if option == question.answer { return Theme.green }
        if option == picked { return Theme.pink }
        return .white
    }

    private func pick(_ option: String) {
        guard picked == nil else { return }
        picked = option
        let correct = option == question.answer
        feedback = correct ? "答对啦！🎉" : "正确答案是「\(question.answer)」"
        if correct { Speaker.shared.speak("对啦！") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { onAnswer(correct) }
    }
}

enum QuestionMaker {
    static func options(answer: String, pool: [String], count: Int = 4) -> [String] {
        var result = [answer]
        for candidate in pool.shuffled() where result.count < count {
            if !result.contains(candidate) { result.append(candidate) }
        }
        return result.shuffled()
    }

    static func lessonQuestions(card: PinyinCard, unit: CourseUnit) -> [MCQuestion] {
        let siblings = unit.cards.filter { $0.id != card.id }
        var questions: [MCQuestion] = []
        // 听音选拼音
        var pinyinPool = siblings.map(\.examplePinyin)
        if let variant = QuizFactory.toneVariant(of: card.examplePinyin) { pinyinPool.append(variant) }
        questions.append(MCQuestion(
            prompt: "听一听，选出正确的拼音",
            speakText: card.example,
            options: options(answer: card.examplePinyin, pool: pinyinPool),
            answer: card.examplePinyin))
        // 看图选汉字
        questions.append(MCQuestion(
            prompt: "\(card.emoji) 这个字是哪个？",
            speakText: nil,
            options: options(answer: card.example, pool: siblings.map(\.example)),
            answer: card.example))
        // 认拼音本身
        questions.append(MCQuestion(
            prompt: "「\(card.example)」的拼音里有哪个？",
            speakText: card.example,
            options: options(answer: card.symbol, pool: siblings.map(\.symbol)),
            answer: card.symbol))
        return questions
    }

    static func blendQuestion(card: PinyinCard, unit: CourseUnit) -> MCQuestion {
        let siblings = unit.cards.filter { $0.id != card.id }
        return MCQuestion(
            prompt: "拼一拼：哪个是「\(card.example)」的拼音？",
            speakText: card.example,
            options: options(answer: card.examplePinyin, pool: siblings.map(\.examplePinyin)),
            answer: card.examplePinyin,
            blendSegments: BlendSpeech.segments(pinyin: card.examplePinyin, hanzi: card.example))
    }
}

// MARK: - 课程地图

struct CourseMapView: View {
    @EnvironmentObject var store: Store
    @State private var lesson: PinyinCard?
    @State private var showReview = false

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                VStack(spacing: 8) {
                    Text("🗺️ 拼音课程地图")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.blue)
                    Text("学完一课解锁下一课，已经学了 \(store.completedLessons.count) / 63 课")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .padding(.top, 54)

                BigButton(title: "🔁 复习已学的", systemImage: "arrow.counterclockwise",
                          color: Theme.purple) { showReview = true }
                    .padding(.horizontal, 20)

                ForEach(CourseData.units) { unit in
                    unitSection(unit)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(Theme.sky)
        .fullScreenCover(item: $lesson) { card in
            LessonView(card: card) { lesson = nil }
                .environmentObject(store)
        }
        .fullScreenCover(isPresented: $showReview) {
            ReviewView { showReview = false }
                .environmentObject(store)
        }
    }

    private func unitSection(_ unit: CourseUnit) -> some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                Text(unit.emoji).font(.system(size: 34))
                Text(unit.title)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(unit.color)
                Spacer()
                Text("\(unit.cards.filter { store.completedLessons.contains($0.id) }.count)/\(unit.cards.count) ⭐")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
            }
            // 蜿蜒路径：每行 4 个节点，左右交替偏移
            let rows = stride(from: 0, to: unit.cards.count, by: 4).map {
                Array(unit.cards[$0..<min($0 + 4, unit.cards.count)])
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                HStack(spacing: 14) {
                    if rowIndex % 2 == 1 { Spacer(minLength: 30) }
                    ForEach(row) { card in
                        lessonNode(card, unit: unit)
                    }
                    if rowIndex % 2 == 0 { Spacer(minLength: 30) }
                }
            }
        }
        .padding(20)
        .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: unit.color.opacity(0.15), radius: 12, y: 6)
    }

    private func lessonNode(_ card: PinyinCard, unit: CourseUnit) -> some View {
        let done = store.completedLessons.contains(card.id)
        let unlocked = CourseData.isUnlocked(card, completed: store.completedLessons)
        return Button {
            if unlocked { lesson = card }
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .fill(done ? unit.color : (unlocked ? .white : Color.gray.opacity(0.25)))
                        .frame(width: 72, height: 72)
                        .overlay(Circle().strokeBorder(unit.color.opacity(unlocked ? 0.7 : 0.25), lineWidth: 3))
                        .shadow(color: unit.color.opacity(0.3), radius: 8, y: 4)
                    Text(unlocked ? card.symbol : "🔒")
                        .font(.system(size: card.symbol.count > 2 ? 20 : 26,
                                      weight: .heavy, design: .rounded))
                        .foregroundStyle(done ? .white : Theme.ink)
                }
                Text(done ? "⭐⭐⭐" : (unlocked ? "开始学" : "未解锁"))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.55))
            }
        }
        .buttonStyle(PressScaleStyle())
    }
}

// MARK: - 每课四步：认 → 读 → 练 → 拼

struct LessonView: View {
    @EnvironmentObject var store: Store
    let card: PinyinCard
    let close: () -> Void

    @State private var step = 0 // 0认 1读 2练 3拼 4完成
    @State private var quizIndex = 0
    @State private var quizCorrect = 0
    @State private var questions: [MCQuestion] = []
    @State private var blend: MCQuestion?
    @StateObject private var recognizer = Recognizer()
    @State private var readFeedback = ""
    @State private var listening = false
    @State private var showConfetti = false
    @State private var blendActive = -1

    private var cardSegments: [SpeechSegment] {
        BlendSpeech.segments(pinyin: card.examplePinyin, hanzi: card.example)
    }
    private func playCardBlend() {
        Speaker.shared.speakSegments(cardSegments) { blendActive = $0 }
    }

    private var unit: CourseUnit {
        CourseData.units.first { $0.cards.contains(card) } ?? CourseData.units[0]
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button(action: close) {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                        Text("课程地图")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .padding(.horizontal, 13).padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                }
                .buttonStyle(PressScaleStyle())
                Spacer()
                Text("第 \(lessonNumber) 课 · \(unit.title)")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(unit.color)
                Spacer()
                Color.clear.frame(width: 104, height: 1)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            stepDots
            Spacer()
            stepContent
            Spacer()
        }
        .background(Theme.sky)
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear {
            questions = QuestionMaker.lessonQuestions(card: card, unit: unit)
            blend = QuestionMaker.blendQuestion(card: card, unit: unit)
            Speaker.shared.speak(card.spokenText, slow: true)
        }
        .onDisappear { recognizer.stop() }
    }

    private var lessonNumber: Int {
        (CourseData.allLessons.firstIndex { $0.card.id == card.id } ?? 0) + 1
    }

    private var stepDots: some View {
        HStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { i in
                VStack(spacing: 4) {
                    Circle()
                        .fill(i <= step ? unit.color : Color.gray.opacity(0.3))
                        .frame(width: 16, height: 16)
                    Text(["认", "读", "练", "拼"][i])
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(i <= step ? unit.color : Theme.ink.opacity(0.4))
                }
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0: recognizeStep
        case 1: readStep
        case 2: quizStep
        case 3: blendStep
        default: doneStep
        }
    }

    private var recognizeStep: some View {
        VStack(spacing: 20) {
            Text(card.emoji).font(.system(size: 90))
            Text(card.symbol)
                .font(.system(size: 110, weight: .heavy, design: .rounded))
                .foregroundStyle(unit.color)
            Text("\(card.example) \(card.examplePinyin)")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(card.hint)
                .font(.system(size: 22, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.65))
            BigButton(title: "听一听", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                Speaker.shared.speak(card.spokenText, slow: true)
            }
            BigButton(title: "我认识啦，下一步", systemImage: "arrow.right", color: unit.color) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { step = 1 }
                playCardBlend()
            }
        }
        .padding(.horizontal, 24)
    }

    private var readStep: some View {
        VStack(spacing: 20) {
            Text("跟着读一读")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(card.example)
                .font(.system(size: 100, weight: .heavy, design: .rounded))
                .foregroundStyle(unit.color)
            Text(card.examplePinyin)
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.7))
            BlendStripView(segments: cardSegments, activeIndex: blendActive, color: unit.color)
            if !readFeedback.isEmpty {
                Text(readFeedback)
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.orange)
                    .multilineTextAlignment(.center)
            }
            BigButton(title: "听示范", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                playCardBlend()
            }
            ListeningStatusView(recognizer: recognizer)
            BigButton(title: listening ? "正在听你读…" : "我来读",
                      systemImage: "mic.fill", color: Theme.green) {
                startListening()
            }
            Button("先跳过这一步") {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { step = 2 }
            }
            .font(.system(size: 18, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.ink.opacity(0.55))
        }
        .padding(.horizontal, 24)
    }

    private func startListening() {
        guard !listening else { return }
        listening = true
        readFeedback = "大声读出来吧 🎤"
        Task {
            let granted = await recognizer.requestPermissions()
            guard granted else {
                listening = false
                readFeedback = "需要麦克风权限才能跟读哦"
                return
            }
            await recognizer.start(hint: card.example) { heard in
                listening = false
                if PinyinMatch.isMatch(heard: heard, targetHanzi: card.example) {
                    readFeedback = "读得真准！🎉"
                    Speaker.shared.speak("太棒了！读得真准！")
                    showConfetti = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                        showConfetti = false
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { step = 2 }
                    }
                } else {
                    readFeedback = "没听清，再试一次，你可以的 💪"
                }
            }
        }
    }

    private var quizStep: some View {
        VStack(spacing: 16) {
            Text("小练习 \(min(quizIndex + 1, questions.count)) / \(questions.count)")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(unit.color)
            if quizIndex < questions.count {
                MCQuestionView(question: questions[quizIndex]) { correct in
                    if correct { quizCorrect += 1 }
                    quizIndex += 1
                    if quizIndex >= questions.count {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { step = 3 }
                    }
                }
                .id(questions[quizIndex].id)
            }
        }
        .padding(.horizontal, 24)
    }

    private var blendStep: some View {
        VStack(spacing: 16) {
            Text("拼一拼")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(unit.color)
            if let blend {
                MCQuestionView(question: blend) { _ in
                    finishLesson()
                }
                .id(blend.id)
            }
        }
        .padding(.horizontal, 24)
    }

    private func finishLesson() {
        store.completeLesson(card.id)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { step = 4 }
        showConfetti = true
        Speaker.shared.speak("太棒了，这节课学完啦！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showConfetti = false }
    }

    private var doneStep: some View {
        VStack(spacing: 18) {
            Text("🎉").font(.system(size: 90))
            Text("这一课学完啦！")
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("⭐⭐⭐ 奖励 3 颗星")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.orange)
            BigButton(title: "回课程地图", systemImage: "map.fill", color: unit.color) {
                close()
            }
        }
        .padding(30)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: unit.color.opacity(0.2), radius: 16, y: 8)
        .padding(.horizontal, 24)
    }
}

// MARK: - 拼读小课堂

enum BlendData {
    static let initials = Curriculum.initials.map(\.symbol)
    static let finals = ["a", "o", "e", "i", "u", "ü", "ai", "ei", "ui", "ao", "ou", "iu",
                         "ie", "üe", "er", "an", "en", "in", "un", "ün", "ang", "eng", "ing", "ong"]

    /// 拼读音节（第一声标调）：b + a = bā；j/q/x/y + ü 写 u
    static func syllable(initial: String, final: String) -> String {
        var f = final
        if ["j", "q", "x", "y"].contains(initial) {
            f = f.replacingOccurrences(of: "ü", with: "u")
        }
        let tone1: [Character: Character] = ["a": "ā", "o": "ō", "e": "ē",
                                             "i": "ī", "u": "ū", "ü": "ǖ"]
        var chars = Array(f)
        // 标调规则：有 a 标 a，没 a 找 o、e，iu 并列标在后面
        let target: Character? = chars.contains("a") ? "a"
            : chars.contains("o") ? "o"
            : chars.contains("e") ? "e"
            : chars.last(where: { tone1[$0] != nil })
        if let target, let index = chars.lastIndex(of: target), let marked = tone1[target] {
            chars[index] = marked
        }
        return initial + String(chars)
    }
}

struct BlendView: View {
    @EnvironmentObject var store: Store
    @State private var mode = 0 // 0拼读表 1听音拼 2跟读拼
    @State private var question: MCQuestion?
    @State private var feedback = ""
    @State private var score = 0
    @State private var round = 0
    @StateObject private var recognizer = Recognizer()
    @State private var listening = false
    @State private var readTarget: ReadItem?
    @State private var readFeedback = ""
    @State private var tableSegments: [SpeechSegment] = []
    @State private var blendActive = -1

    private func playSegments(_ segments: [SpeechSegment]) {
        Speaker.shared.speakSegments(segments) { blendActive = $0 }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("🧩 拼读小课堂")
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.purple)
                .padding(.top, 54)
            HStack(spacing: 10) {
                modeChip(0, "拼读表")
                modeChip(1, "听音拼")
                modeChip(2, "跟读拼")
            }
            Group {
                switch mode {
                case 1: listenBlend
                case 2: readBlend
                default: blendTable
                }
            }
            Spacer(minLength: 8)
        }
        .background(Theme.sky)
        .onDisappear { recognizer.stop() }
    }

    private func modeChip(_ index: Int, _ title: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { mode = index }
            if index == 1 { newListenQuestion() }
            if index == 2 { newReadTarget() }
        } label: {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(mode == index ? .white : Theme.ink.opacity(0.65))
                .padding(.horizontal, 22).padding(.vertical, 11)
                .background(mode == index ? Theme.purple : .white, in: Capsule())
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        }
        .buttonStyle(PressScaleStyle())
    }

    private var blendTable: some View {
        VStack(spacing: 12) {
            if tableSegments.isEmpty {
                Text("点一个音节，慢慢拼给你听")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
            } else {
                BlendStripView(segments: tableSegments, activeIndex: blendActive)
            }
            blendTableGrid
        }
    }

    private var blendTableGrid: some View {
        ScrollView([.vertical, .horizontal], showsIndicators: false) {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    cell(text: "声\\韵", color: Theme.purple, filled: true)
                    ForEach(BlendData.finals, id: \.self) { final in
                        cell(text: final, color: Theme.orange, filled: true)
                    }
                }
                ForEach(BlendData.initials, id: \.self) { initial in
                    HStack(spacing: 8) {
                        cell(text: initial, color: Theme.blue, filled: true)
                        ForEach(BlendData.finals, id: \.self) { final in
                            let syllable = BlendData.syllable(initial: initial, final: final)
                            Button {
                                tableSegments = BlendSpeech.segments(initial: initial, final: final,
                                                                     syllable: syllable)
                                playSegments(tableSegments)
                            } label: {
                                Text(syllable)
                                    .font(.system(size: 19, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                    .frame(width: 64, height: 48)
                                    .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                            }
                            .buttonStyle(PressScaleStyle())
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    private func cell(text: String, color: Color, filled: Bool) -> some View {
        Text(text)
            .font(.system(size: 19, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 64, height: 48)
            .background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var listenBlend: some View {
        VStack(spacing: 18) {
            Text("听一听，选出拼读的拼音 · 得分 \(score)")
                .font(.system(size: 23, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            if let question {
                MCQuestionView(question: question) { correct in
                    if correct { score += 10; store.addStars(1) }
                    round += 1
                    newListenQuestion()
                }
                .id(question.id)
            }
            if !feedback.isEmpty {
                Text(feedback).font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.orange)
            }
        }
        .padding(.horizontal, 24)
        .onAppear { if question == nil { newListenQuestion() } }
    }

    private func newListenQuestion() {
        let pool = Curriculum.readItems.filter { $0.level == 1 }
        guard let item = pool.randomElement() else { return }
        let (initial, final) = QuizFactory.splitSyllable(item.pinyin)
        let answer = "\(initial) + \(final)"
        var options = [answer]
        for other in pool.shuffled() where options.count < 4 {
            let (i2, f2) = QuizFactory.splitSyllable(other.pinyin)
            let candidate = "\(i2) + \(f2)"
            if !options.contains(candidate) { options.append(candidate) }
        }
        question = MCQuestion(prompt: "「\(item.hanzi)」 \(item.emoji) 是怎么拼的？",
                              speakText: item.hanzi,
                              options: options.shuffled(), answer: answer,
                              blendSegments: BlendSpeech.segments(pinyin: item.pinyin, hanzi: item.hanzi))
    }

    private var readBlend: some View {
        VStack(spacing: 20) {
            Text("拼一拼，再读出来")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            if let readTarget {
                BlendStripView(segments: BlendSpeech.segments(pinyin: readTarget.pinyin,
                                                              hanzi: readTarget.hanzi),
                               activeIndex: blendActive)
                Text("\(readTarget.emoji) \(readTarget.hanzi) \(readTarget.pinyin)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
            }
            if !readFeedback.isEmpty {
                Text(readFeedback)
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.orange)
            }
            BigButton(title: "听示范", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                if let readTarget {
                    playSegments(BlendSpeech.segments(pinyin: readTarget.pinyin, hanzi: readTarget.hanzi))
                }
            }
            ListeningStatusView(recognizer: recognizer)
            BigButton(title: listening ? "正在听你读…" : "我来读",
                      systemImage: "mic.fill", color: Theme.green) {
                startReadListening()
            }
            BigButton(title: "换一个", systemImage: "arrow.counterclockwise", color: Theme.blue) {
                newReadTarget()
            }
        }
        .padding(.horizontal, 24)
        .onAppear { if readTarget == nil { newReadTarget() } }
    }

    private func newReadTarget() {
        readTarget = Curriculum.readItems.filter { $0.level == 1 }.randomElement()
        readFeedback = ""
        if let readTarget {
            playSegments(BlendSpeech.segments(pinyin: readTarget.pinyin, hanzi: readTarget.hanzi))
        }
    }

    private func startReadListening() {
        guard !listening, let readTarget else { return }
        listening = true
        Task {
            let granted = await recognizer.requestPermissions()
            guard granted else {
                listening = false
                readFeedback = "需要麦克风权限才能跟读哦"
                return
            }
            await recognizer.start(hint: readTarget.hanzi) { heard in
                listening = false
                if PinyinMatch.isMatch(heard: heard, targetHanzi: readTarget.hanzi) {
                    readFeedback = "拼读正确！🎉"
                    Speaker.shared.speak("太棒了！读得真准！")
                    store.addStars(1)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { newReadTarget() }
                } else {
                    readFeedback = "没听清，再试一次 💪"
                }
            }
        }
    }
}

// MARK: - 拼音测验（单元测验 + 综合测验）

struct TestView: View {
    @EnvironmentObject var store: Store
    @State private var activeTest: TestSession?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Text("📝 拼音测验")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.pink)
                    Text("测一测学得怎么样，成绩会记下来给爸爸妈妈看")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 54)

                testCard(emoji: "🏅", title: "综合测验", subtitle: "全部拼音混合出题，15 题",
                         color: Theme.orange) {
                    activeTest = TestSession(name: "综合测验", cards: CourseData.units.flatMap(\.cards))
                }
                ForEach(CourseData.units) { unit in
                    testCard(emoji: unit.emoji, title: "\(unit.title)单元测验",
                             subtitle: "\(unit.cards.count) 个拼音，10 题", color: unit.color) {
                        activeTest = TestSession(name: "\(unit.title)测验", cards: unit.cards)
                    }
                }

                if !store.testRecords.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("📊 成绩记录")
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        ForEach(Array(store.testRecords.prefix(10).enumerated()), id: \.offset) { _, record in
                            let parts = record.components(separatedBy: "|")
                            if parts.count == 4 {
                                HStack {
                                    Text(parts[0]).font(.system(size: 18, weight: .bold, design: .rounded))
                                    Spacer()
                                    Text("\(parts[1]) / \(parts[2]) 分")
                                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                                        .foregroundStyle(Theme.blue)
                                    Text(parts[3])
                                        .font(.system(size: 15, design: .rounded))
                                        .foregroundStyle(Theme.ink.opacity(0.5))
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(Theme.cream)
        .fullScreenCover(item: $activeTest) { session in
            TestSessionView(session: session) { activeTest = nil }
                .environmentObject(store)
        }
    }

    private func testCard(emoji: String, title: String, subtitle: String,
                          color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Text(emoji).font(.system(size: 48))
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(subtitle)
                        .font(.system(size: 16, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                }
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(color)
            }
            .padding(20)
            .background(.white, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: color.opacity(0.18), radius: 12, y: 6)
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct TestSession: Identifiable {
    let id = UUID()
    let name: String
    let cards: [PinyinCard]
    var questionCount: Int { cards.count > 20 ? 15 : 10 }
}

struct TestSessionView: View {
    @EnvironmentObject var store: Store
    let session: TestSession
    let close: () -> Void

    @State private var questions: [MCQuestion] = []
    @State private var index = 0
    @State private var correctCount = 0
    @State private var wrongNotes: [String] = []
    @State private var finished = false
    @State private var showConfetti = false
    @StateObject private var recognizer = Recognizer()
    @State private var listening = false
    @State private var readFeedback = ""
    @State private var readCard: PinyinCard?

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button(action: close) {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                        Text("测验")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .padding(.horizontal, 13).padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                }
                .buttonStyle(PressScaleStyle())
                Spacer()
                Text(session.name)
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.pink)
                Spacer()
                Color.clear.frame(width: 84, height: 1)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            if finished {
                resultView
            } else if index < questions.count {
                Text("第 \(index + 1) / \(questions.count + 1) 题")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                Spacer()
                MCQuestionView(question: questions[index]) { correct in
                    if correct {
                        correctCount += 1
                    } else {
                        wrongNotes.append("\(questions[index].prompt) → \(questions[index].answer)")
                    }
                    index += 1
                }
                .id(questions[index].id)
                .padding(.horizontal, 24)
                Spacer()
            } else {
                readQuestionView
            }
        }
        .background(Theme.cream)
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { buildQuestions() }
        .onDisappear { recognizer.stop() }
    }

    private func buildQuestions() {
        // 洗牌袋：单元内卡片洗牌抽题，一轮不重复
        let picked = Array(session.cards.shuffled().prefix(session.questionCount - 1))
        questions = picked.enumerated().map { i, card in
            let unit = CourseData.units.first { $0.cards.contains(card) } ?? CourseData.units[0]
            let all = QuestionMaker.lessonQuestions(card: card, unit: unit)
                + [QuestionMaker.blendQuestion(card: card, unit: unit)]
            return all[i % all.count]
        }
        readCard = session.cards.randomElement()
    }

    private var readQuestionView: some View {
        VStack(spacing: 20) {
            Text("最后一题：跟读")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.pink)
            if let readCard {
                Text(readCard.emoji).font(.system(size: 70))
                Text(readCard.example)
                    .font(.system(size: 90, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(readCard.examplePinyin)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
            }
            if !readFeedback.isEmpty {
                Text(readFeedback)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.orange)
            }
            BigButton(title: "听示范", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                if let readCard { Speaker.shared.speak(readCard.example, slow: true) }
            }
            ListeningStatusView(recognizer: recognizer)
            BigButton(title: listening ? "正在听你读…" : "我来读",
                      systemImage: "mic.fill", color: Theme.green) {
                startReadListening()
            }
            Button("读不出来，跳过") { finishTest(readCorrect: false) }
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.55))
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    private func startReadListening() {
        guard !listening, let readCard else { return }
        listening = true
        Task {
            let granted = await recognizer.requestPermissions()
            guard granted else {
                listening = false
                readFeedback = "需要麦克风权限哦"
                return
            }
            await recognizer.start(hint: readCard.example) { heard in
                listening = false
                if PinyinMatch.isMatch(heard: heard, targetHanzi: readCard.example) {
                    readFeedback = "读得真准！🎉"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                        finishTest(readCorrect: true)
                    }
                } else {
                    readFeedback = "没听清，再试一次 💪"
                }
            }
        }
    }

    private func finishTest(readCorrect: Bool) {
        if readCorrect { correctCount += 1 }
        else if let readCard { wrongNotes.append("跟读「\(readCard.example)」") }
        let total = questions.count + 1
        store.addTestRecord(name: session.name, score: correctCount, total: total)
        store.addStars(max(1, correctCount / 3))
        finished = true
        showConfetti = true
        Speaker.shared.speak("测验完成，你真棒！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showConfetti = false }
    }

    private var resultView: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("🏅").font(.system(size: 84))
                Text("测验完成！")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("得分 \(correctCount) / \(questions.count + 1)")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.blue)
                Text("奖励 \(max(1, correctCount / 3)) 颗星 ⭐")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.orange)
                if wrongNotes.isEmpty {
                    Text("全部答对，太厉害了！🎉")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.green)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("错题回顾")
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        ForEach(Array(wrongNotes.enumerated()), id: \.offset) { _, note in
                            Text("· \(note)")
                                .font(.system(size: 18, design: .rounded))
                                .foregroundStyle(Theme.ink.opacity(0.75))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                BigButton(title: "回测验页", systemImage: "house.fill", color: Theme.pink) {
                    close()
                }
            }
            .padding(24)
        }
    }
}

// MARK: - 复习

struct ReviewView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    @State private var questions: [MCQuestion] = []
    @State private var index = 0
    @State private var correctCount = 0
    @State private var finished = false

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button(action: close) {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                        Text("课程地图")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .padding(.horizontal, 13).padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                }
                .buttonStyle(PressScaleStyle())
                Spacer()
                Text("🔁 复习")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.purple)
                Spacer()
                Color.clear.frame(width: 104, height: 1)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            if finished {
                Spacer()
                VStack(spacing: 18) {
                    Text("🎉").font(.system(size: 84))
                    Text("复习完成！答对 \(correctCount) / \(questions.count)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    BigButton(title: "回课程地图", systemImage: "map.fill", color: Theme.purple) {
                        close()
                    }
                }
                .padding(30)
                .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
                .padding(.horizontal, 24)
                Spacer()
            } else if questions.isEmpty {
                Spacer()
                Text("还没有学完的课程，先去课程地图学一课吧 🗺️")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                Spacer()
            } else if index < questions.count {
                Text("第 \(index + 1) / \(questions.count) 题")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                Spacer()
                MCQuestionView(question: questions[index]) { correct in
                    if correct { correctCount += 1; store.addStars(1) }
                    index += 1
                    if index >= questions.count { finished = true }
                }
                .id(questions[index].id)
                .padding(.horizontal, 24)
                Spacer()
            }
        }
        .background(Theme.sky)
        .onAppear { buildQuestions() }
    }

    private func buildQuestions() {
        let learned = CourseData.allLessons.filter { store.completedLessons.contains($0.card.id) }
        // 错题优先：错题本里的字对应的课排前面，其余洗牌
        let wrongHanzi = Set(Curriculum.readItems.filter { store.wrongItemIDs.contains($0.id) }.map(\.hanzi))
        let priority = learned.filter { wrongHanzi.contains($0.card.example) }.shuffled()
        let rest = learned.filter { !wrongHanzi.contains($0.card.example) }.shuffled()
        questions = Array((priority + rest).prefix(10)).enumerated().map { i, lesson in
            let all = QuestionMaker.lessonQuestions(card: lesson.card, unit: lesson.unit)
            return all[i % all.count]
        }
    }
}
