import SwiftUI

struct ReadAloudView: View {
    @EnvironmentObject var store: Store
    @State private var level = 1
    @State private var current: ReadItem?
    @StateObject private var recognizer = Recognizer()
    @State private var feedback = ""
    @State private var celebrate = false
    @State private var showConfetti = false
    @State private var blendActive = -1

    private var items: [ReadItem] { Curriculum.readItems.filter { $0.level == level } }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("跟读闯关")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.green)
                    .padding(.top, 20)

                levelPicker

                if let item = current ?? items.first {
                    card(item)
                    buttons(item)
                    if !feedback.isEmpty {
                        Text(feedback)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(celebrate ? Theme.orange : Theme.blue)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    ListeningStatusView(recognizer: recognizer)
                    if !recognizer.heardText.isEmpty && !recognizer.isListening {
                        Text("我听到你读：\(recognizer.heardText)")
                            .font(.system(size: 18, design: .rounded))
                            .foregroundStyle(Theme.ink.opacity(0.6))
                    }
                    if !recognizer.statusMessage.isEmpty && !recognizer.isListening {
                        Text(recognizer.statusMessage)
                            .font(.system(size: 16, design: .rounded))
                            .foregroundStyle(Theme.ink.opacity(0.55))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    progressGrid
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(Theme.cream)
        .overlay { if showConfetti { ConfettiView() } }
        .onAppear { if current == nil { current = items.first } }
    }

    private var levelPicker: some View {
        HStack(spacing: 12) {
            ForEach(1...3, id: \.self) { value in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        level = value
                        current = Curriculum.readItems.first { $0.level == value }
                        blendActive = -1
                        feedback = ""
                        celebrate = false
                    }
                } label: {
                    Text(["单字", "词语", "短句"][value - 1])
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(level == value ? .white : Theme.ink.opacity(0.7))
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(level == value ? Theme.green : .white, in: Capsule())
                        .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
                }
                .buttonStyle(PressScaleStyle())
            }
        }
    }

    private func card(_ item: ReadItem) -> some View {
        VStack(spacing: 14) {
            Text(item.emoji).font(.system(size: 76))
            Text(item.pinyin)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.blue)
            hanziText(item)
            if item.level == 1 {
                BlendStripView(segments: BlendSpeech.segments(pinyin: item.pinyin, hanzi: item.hanzi),
                               activeIndex: blendActive, color: Theme.green)
            } else {
                // 词语/短句：拆读条显示当前正在读的那一组（先整词，再逐字）
                let (group, local) = currentGroup(item)
                BlendStripView(segments: group, activeIndex: local, color: Theme.green)
            }
            if store.completedReadIDs.contains(item.id) {
                Text("⭐ 已经读对过啦")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.orange)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .background(.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .shadow(color: Theme.green.opacity(0.18), radius: 16, y: 8)
    }

    /// 当前拆读组与组内序号：blendActive 是拍平后的全局段号
    private func currentGroup(_ item: ReadItem) -> ([SpeechSegment], Int) {
        let groups = BlendSpeech.wordGroups(pinyin: item.pinyin, hanzi: item.hanzi)
        guard blendActive >= 0 else { return (groups[0], -1) }
        var rest = blendActive
        for group in groups {
            if rest < group.count { return (group, rest) }
            rest -= group.count
        }
        return (groups[0], -1)
    }

    /// 大汉字：逐字拆读时当前字变绿放大，整读时整词不变色
    private func hanziText(_ item: ReadItem) -> some View {
        let groups = item.level == 1 ? [] :
            BlendSpeech.wordGroups(pinyin: item.pinyin, hanzi: item.hanzi)
        var activeChar = -1
        if blendActive >= 0, groups.count > 1 {
            var rest = blendActive
            for (index, group) in groups.enumerated() {
                if rest < group.count { activeChar = index - 1; break }
                rest -= group.count
            }
        }
        return HStack(spacing: 2) {
            ForEach(Array(item.hanzi.enumerated()), id: \.offset) { index, char in
                Text(String(char))
                    .font(.system(size: item.hanzi.count > 4 ? 52 : 76,
                                  weight: .heavy, design: .rounded))
                    .foregroundStyle(index == activeChar ? Theme.green : Theme.ink)
                    .scaleEffect(index == activeChar ? 1.12 : 1.0)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: blendActive)
    }

    private func buttons(_ item: ReadItem) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                BigButton(title: "听一听", systemImage: "speaker.wave.2.fill", color: Theme.orange) {
                    if item.level == 1 {
                        Speaker.shared.speakSegments(
                            BlendSpeech.segments(pinyin: item.pinyin, hanzi: item.hanzi)
                        ) { blendActive = $0 }
                    } else {
                        // 先整读一遍词语/短句，再逐字拆读（l—ao—老，sh—i—师）
                        let flat = BlendSpeech.wordGroups(pinyin: item.pinyin, hanzi: item.hanzi)
                            .flatMap { $0 }
                        Speaker.shared.speakSegments(flat) { blendActive = $0 }
                    }
                }
                BigButton(title: recognizer.isListening ? "正在听…" : "我来读",
                          systemImage: "mic.fill",
                          color: recognizer.isListening ? Theme.pink : Theme.green) {
                    feedback = ""
                    celebrate = false
                    Task {
                        await recognizer.start(hint: item.hanzi) { heard in
                            judge(heard: heard, item: item)
                        }
                    }
                }
            }
            Button {
                nextItem(after: item)
            } label: {
                Text("下一个 →")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.blue)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(PressScaleStyle())
        }
    }

    private var progressGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("这一关的卡片（点一点可以选）")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.7))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 12)], spacing: 12) {
                ForEach(items) { item in
                    Button {
                        current = item
                        blendActive = -1
                        feedback = ""
                        celebrate = false
                    } label: {
                        VStack(spacing: 4) {
                            Text(item.emoji).font(.system(size: 26))
                            Text(item.hanzi)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            if store.completedReadIDs.contains(item.id) {
                                Text("⭐").font(.system(size: 13))
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 84)
                        .background(current?.id == item.id ? Color.yellow.opacity(0.35) : .white,
                                    in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
        }
    }

    private func judge(heard: String, item: ReadItem) {
        if PinyinMatch.isMatch(heard: heard, targetHanzi: item.hanzi) {
            celebrate = true
            let praise = Curriculum.praises.randomElement() ?? "太棒了！"
            feedback = praise
            store.completeRead(item)
            showConfetti = true
            Speaker.shared.speak(praise)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { showConfetti = false }
        } else {
            celebrate = false
            let encourage = Curriculum.encourages.randomElement() ?? "再试一次！"
            feedback = heard.isEmpty ? "我没听清，再大声读一次吧！" : encourage
            Speaker.shared.speak(feedback)
        }
    }

    private func nextItem(after item: ReadItem) {
        guard let index = items.firstIndex(of: item) else { return }
        current = items[(index + 1) % items.count]
        blendActive = -1
        feedback = ""
        celebrate = false
        recognizer.heardText = ""
    }
}
