import SwiftUI

// MARK: - 小游戏动态效果组件（1.4.1）

/// 背景：云朵/星星缓慢漂移
struct FloatingSkyView: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ZStack {
                    ForEach(0..<5, id: \.self) { i in
                        cloud(index: i, t: t, size: geo.size)
                    }
                    ForEach(0..<8, id: \.self) { i in
                        star(index: i, t: t, size: geo.size)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func cloud(index: Int, t: Double, size: CGSize) -> some View {
        let speed: Double = 6 + Double(index) * 2.5
        let span: Double = Double(size.width) + 160
        let x: Double = (t * speed + Double(index) * 173).truncatingRemainder(dividingBy: span) - 80
        let y: Double = 60 + Double(index) * 120
        return Text("☁️")
            .font(.system(size: 44 + CGFloat(index % 3) * 14))
            .opacity(0.55)
            .position(x: CGFloat(x), y: CGFloat(y))
    }

    private func star(index: Int, t: Double, size: CGSize) -> some View {
        let x: Double = Double((index * 97) % 340) + 25
        let y: Double = Double((index * 149) % 620) + 40
        let twinkle: Double = 0.55 + 0.45 * sin(t * 2.2 + Double(index) * 1.7)
        return Text("⭐")
            .font(.system(size: 17))
            .opacity(twinkle * 0.8)
            .scaleEffect(CGFloat(0.8 + 0.35 * twinkle))
            .position(x: CGFloat(x), y: CGFloat(y))
    }
}

/// 选项瓷砖里的动态主角：按游戏类型游动/开动/飘浮/下落/钻洞
struct AnimatedTileEmoji: View {
    let game: NewGame
    let index: Int
    let isCorrectPick: Bool
    let isWrong: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            content(t: t)
        }
        .frame(height: 64)
    }

    @ViewBuilder
    private func content(t: Double) -> some View {
        let phase: Double = Double(index) * 1.37
        switch game {
        case .pinyinFish, .mathFish:
            // 小鱼左右游动 + 摆尾倾斜；答对被钓起上升
            Text("🐠")
                .font(.system(size: 52))
                .scaleEffect(x: sin(t * 1.6 + phase) > 0 ? -1 : 1, y: 1)
                .rotationEffect(.degrees(sin(t * 5 + phase) * 9))
                .offset(x: CGFloat(sin(t * 1.6 + phase) * 26),
                        y: CGFloat(sin(t * 3.1 + phase) * 7) + (isCorrectPick ? -46 : 0))
                .animation(.spring(response: 0.45, dampingFraction: 0.7), value: isCorrectPick)
        case .pinyinTrain:
            // 车厢左右开动 + 轻微颠簸；答对加速开走
            HStack(spacing: 0) {
                Text("🚂").font(.system(size: 40))
                Text("🚃").font(.system(size: 40))
            }
            .offset(x: CGFloat(sin(t * 1.1 + phase) * 20) + (isCorrectPick ? 190 : 0),
                    y: CGFloat(abs(sin(t * 7 + phase)) * -4))
            .animation(.easeIn(duration: 0.7), value: isCorrectPick)
        case .toneRocket:
            // 火箭上下悬浮摇摆，尾部火焰闪烁；答对升空
            VStack(spacing: -8) {
                Text("🚀").font(.system(size: 50))
                    .rotationEffect(.degrees(sin(t * 2.4 + phase) * 7))
                Text("🔥").font(.system(size: 22 + CGFloat(abs(sin(t * 9 + phase)) * 10)))
            }
            .offset(y: CGFloat(sin(t * 2.2 + phase) * 8) + (isCorrectPick ? -230 : 0))
            .animation(.easeIn(duration: 0.75), value: isCorrectPick)
        case .pinyinApple, .makeTen:
            // 苹果从树上掉下来又弹起；答对跳进篮子（放大）
            Text("🍎")
                .font(.system(size: 52))
                .offset(y: appleY(t: t, phase: phase))
                .rotationEffect(.degrees(sin(t * 2 + phase) * 10))
                .scaleEffect(isCorrectPick ? 1.45 : 1)
                .animation(.spring(response: 0.4, dampingFraction: 0.55), value: isCorrectPick)
        case .mathMole:
            // 地鼠钻出缩回
            Text("🐹")
                .font(.system(size: 52))
                .offset(y: CGFloat(max(0, sin(t * 2.6 + phase)) * 20))
                .scaleEffect(isCorrectPick ? 1.35 : 1)
                .animation(.spring(response: 0.35, dampingFraction: 0.6), value: isCorrectPick)
        case .mathBalloon:
            // 气球飘浮摇摆；答对爆炸
            Text(isCorrectPick ? "💥" : "🎈")
                .font(.system(size: isCorrectPick ? 56 : 52))
                .rotationEffect(.degrees(sin(t * 1.9 + phase) * 11))
                .offset(x: CGFloat(sin(t * 1.4 + phase) * 12),
                        y: CGFloat(sin(t * 2.3 + phase) * 9))
                .scaleEffect(isCorrectPick ? 1.5 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isCorrectPick)
        case .compareArena:
            // 星星闪烁脉动；答对变大发光
            Text("⭐")
                .font(.system(size: 52))
                .scaleEffect(CGFloat(1 + 0.16 * sin(t * 3.4 + phase)) * (isCorrectPick ? 1.55 : 1))
                .rotationEffect(.degrees(sin(t * 2 + phase) * 14))
                .animation(.spring(response: 0.4, dampingFraction: 0.55), value: isCorrectPick)
        case .pinyinMemory:
            Text("🃏").font(.system(size: 52))
        }
    }

    private func appleY(t: Double, phase: Double) -> CGFloat {
        // 周期下落：-26 → 16，落到底弹一下
        let cycle: Double = (t * 0.55 + phase).truncatingRemainder(dividingBy: 1.6) / 1.6
        if cycle < 0.72 {
            let p: Double = cycle / 0.72
            return CGFloat(-26 + 42 * p * p)
        }
        let p: Double = (cycle - 0.72) / 0.28
        return CGFloat(16 - 12 * sin(p * Double.pi))
    }
}

