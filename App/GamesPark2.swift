import SwiftUI

// MARK: - 拖拽拼读：把声母拖到韵母身上

struct DragBlendView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let total = 8
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var pair: BlendPair = ParkData.blends[0]
    @State private var chips: [String] = []
    @State private var dragOffsets: [String: CGSize] = [:]
    @State private var solved = false
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var confettiKey = 0

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: total, again: restart, close: close)
        } else {
            ZStack {
                Theme.sky.ignoresSafeArea()
                if solved { ConfettiView().id(confettiKey) }
                VStack(spacing: 16) {
                    ParkHeader(title: "拖拽拼读", color: Theme.blue,
                               score: score, total: total, close: close)
                    HStack(alignment: .center, spacing: 10) {
                        PandaView(mood: mood, size: 76)
                        Text(solved ? "\(pair.initial) + \(pair.final) = \(pair.pinyin) \(pair.hanzi)！"
                                    : "把对的声母拖到韵母身上")
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    // 目标区：韵母大卡片
                    ZStack {
                        RoundedRectangle(cornerRadius: 36, style: .continuous)
                            .fill(.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 36, style: .continuous)
                                    .strokeBorder(solved ? Theme.green : Theme.blue.opacity(0.5),
                                                  style: StrokeStyle(lineWidth: 4, dash: solved ? [] : [10, 8]))
                            )
                            .shadow(color: Theme.blue.opacity(0.18), radius: 14, y: 6)
                        if solved {
                            VStack(spacing: 6) {
                                Text(pair.emoji).font(.system(size: 64))
                                Text("\(pair.pinyin)  \(pair.hanzi)")
                                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Theme.green)
                            }
                            .transition(.scale.combined(with: .opacity))
                        } else {
                            VStack(spacing: 6) {
                                Text("？ + \(pair.final)")
                                    .font(.system(size: 58, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Theme.blue)
                                Text("听一听，要拼的是这个字")
                                    .font(.system(size: 18, design: .rounded))
                                    .foregroundStyle(Theme.ink.opacity(0.55))
                            }
                        }
                    }
                    .frame(height: 210)
                    .padding(.horizontal, 24)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: solved)

                    Button {
                        Speaker.shared.speak(pair.hanzi)
                    } label: {
                        Label("听一听", systemImage: "speaker.wave.2.fill")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 26).padding(.vertical, 13)
                            .background(Theme.orange, in: Capsule())
                    }
                    .buttonStyle(PressScaleStyle())

                    Spacer()
                    Text("👆 按住声母，往上拖")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                    HStack(spacing: 16) {
                        ForEach(Array(chips.enumerated()), id: \.offset) { index, chip in
                            chipView(chip, color: Theme.candy[index % Theme.candy.count])
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 44)
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("拖拽拼读。把对的声母拖到韵母身上，拼出汉字。")
                    nextRound()
                }
            }
        }
    }

    private func chipView(_ chip: String, color: Color) -> some View {
        Text(chip)
            .font(.system(size: 42, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 92, height: 92)
            .background(color, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: color.opacity(0.4), radius: 10, y: 5)
            .offset(dragOffsets[chip] ?? .zero)
            .scaleEffect((dragOffsets[chip] ?? .zero) == .zero ? 1 : 1.12)
            .zIndex((dragOffsets[chip] ?? .zero) == .zero ? 0 : 2)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        guard !solved else { return }
                        dragOffsets[chip] = value.translation
                    }
                    .onEnded { value in
                        guard !solved else { return }
                        if value.translation.height < -110 {
                            if chip == pair.initial {
                                solved = true
                                score += 1
                                mood = .happy
                                confettiKey += 1
                                dragOffsets[chip] = .zero
                                Speaker.shared.speak("\(pair.hanzi)。\(pair.pinyin)。")
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { advance() }
                                return
                            } else {
                                mood = .oops
                                ParkPraise.oops()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { mood = .idle }
                            }
                        }
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                            dragOffsets[chip] = .zero
                        }
                    }
            )
    }

    private func nextRound() {
        pair = bag.next()
        var options: Set<String> = [pair.initial]
        while options.count < 3 {
            options.insert(ParkData.initials.randomElement() ?? "b")
        }
        chips = Array(options).shuffled()
        dragOffsets = [:]
        solved = false
        mood = .idle
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            Speaker.shared.speak(pair.hanzi)
        }
    }

    private func advance() {
        round += 1
        if round >= total {
            finished = true
            store.addStars(score)
            Speaker.shared.speak("太棒啦！拖拽拼读完成！")
        } else {
            nextRound()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        nextRound()
    }
}

