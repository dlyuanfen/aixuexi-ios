import SwiftUI

// MARK: - 喂小熊猫：听发音，把对的食物拖给它

struct FeedPandaView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let total = 8
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var pair: BlendPair = ParkData.blends[0]
    @State private var foods: [Food] = []
    @State private var dragOffsets: [UUID: CGSize] = [:]
    @State private var eatenID: UUID?
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var confettiKey = 0

    struct Food: Identifiable {
        let id = UUID()
        let emoji: String
        let label: String
        let hanzi: String
    }

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: total, again: restart, close: close)
        } else {
            ZStack {
                Theme.cream.ignoresSafeArea()
                if mood == .happy { ConfettiView().id(confettiKey) }
                VStack(spacing: 14) {
                    ParkHeader(title: "喂小熊猫", color: Theme.orange,
                               score: score, total: total, close: close)
                    Text("小熊猫想吃「\(pair.hanzi)」\(pair.emoji)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text("听一听，把拼音对的食物拖给它")
                        .font(.system(size: 19, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.6))

                    ZStack {
                        Circle()
                            .fill(Theme.orange.opacity(0.14))
                            .frame(width: 240, height: 240)
                        PandaView(mood: mood, size: 150)
                        if eatenID != nil {
                            Text("😋").font(.system(size: 54))
                                .offset(x: 84, y: -70)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.65), value: eatenID)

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
                    Text("👆 按住食物，往上拖给小熊猫")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                    HStack(spacing: 14) {
                        ForEach(foods) { food in
                            foodView(food)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 44)
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("喂小熊猫。听一听小熊猫想吃什么，把拼音对的食物拖给它。")
                    nextRound()
                }
            }
        }
    }

    private func foodView(_ food: Food) -> some View {
        VStack(spacing: 4) {
            Text(food.emoji).font(.system(size: 52))
            Text(food.label)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, minHeight: 118)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Theme.orange.opacity(0.2), radius: 10, y: 5)
        .opacity(eatenID == food.id ? 0 : 1)
        .offset(dragOffsets[food.id] ?? .zero)
        .scaleEffect((dragOffsets[food.id] ?? .zero) == .zero ? 1 : 1.1)
        .zIndex((dragOffsets[food.id] ?? .zero) == .zero ? 0 : 2)
        .gesture(
            DragGesture()
                .onChanged { value in
                    guard eatenID == nil else { return }
                    dragOffsets[food.id] = value.translation
                }
                .onEnded { value in
                    guard eatenID == nil else { return }
                    if value.translation.height < -120 {
                        if food.label == pair.pinyin {
                            eatenID = food.id
                            score += 1
                            mood = .happy
                            confettiKey += 1
                            Speaker.shared.speak("啊呜！好吃！\(pair.hanzi)，\(pair.pinyin)。")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { advance() }
                            return
                        } else {
                            mood = .oops
                            Speaker.shared.speak("不是这个哦，再听一听。")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { mood = .idle }
                        }
                    }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                        dragOffsets[food.id] = .zero
                    }
                }
        )
    }

    private func nextRound() {
        pair = bag.next()
        var labels: [BlendPair] = [pair]
        var used: Set<String> = [pair.pinyin]
        while labels.count < 3 {
            let candidate = bag.next()
            if !used.contains(candidate.pinyin) {
                used.insert(candidate.pinyin)
                labels.append(candidate)
            }
        }
        let emojis = ParkData.foods.shuffled()
        foods = labels.shuffled().enumerated().map { index, item in
            Food(emoji: emojis[index % emojis.count], label: item.pinyin, hanzi: item.hanzi)
        }
        dragOffsets = [:]
        eatenID = nil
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
            Speaker.shared.speak("太棒啦！小熊猫吃饱啦！")
        } else {
            nextRound()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        nextRound()
    }
}

// MARK: - 拼音大转盘：转一转，停在哪读哪，再找汉字