/// 答错抖动
struct ShakeEffect: ViewModifier {
    var amount: CGFloat = 0
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }
    func body(content: Content) -> some View {
        content.offset(x: sin(amount * .pi * 4) * 9)
    }
}

extension View {
    func shake(trigger: Int) -> some View {
        modifier(ShakeEffect(amount: CGFloat(trigger)))
            .animation(.easeOut(duration: 0.4), value: trigger)
    }
}

/// 跟读音量指示：圆圈随声音大小缩放 + 波形条
struct MicLevelView: View {
    let level: Float          // 0...1
    let isListening: Bool

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Theme.pink.opacity(0.25))
                    .frame(width: 74, height: 74)
                    .scaleEffect(1 + CGFloat(level) * 0.85)
                    .animation(.easeOut(duration: 0.09), value: level)
                Circle()
                    .fill(Theme.pink)
                    .frame(width: 54, height: 54)
                Image(systemName: "mic.fill")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }
            HStack(alignment: .center, spacing: 4) {
                ForEach(0..<9, id: \.self) { i in
                    bar(index: i)
                }
            }
            .frame(height: 54)
        }
    }

    private func bar(index: Int) -> some View {
        let center: Double = 1 - abs(Double(index) - 4) / 5.5
        let h: Double = 8 + Double(level) * 42 * center
        return Capsule()
            .fill(Theme.green)
            .frame(width: 7, height: CGFloat(h))
            .animation(.easeOut(duration: 0.09), value: level)
    }
}

/// 跟读状态：音量波形 + 实时识别文字，家长能看到麦克风在收音、识别到了什么
struct ListeningStatusView: View {
    @ObservedObject var recognizer: Recognizer

    var body: some View {
        if recognizer.isListening {
            VStack(spacing: 10) {
                MicLevelView(level: recognizer.micLevel, isListening: true)
                Text(recognizer.heardText.isEmpty
                     ? "我在听，大声读出来吧！"
                     : "听到：\(recognizer.heardText)")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.pink)
                    .multilineTextAlignment(.center)
            }
            .padding(.vertical, 6)
        }
    }
}