// MARK: - 声调滑梯：手指沿声调线滑

struct ToneSlideView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let total = 8
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var pair: BlendPair = ParkData.blends[0]
    @State private var tone = 1
    @State private var points: [CGPoint] = []
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var message = ""
    @State private var birdFly = false

    private var toneless: String { pair.initial + pair.final }
    private var toneName: String { ["", "一声", "二声", "三声", "四声"][tone] }
    private var toneMark: String { ["", "ˉ", "ˊ", "ˇ", "ˋ"][tone] }

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: total, again: restart, close: close)
        } else {
            ZStack {
                Theme.sky.ignoresSafeArea()
                VStack(spacing: 14) {
                    ParkHeader(title: "声调滑梯", color: Theme.pink,
                               score: score, total: total, close: close)
                    HStack(spacing: 10) {
                        PandaView(mood: mood, size: 72)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(pair.emoji) \(pair.hanzi)  \(pair.pinyin)")
                                .font(.system(size: 34, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text(message.isEmpty ? "这是\(toneName)，手指画出\(toneName)的线" : message)
                                .font(.system(size: 20, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.pink)
                        }
                        Spacer()
                        Button {
                            Speaker.shared.speak(pair.hanzi)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 58, height: 58)
                                .background(Theme.orange, in: Circle())
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                    .padding(.horizontal, 20)

                    // 四种声调线示意
                    HStack(spacing: 12) {
                        ForEach(1...4, id: \.self) { t in
                            VStack(spacing: 2) {
                                TonePathShape(tone: t)
                                    .stroke(t == tone ? Theme.pink : Theme.ink.opacity(0.25),
                                            style: StrokeStyle(lineWidth: t == tone ? 6 : 4, lineCap: .round))
                                    .frame(width: 62, height: 34)
                                Text(["", "一声", "二声", "三声", "四声"][t])
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(t == tone ? Theme.pink : Theme.ink.opacity(0.45))
                            }
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(t == tone ? Theme.pink.opacity(0.12) : .white.opacity(0.6),
                                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 20)

                    // 滑梯画布
                    GeometryReader { geo in
                        ZStack {
                            RoundedRectangle(cornerRadius: 32, style: .continuous)
                                .fill(.white)
                                .shadow(color: Theme.pink.opacity(0.15), radius: 14, y: 6)
                            TonePathShape(tone: tone)
                                .stroke(Theme.pink.opacity(0.22),
                                        style: StrokeStyle(lineWidth: 16, lineCap: .round, dash: [2, 14]))
                                .padding(44)
                            if points.count > 1 {
                                Path { path in
                                    path.move(to: points[0])
                                    for p in points.dropFirst() { path.addLine(to: p) }
                                }
                                .stroke(Theme.pink, style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                            }
                            Text("🐦")
                                .font(.system(size: 52))
                                .position(birdPosition(in: geo.size))
                                .animation(.spring(response: 0.5, dampingFraction: 0.7), value: birdFly)
                            if points.isEmpty {
                                Text("👆 在这里滑一滑")
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.ink.opacity(0.4))
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in points.append(value.location) }
                                .onEnded { _ in judge() }
                        )
                    }
                    .frame(height: 320)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 36)
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("声调滑梯。听一听是第几声，手指画出声调的线。")
                    nextRound()
                }
            }
        }
    }

    private func birdPosition(in size: CGSize) -> CGPoint {
        if birdFly { return CGPoint(x: size.width - 56, y: tone == 4 ? size.height - 70 : 64) }
        if let last = points.last { return last }
        return CGPoint(x: 64, y: tone == 2 ? size.height - 70 : 80)
    }

    private func judge() {
        guard points.count > 4 else { points = []; return }
        let first = points.first!
        let last = points.last!
        let minY = points.map(\.y).min() ?? 0
        let maxY = points.map(\.y).max() ?? 0
        let dy = last.y - first.y
        var drawn = 1
        if maxY - minY < 34 {
            drawn = 1
        } else if dy < -40 {
            drawn = 2
        } else if dy > 40 {
            drawn = 4
        } else {
            drawn = 3
        }
        if drawn == tone {
            score += 1
            mood = .happy
            birdFly = true
            message = "画对啦！\(toneName) \(toneMark)"
            Speaker.shared.speak("\(pair.hanzi)。\(toneName)。太棒了！")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { advance() }
        } else {
            mood = .oops
            message = "你画的是\(["", "一声", "二声", "三声", "四声"][drawn])，再试一次"
            ParkPraise.oops()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                points = []
                mood = .idle
            }
        }
    }

    private func nextRound() {
        // 只出有明确声调的字（跳过轻声）
        var candidate = bag.next()
        var guardCount = 0
        while toneOf(candidate.pinyin) == 0 && guardCount < 30 {
            candidate = bag.next()
            guardCount += 1
        }
        pair = candidate
        tone = max(1, toneOf(pair.pinyin))
        points = []
        birdFly = false
        mood = .idle
        message = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            Speaker.shared.speak(pair.hanzi)
        }
    }

    private func toneOf(_ pinyin: String) -> Int {
        let marks: [(String, Int)] = [("āēīōūǖ", 1), ("áéíóúǘ", 2), ("ǎěǐǒǔǚ", 3), ("àèìòùǜ", 4)]
        for ch in pinyin {
            for (set, t) in marks where set.contains(ch) { return t }
        }
        return 0
    }

    private func advance() {
        round += 1
        if round >= total {
            finished = true
            store.addStars(score)
            Speaker.shared.speak("太棒啦！声调滑梯完成！")
        } else {
            nextRound()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        nextRound()
    }
}

struct TonePathShape: Shape {
    let tone: Int
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        switch tone {
        case 1:
            path.move(to: CGPoint(x: 0, y: h * 0.3))
            path.addLine(to: CGPoint(x: w, y: h * 0.3))
        case 2:
            path.move(to: CGPoint(x: 0, y: h * 0.85))
            path.addLine(to: CGPoint(x: w, y: h * 0.15))
        case 3:
            path.move(to: CGPoint(x: 0, y: h * 0.35))
            path.addQuadCurve(to: CGPoint(x: w, y: h * 0.3),
                              control: CGPoint(x: w * 0.5, y: h * 1.15))
        default:
            path.move(to: CGPoint(x: 0, y: h * 0.15))
            path.addLine(to: CGPoint(x: w, y: h * 0.9))
        }
        return path
    }
}