struct WheelView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let total = 8
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var sectors: [BlendPair] = []
    @State private var rotation: Double = 0
    @State private var spinning = false
    @State private var landed: BlendPair?
    @State private var choices: [BlendPair] = []
    @State private var wrongID: String?
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: total, again: restart, close: close)
        } else {
            ZStack {
                Theme.sky.ignoresSafeArea()
                VStack(spacing: 14) {
                    ParkHeader(title: "拼音大转盘", color: Theme.candy[5],
                               score: score, total: total, close: close)
                    HStack(spacing: 10) {
                        PandaView(mood: mood, size: 68)
                        Text(landed == nil ? "点大转盘，转一转！" : "转到了 \(landed!.pinyin)，是哪个字？")
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    ZStack {
                        wheelBody
                            .rotationEffect(.degrees(rotation))
                        // 指针
                        VStack(spacing: 0) {
                            Image(systemName: "arrowtriangle.down.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(Theme.pink)
                                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                            Spacer()
                        }
                        .frame(height: 330)
                        Button {
                            spin()
                        } label: {
                            Text(spinning ? "转…" : "转！")
                                .font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: 96, height: 96)
                                .background(Theme.pink, in: Circle())
                                .overlay(Circle().strokeBorder(.white, lineWidth: 5))
                                .shadow(color: Theme.pink.opacity(0.45), radius: 12, y: 6)
                        }
                        .buttonStyle(PressScaleStyle())
                        .disabled(spinning || landed != nil)
                    }
                    .frame(height: 340)

                    if landed != nil {
                        HStack(spacing: 14) {
                            ForEach(choices) { choice in
                                Button { pick(choice) } label: {
                                    VStack(spacing: 4) {
                                        Text(choice.emoji).font(.system(size: 44))
                                        Text(choice.hanzi)
                                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                                            .foregroundStyle(Theme.ink)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 118)
                                    .background(wrongID == choice.id ? Color.gray.opacity(0.3) : .white,
                                                in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                                    .shadow(color: Theme.purple.opacity(0.18), radius: 10, y: 5)
                                    .opacity(wrongID == choice.id ? 0.5 : 1)
                                }
                                .buttonStyle(PressScaleStyle())
                                .disabled(wrongID == choice.id)
                            }
                        }
                        .padding(.horizontal, 18)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        Text("转盘停下后，找出对的汉字")
                            .font(.system(size: 19, design: .rounded))
                            .foregroundStyle(Theme.ink.opacity(0.55))
                            .frame(minHeight: 118)
                    }
                    Spacer()
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: landed?.id)
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("拼音大转盘。点中间转一转，停在哪个拼音，就找哪个汉字。")
                    newSectors()
                }
            }
        }
    }

    private var wheelBody: some View {
        ZStack {
            ForEach(Array(sectors.enumerated()), id: \.offset) { index, sector in
                SectorShape(index: index, count: max(sectors.count, 1))
                    .fill(Theme.candy[index % Theme.candy.count])
                Text(sector.pinyin)
                    .font(.system(size: 27, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(sectorAngle(index) + 90))
                    .offset(sectorOffset(index))
            }
            Circle()
                .strokeBorder(.white, lineWidth: 6)
        }
        .frame(width: 320, height: 320)
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
    }

    private func sectorAngle(_ index: Int) -> Double {
        guard !sectors.isEmpty else { return 0 }
        return Double(index) * 360.0 / Double(sectors.count) + 180.0 / Double(sectors.count)
    }

    private func sectorOffset(_ index: Int) -> CGSize {
        let angle = (sectorAngle(index) - 90) * Double.pi / 180
        return CGSize(width: cos(angle) * 112, height: sin(angle) * 112)
    }

    private func newSectors() {
        var picked: [BlendPair] = []
        var used: Set<String> = []
        while picked.count < 8 {
            let candidate = bag.next()
            if !used.contains(candidate.pinyin) {
                used.insert(candidate.pinyin)
                picked.append(candidate)
            }
        }
        sectors = picked
        landed = nil
        choices = []
        wrongID = nil
        mood = .idle
    }

    private func spin() {
        guard !sectors.isEmpty else { return }
        spinning = true
        let targetIndex = Int.random(in: 0..<sectors.count)
        // 指针在正上方（-90°）；让目标扇区中心转到指针处
        let sectorCenter = sectorAngle(targetIndex)
        let currentMod = rotation.truncatingRemainder(dividingBy: 360)
        var delta = (360 - sectorCenter) - currentMod
        while delta < 0 { delta += 360 }
        let finalRotation = rotation + 360 * 4 + delta
        withAnimation(.timingCurve(0.12, 0.8, 0.16, 1, duration: 2.6)) {
            rotation = finalRotation
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.7) {
            spinning = false
            let hit = sectors[targetIndex]
            landed = hit
            var opts: [BlendPair] = [hit]
            var used: Set<String> = [hit.id]
            while opts.count < 3 {
                let candidate = bag.next()
                if !used.contains(candidate.id) {
                    used.insert(candidate.id)
                    opts.append(candidate)
                }
            }
            choices = opts.shuffled()
            Speaker.shared.speak(hit.hanzi)
        }
    }

    private func pick(_ choice: BlendPair) {
        guard let hit = landed else { return }
        if choice.id == hit.id {
            score += 1
            mood = .happy
            Speaker.shared.speak("\(hit.hanzi)。\(hit.pinyin)。太棒了！")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { advance() }
        } else {
            wrongID = choice.id
            mood = .oops
            ParkPraise.oops()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { mood = .idle }
        }
    }

    private func advance() {
        round += 1
        if round >= total {
            finished = true
            store.addStars(score)
            Speaker.shared.speak("太棒啦！大转盘完成！")
        } else {
            newSectors()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        newSectors()
    }
}

struct SectorShape: Shape {
    let index: Int
    let count: Int
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let step = 360.0 / Double(count)
        let start = Angle(degrees: Double(index) * step - 90)
        let end = Angle(degrees: Double(index + 1) * step - 90)
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
        path.closeSubpath()
        return path
    }
}

// MARK: - 记忆翻牌升级：先偷看 2 秒，拼音汉字配对，连对有连击

struct MemoryPlusView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let rounds = 2
    @State private var bag = ShuffleBag(ParkData.blends)
    @State private var cards: [Card] = []
    @State private var flipped: [UUID] = []
    @State private var matched: Set<String> = []
    @State private var peeking = false
    @State private var combo = 0
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var busy = false

    struct Card: Identifiable {
        let id = UUID()
        let pairID: String
        let face: String
        let isPinyin: Bool
        let emoji: String
    }

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: rounds * 6, again: restart, close: close)
        } else {
            ZStack {
                Theme.cream.ignoresSafeArea()
                VStack(spacing: 14) {
                    ParkHeader(title: "记忆翻牌", color: Theme.candy[6],
                               score: score, total: rounds * 6, close: close)
                    HStack(spacing: 10) {
                        PandaView(mood: mood, size: 68)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(peeking ? "👀 快记住它们在哪！" : "翻开两张，拼音和汉字配一对")
                                .font(.system(size: 25, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text(combo >= 2 ? "🔥 连对 ×\(combo)！" : "第 \(round + 1) 局 · 已配 \(matched.count)/6 对")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundStyle(combo >= 2 ? Theme.orange : Theme.ink.opacity(0.6))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                              spacing: 12) {
                        ForEach(cards) { card in
                            cardView(card)
                        }
                    }
                    .padding(.horizontal, 18)
                    Spacer()
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("记忆翻牌。先看两秒记住位置，再把拼音和汉字配成一对。")
                    newRound()
                }
            }
        }
    }

    private func isFaceUp(_ card: Card) -> Bool {
        peeking || flipped.contains(card.id) || matched.contains(card.pairID)
    }

    private func cardView(_ card: Card) -> some View {
        Button { flip(card) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(matched.contains(card.pairID) ? Theme.green.opacity(0.25)
                          : isFaceUp(card) ? .white : Theme.purple)
                    .shadow(color: .black.opacity(0.12), radius: 7, y: 4)
                if isFaceUp(card) {
                    VStack(spacing: 2) {
                        Text(card.emoji).font(.system(size: 30))
                        Text(card.face)
                            .font(.system(size: card.isPinyin ? 30 : 40, weight: .heavy, design: .rounded))
                            .foregroundStyle(matched.contains(card.pairID) ? Theme.green : Theme.ink)
                    }
                } else {
                    Text("⭐").font(.system(size: 42))
                }
            }
            .frame(height: 118)
            .rotation3DEffect(.degrees(isFaceUp(card) ? 0 : 180), axis: (x: 0, y: 1, z: 0))
            .animation(.spring(response: 0.45, dampingFraction: 0.75), value: isFaceUp(card))
        }
        .buttonStyle(PressScaleStyle())
        .disabled(peeking || busy || matched.contains(card.pairID))
    }

    private func newRound() {
        var pairs: [BlendPair] = []
        var used: Set<String> = []
        while pairs.count < 6 {
            let candidate = bag.next()
            if !used.contains(candidate.id) {
                used.insert(candidate.id)
                pairs.append(candidate)
            }
        }
        var newCards: [Card] = []
        for pair in pairs {
            newCards.append(Card(pairID: pair.id, face: pair.pinyin, isPinyin: true, emoji: pair.emoji))
            newCards.append(Card(pairID: pair.id, face: pair.hanzi, isPinyin: false, emoji: pair.emoji))
        }
        cards = newCards.shuffled()
        flipped = []
        matched = []
        combo = 0
        mood = .idle
        peeking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            peeking = false
        }
    }

    private func flip(_ card: Card) {
        guard !flipped.contains(card.id) else { return }
        flipped.append(card.id)
        guard flipped.count == 2 else { return }
        busy = true
        let first = cards.first { $0.id == flipped[0] }
        let second = cards.first { $0.id == flipped[1] }
        if let first, let second, first.pairID == second.pairID {
            matched.insert(card.pairID)
            combo += 1
            score += 1
            mood = .happy
            Speaker.shared.speak(combo >= 2 ? "连对！太厉害了！" : "配对啦！")
            flipped = []
            busy = false
            if matched.count >= 6 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { advance() }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { mood = .idle }
            }
        } else {
            combo = 0
            mood = .oops
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                flipped = []
                busy = false
                mood = .idle
            }
        }
    }

    private func advance() {
        round += 1
        if round >= rounds {
            finished = true
            store.addStars(score)
            Speaker.shared.speak("太棒啦！记忆翻牌完成！")
        } else {
            Speaker.shared.speak("这一局配完啦，下一局！")
            newRound()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        newRound()
    }
}