// MARK: - 过河搭桥：选对桥板，小熊猫一步步过河（拼音/数学混合）

struct BridgeView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let steps = 5
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var step = 0
    @State private var prompt = ""
    @State private var speakText = ""
    @State private var options: [String] = []
    @State private var answer = ""
    @State private var placed: [String] = []
    @State private var wrongPick: String?
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var splash = false

    var body: some View {
        if finished {
            ParkFinishView(score: steps, total: steps, again: restart, close: close)
        } else {
            ZStack {
                LinearGradient(colors: [Theme.sky, Color(red: 0.75, green: 0.9, blue: 1.0)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack(spacing: 14) {
                    ParkHeader(title: "过河搭桥", color: Theme.green,
                               score: step, total: steps, close: close)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(prompt)
                                .font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text("选对桥板，小熊猫才能过河")
                                .font(.system(size: 18, design: .rounded))
                                .foregroundStyle(Theme.ink.opacity(0.6))
                        }
                        Spacer()
                        Button {
                            Speaker.shared.speak(speakText)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 58, height: 58)
                                .background(Theme.orange, in: Circle())
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                    .padding(.horizontal, 20)

                    // 河面 + 桥
                    GeometryReader { geo in
                        let w = geo.size.width
                        let plankW = w / CGFloat(steps + 1)
                        ZStack(alignment: .bottomLeading) {
                            // 河水
                            VStack(spacing: 10) {
                                ForEach(0..<4, id: \.self) { row in
                                    Text(String(repeating: "〰️ ", count: 9))
                                        .font(.system(size: 22))
                                        .opacity(0.55)
                                        .offset(x: row % 2 == 0 ? -14 : 14)
                                }
                            }
                            .frame(width: w, height: 150)
                            .background(Color(red: 0.45, green: 0.75, blue: 0.98),
                                        in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                            // 两岸
                            Text("🌳").font(.system(size: 54))
                                .position(x: plankW * 0.5, y: 56)
                            Text("🏠").font(.system(size: 54))
                                .position(x: w - plankW * 0.5, y: 56)
                            // 已搭桥板
                            ForEach(Array(placed.enumerated()), id: \.offset) { index, label in
                                Text(label)
                                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(width: plankW - 8, height: 44)
                                    .background(Color(red: 0.72, green: 0.5, blue: 0.32),
                                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .position(x: plankW * (CGFloat(index) + 1.5), y: 118)
                                    .transition(.scale.combined(with: .opacity))
                            }
                            // 小熊猫位置
                            PandaView(mood: mood, size: 62)
                                .position(x: plankW * (CGFloat(step) + 0.5), y: 66)
                                .animation(.spring(response: 0.55, dampingFraction: 0.7), value: step)
                            if splash {
                                Text("💦").font(.system(size: 48))
                                    .position(x: plankW * (CGFloat(step) + 1.5), y: 130)
                            }
                        }
                    }
                    .frame(height: 210)
                    .padding(.horizontal, 16)

                    Spacer()
                    Text("点一块桥板")
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                    HStack(spacing: 14) {
                        ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                            Button { pick(option) } label: {
                                Text(option)
                                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, minHeight: 92)
                                    .background(wrongPick == option ? Color.gray : Theme.candy[index % Theme.candy.count],
                                                in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                                    .opacity(wrongPick == option ? 0.45 : 1)
                            }
                            .buttonStyle(PressScaleStyle())
                            .disabled(wrongPick == option)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 44)
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("过河搭桥。答对题目，桥板就会出现，帮小熊猫过河。")
                    nextStep()
                }
            }
        }
    }

    private func nextStep() {
        wrongPick = nil
        splash = false
        if step % 2 == 1 {
            // 数学步
            let a = Int.random(in: 2...9)
            let b = Int.random(in: 1...9)
            if Bool.random() {
                answer = "\(a + b)"
                prompt = "\(a) + \(b) = ？🧮"
                speakText = "\(a)加\(b)等于几？"
            } else {
                let hi = max(a, b), lo = min(a, b)
                answer = "\(hi - lo)"
                prompt = "\(hi) - \(lo) = ？🧮"
                speakText = "\(hi)减\(lo)等于几？"
            }
            var opts: Set<String> = [answer]
            while opts.count < 3 {
                opts.insert("\(max(0, (Int(answer) ?? 0) + Int.random(in: -3...3)))")
            }
            options = Array(opts).shuffled()
        } else {
            let pair = bag.next()
            answer = pair.pinyin
            prompt = "\(pair.emoji) \(pair.hanzi) 的拼音是？"
            speakText = pair.hanzi
            var opts: Set<String> = [pair.pinyin]
            while opts.count < 3 {
                opts.insert(bag.next().pinyin)
            }
            options = Array(opts).shuffled()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            Speaker.shared.speak(speakText)
        }
    }

    private func pick(_ option: String) {
        if option == answer {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                placed.append(option)
                step += 1
            }
            mood = .happy
            if step >= steps {
                Speaker.shared.speak("过河啦！太棒了！")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    finished = true
                    store.addStars(steps)
                }
            } else {
                ParkPraise.speak()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                    mood = .idle
                    nextStep()
                }
            }
        } else {
            wrongPick = option
            splash = true
            mood = .oops
            Speaker.shared.speak("扑通！这块桥板不对，再选一块。")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                splash = false
                mood = .idle
            }
        }
    }

    private func restart() {
        step = 0
        placed = []
        finished = false
        mood = .idle
        nextStep()
    }
}