// MARK: - 凑十搬苹果：拖苹果进篮子，正好 10 个

struct MakeTenDragView: View {
    @EnvironmentObject var store: Store
    let close: () -> Void
    private let total = 8
    @State private var inBasket = 0
    @State private var added = 0
    @State private var dragOffset: CGSize = .zero
    @State private var score = 0
    @State private var round = 0
    @State private var mood: PandaMood = .idle
    @State private var finished = false
    @State private var started = false
    @State private var celebrating = false
    @State private var confettiKey = 0
    @State private var seenStarts: [Int] = []

    private var current: Int { inBasket + added }
    private var need: Int { 10 - inBasket }

    var body: some View {
        if finished {
            ParkFinishView(score: score, total: total, again: restart, close: close)
        } else {
            ZStack {
                Theme.cream.ignoresSafeArea()
                if celebrating { ConfettiView().id(confettiKey) }
                VStack(spacing: 14) {
                    ParkHeader(title: "凑十搬苹果", color: Theme.green,
                               score: score, total: total, close: close)
                    HStack(spacing: 10) {
                        PandaView(mood: mood, size: 72)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("篮子里有 \(inBasket) 个，再拖几个凑成 10？")
                                .font(.system(size: 25, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text(celebrating ? "\(inBasket) + \(need) = 10 🎉"
                                             : "已经拖了 \(added) 个 · 一共 \(current) 个")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.green)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    // 篮子
                    ZStack {
                        RoundedRectangle(cornerRadius: 36, style: .continuous)
                            .fill(.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 36, style: .continuous)
                                    .strokeBorder(celebrating ? Theme.green : Theme.orange.opacity(0.55),
                                                  style: StrokeStyle(lineWidth: 4, dash: celebrating ? [] : [10, 8]))
                            )
                            .shadow(color: Theme.orange.opacity(0.18), radius: 14, y: 6)
                        VStack(spacing: 8) {
                            Text("🧺").font(.system(size: 54))
                            HStack(spacing: 4) {
                                ForEach(0..<10, id: \.self) { index in
                                    Text(index < current ? "🍎" : "⚪")
                                        .font(.system(size: 30))
                                        .opacity(index < current ? 1 : 0.35)
                                        .scaleEffect(index == current - 1 && added > 0 ? 1.25 : 1)
                                        .animation(.spring(response: 0.35, dampingFraction: 0.55), value: current)
                                }
                            }
                            Text("\(current) / 10")
                                .font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundStyle(current == 10 ? Theme.green : Theme.ink.opacity(0.65))
                        }
                        .padding(.vertical, 18)
                    }
                    .padding(.horizontal, 22)

                    if added > 0 && !celebrating {
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { added = 0 }
                            Speaker.shared.speak("重新数一数。")
                        } label: {
                            Label("拿出来重数", systemImage: "arrow.uturn.backward")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.ink.opacity(0.7))
                                .padding(.horizontal, 22).padding(.vertical, 11)
                                .background(.white, in: Capsule())
                                .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                        }
                        .buttonStyle(PressScaleStyle())
                    }

                    Spacer()
                    Text("👆 按住苹果，往上拖进篮子")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                    Text("🍎")
                        .font(.system(size: 92))
                        .offset(dragOffset)
                        .scaleEffect(dragOffset == .zero ? 1 : 1.15)
                        .zIndex(2)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    guard !celebrating else { return }
                                    dragOffset = value.translation
                                }
                                .onEnded { value in
                                    guard !celebrating else { return }
                                    if value.translation.height < -110 && current < 10 {
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                            added += 1
                                        }
                                        Speaker.shared.speak("\(current + 1)")
                                        if current + 1 == 10 {
                                            celebrate()
                                        }
                                    }
                                    withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                                        dragOffset = .zero
                                    }
                                }
                        )
                        .padding(.bottom, 48)
                }
            }
            .onAppear {
                if !started {
                    started = true
                    Speaker.shared.speak("凑十搬苹果。把苹果拖进篮子，正好凑成十个。")
                    nextRound()
                }
            }
        }
    }

    private func celebrate() {
        celebrating = true
        score += 1
        mood = .happy
        confettiKey += 1
        Speaker.shared.speak("\(inBasket)加\(need)等于十。太棒了！")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { advance() }
    }

    private func nextRound() {
        var start = Int.random(in: 1...9)
        var guardCount = 0
        while seenStarts.contains(start) && guardCount < 20 {
            start = Int.random(in: 1...9)
            guardCount += 1
        }
        seenStarts.append(start)
        if seenStarts.count > 6 { seenStarts.removeFirst() }
        inBasket = start
        added = 0
        celebrating = false
        mood = .idle
        dragOffset = .zero
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            Speaker.shared.speak("篮子里有\(start)个苹果，再拖几个凑成十个？")
        }
    }

    private func advance() {
        round += 1
        if round >= total {
            finished = true
            store.addStars(score)
            Speaker.shared.speak("太棒啦！凑十搬苹果完成！")
        } else {
            nextRound()
        }
    }

    private func restart() {
        score = 0; round = 0; finished = false
        nextRound()
    }
}