// MARK: - 拼音消消乐：点两个一样的消除，连击加分

struct EliminateView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let rounds = 3
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var tiles: [Tile] = []
    @State private var selectedID: UUID?
    @State private var combo = 0
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var boomID: UUID?

    struct Tile: Identifiable {
        let id = UUID()
        let label: String
        let hanzi: String
        var gone = false
        let colorIndex: Int
    }

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: rounds * 8, again: restart, close: close)
        } else {
            ZStack {
                Theme.cream.ignoresSafeArea()
                VStack(spacing: 14) {
                    ParkHeader(title: "拼音消消乐", color: Theme.purple,
                               score: score, total: rounds * 8, close: close)
                    HStack(spacing: 10) {
                        PandaView(mood: mood, size: 70)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("点两个一样的拼音")
                                .font(.system(size: 26, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text(combo >= 2 ? "🔥 连击 ×\(combo)！" : "第 \(round + 1) 局 · 消除全部过关")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundStyle(combo >= 2 ? Theme.orange : Theme.ink.opacity(0.6))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                        GridItem(.flexible()), GridItem(.flexible())],
                              spacing: 12) {
                        ForEach(tiles) { tile in
                            tileView(tile)
                        }
                    }
                    .padding(.horizontal, 18)
                    Spacer()
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("拼音消消乐。点两个一样的拼音，把它们消除。")
                    newRound()
                }
            }
        }
    }

    private func tileView(_ tile: Tile) -> some View {
        Button { tap(tile) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(tile.gone ? Color.clear : Theme.candy[tile.colorIndex % Theme.candy.count])
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(selectedID == tile.id ? Theme.ink : Color.clear, lineWidth: 4)
                    )
                    .shadow(color: tile.gone ? .clear : .black.opacity(0.12), radius: 6, y: 3)
                if !tile.gone {
                    VStack(spacing: 2) {
                        Text(tile.label)
                            .font(.system(size: 27, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text(tile.hanzi)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                } else if boomID == tile.id {
                    Text("💥").font(.system(size: 40))
                }
            }
            .frame(height: 96)
            .scaleEffect(selectedID == tile.id ? 1.08 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: selectedID)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: tile.gone)
        }
        .buttonStyle(PressScaleStyle())
        .disabled(tile.gone)
    }

    private func newRound() {
        var pairs: [BlendPair] = []
        var used: Set<String> = []
        while pairs.count < 8 {
            let p = bag.next()
            if !used.contains(p.pinyin) {
                used.insert(p.pinyin)
                pairs.append(p)
            }
        }
        var newTiles: [Tile] = []
        for (index, pair) in pairs.enumerated() {
            newTiles.append(Tile(label: pair.pinyin, hanzi: pair.hanzi, colorIndex: index))
            newTiles.append(Tile(label: pair.pinyin, hanzi: pair.hanzi, colorIndex: index))
        }
        tiles = newTiles.shuffled()
        selectedID = nil
        combo = 0
        mood = .idle
    }

    private func tap(_ tile: Tile) {
        Speaker.shared.speak(tile.hanzi)
        guard let selected = selectedID, selected != tile.id else {
            selectedID = tile.id
            return
        }
        guard let first = tiles.first(where: { $0.id == selected }) else {
            selectedID = tile.id
            return
        }
        if first.label == tile.label {
            combo += 1
            score += 1
            mood = .happy
            boomID = tile.id
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                for i in tiles.indices where tiles[i].id == selected || tiles[i].id == tile.id {
                    tiles[i].gone = true
                }
            }
            selectedID = nil
            if combo >= 3 {
                Speaker.shared.speak("连击！太厉害了！")
            }
            if tiles.allSatisfy({ $0.gone }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { advance() }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { mood = .idle }
            }
        } else {
            combo = 0
            mood = .oops
            selectedID = tile.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { mood = .idle }
        }
    }

    private func advance() {
        round += 1
        if round >= rounds {
            finished = true
            store.addStars(score)
            Speaker.shared.speak("太棒啦！消消乐完成！")
        } else {
            Speaker.shared.speak("这一局消除完啦，下一局！")
            newRound()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        newRound()
    }
}
