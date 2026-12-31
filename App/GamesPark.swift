import SwiftUI

// MARK: - 游戏乐园（独立模块）：陪学小熊猫 + 玩法各不相同的游戏

enum PandaMood { case idle, happy, oops }

struct PandaView: View {
    var mood: PandaMood = .idle
    var size: CGFloat = 92
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let bounce: CGFloat = mood == .happy ? abs(sin(t * 7)) * -16 : sin(t * 2.2) * -4
            let tilt: Double = mood == .oops ? sin(t * 18) * 6 : sin(t * 1.8) * 3
            ZStack {
                Text("🐼").font(.system(size: size))
                if mood == .happy {
                    Text("🎉").font(.system(size: size * 0.42))
                        .offset(x: size * 0.52, y: -size * 0.42 + bounce * 0.4)
                    Text("⭐").font(.system(size: size * 0.36))
                        .offset(x: -size * 0.52, y: -size * 0.36 - bounce * 0.3)
                } else if mood == .oops {
                    Text("💦").font(.system(size: size * 0.36))
                        .offset(x: size * 0.5, y: -size * 0.4)
                }
            }
            .offset(y: bounce)
            .rotationEffect(.degrees(tilt))
        }
        .frame(width: size * 1.5, height: size * 1.25)
    }
}

struct ParkHeader: View {
    let title: String
    let color: Color
    let score: Int
    let total: Int
    let close: () -> Void
    var body: some View {
        HStack(spacing: 10) {
            Button(action: close) {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                    Text("乐园")
                }
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.75))
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
            }
            .buttonStyle(PressScaleStyle())
            Spacer()
            Text(title)
                .font(.system(size: 27, weight: .heavy, design: .rounded))
                .foregroundStyle(color)
            Spacer()
            Text("⭐ \(score)/\(total)")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink.opacity(0.75))
                .padding(.horizontal, 13).padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .padding(.horizontal, 18).padding(.top, 14)
    }
}

struct ParkFinishView: View {
    let score: Int
    let total: Int
    let again: () -> Void
    let close: () -> Void
    var body: some View {
        ZStack {
            Theme.cream.ignoresSafeArea()
            ConfettiView()
            VStack(spacing: 18) {
                PandaView(mood: .happy, size: 120)
                Text("太棒啦！")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.orange)
                Text("你得了 \(score) 颗星，一共 \(total) 关")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                BigButton(title: "再玩一次", systemImage: "arrow.clockwise", color: Theme.green, action: again)
                BigButton(title: "回游戏乐园", systemImage: "house.fill", color: Theme.purple, action: close)
            }
            .padding(.horizontal, 36)
        }
    }
}

enum ParkPraise {
    static let lines = ["太棒了！", "哇，你真厉害！", "答对啦，你是小达人！", "真聪明！", "好棒好棒！", "你做到了！"]
    static func speak() { Speaker.shared.speak(lines.randomElement() ?? "太棒了！") }
    static func oops() { Speaker.shared.speak("没关系，再试一次，你可以的！") }
}

/// 洗牌袋：抽完一轮才重复
struct ShuffleBag<Element> {
    private var pool: [Element] = []
    private let source: [Element]
    init(_ source: [Element]) { self.source = source }
    mutating func next() -> Element {
        if pool.isEmpty { pool = source.shuffled() }
        return pool.removeLast()
    }
}

struct BlendPair: Identifiable {
    let id: String
    let initial: String
    let final: String
    let hanzi: String
    let pinyin: String
    let emoji: String
}

enum ParkData {
    static let blends: [BlendPair] = [
        ("b","a","爸","bà","👨"),("m","a","妈","mā","👩"),("p","o","婆","pó","👵"),
        ("d","a","大","dà","🐘"),("t","u","兔","tù","🐰"),("n","i","你","nǐ","👉"),
        ("l","e","乐","lè","🎵"),("g","e","哥","gē","🧑"),("k","e","可","kě","✅"),
        ("h","e","喝","hē","💧"),("j","i","鸡","jī","🐥"),("q","i","七","qī","7️⃣"),
        ("x","i","西","xī","🍉"),("zh","u","猪","zhū","🐷"),("ch","a","茶","chá","🍵"),
        ("sh","u","书","shū","📖"),("r","e","热","rè","☀️"),("z","u","足","zú","🦶"),
        ("c","u","粗","cū","🌳"),("s","i","四","sì","4️⃣"),("y","u","鱼","yú","🐟"),
        ("w","u","五","wǔ","5️⃣"),("b","ai","白","bái","⚪"),("m","ao","猫","māo","🐱"),
        ("d","ao","刀","dāo","🔪"),("t","ian","天","tiān","☁️"),("l","ong","龙","lóng","🐲"),
        ("g","ou","狗","gǒu","🐶"),("h","ua","花","huā","🌸"),("j","ia","家","jiā","🏠"),
        ("q","iu","球","qiú","⚽"),("x","iao","小","xiǎo","🐜"),("sh","an","山","shān","⛰️"),
        ("r","en","人","rén","🧍"),("z","ao","早","zǎo","🌅"),("c","ai","菜","cài","🥬"),
        ("s","an","三","sān","3️⃣"),("y","ue","月","yuè","🌙"),("w","ang","王","wáng","👑"),
        ("n","iu","牛","niú","🐮"),("l","an","蓝","lán","💙"),("h","ong","红","hóng","❤️")
    ].map { BlendPair(id: $0.3, initial: $0.0, final: $0.1, hanzi: $0.2, pinyin: $0.3, emoji: $0.4) }

    static let initials = ["b","p","m","f","d","t","n","l","g","k","h","j","q","x","zh","ch","sh","r","z","c","s","y","w"]
    static let foods = ["🍎","🍌","🍇","🍓","🍑","🥕","🌽","🍰","🍬","🍪","🍊","🍉"]
}

enum ParkGame: String, Identifiable, CaseIterable {
    case dragBlend, toneSlide, bridge, eliminate, feedPanda, wheel, memoryPlus, makeTenDrag
    var id: String { rawValue }
    var title: String {
        switch self {
        case .dragBlend: return "拖拽拼读"
        case .toneSlide: return "声调滑梯"
        case .bridge: return "过河搭桥"
        case .eliminate: return "拼音消消乐"
        case .feedPanda: return "喂小熊猫"
        case .wheel: return "拼音大转盘"
        case .memoryPlus: return "记忆翻牌"
        case .makeTenDrag: return "凑十搬苹果"
        }
    }
    var emoji: String {
        switch self {
        case .dragBlend: return "🧲"
        case .toneSlide: return "🛝"
        case .bridge: return "🌉"
        case .eliminate: return "💥"
        case .feedPanda: return "🐼"
        case .wheel: return "🎡"
        case .memoryPlus: return "🃏"
        case .makeTenDrag: return "🧺"
        }
    }
    var subtitle: String {
        switch self {
        case .dragBlend: return "把声母拖到韵母身上，拼出汉字"
        case .toneSlide: return "手指沿着声调滑，小鸟跟着飞"
        case .bridge: return "选对桥板，帮小熊猫过河"
        case .eliminate: return "点两个一样的拼音，砰！消除"
        case .feedPanda: return "听发音，把对的食物拖给小熊猫"
        case .wheel: return "转一转，停在哪读哪"
        case .memoryPlus: return "翻卡片，拼音汉字配成一对"
        case .makeTenDrag: return "拖苹果进篮子，正好凑成 10 个"
        }
    }
    var color: Color {
        switch self {
        case .dragBlend: return Theme.blue
        case .toneSlide: return Theme.pink
        case .bridge: return Theme.green
        case .eliminate: return Theme.purple
        case .feedPanda: return Theme.orange
        case .wheel: return Theme.candy[5]
        case .memoryPlus: return Theme.candy[6]
        case .makeTenDrag: return Theme.green
        }
    }
}

// MARK: - 游戏乐园首页（独立模块）

struct GamesParkView: View {
    @EnvironmentObject var store: Store
    let back: () -> Void
    @State private var playing: String?
    @State private var mood: PandaMood = .idle

    private let oldPinyin: [NewGame] = [.pinyinFish, .pinyinTrain, .toneRocket, .pinyinApple]
    private let oldMath: [NewGame] = [.mathMole, .mathBalloon, .mathFish, .makeTen, .compareArena]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack(spacing: 6) {
                    Button(action: back) {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                            Text("爱学习")
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.75))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(.ultraThinMaterial, in: Capsule())
                        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                    }
                    .buttonStyle(PressScaleStyle())
                    Spacer()
                }
                .padding(.top, 12)

                VStack(spacing: 4) {
                    PandaView(mood: mood, size: 104)
                        .onTapGesture {
                            mood = .happy
                            Speaker.shared.speak("你好呀！我是小熊猫，陪你一起玩游戏学拼音！")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { mood = .idle }
                        }
                    Text("游戏乐园")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.purple)
                    Text("⭐ 已经得了 \(store.stars) 颗星 · 点小熊猫跟它打招呼")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }

                sectionTitle("🎡 新玩法 · 动手动脑", color: Theme.purple)
                ForEach(ParkGame.allCases) { game in
                    parkCard(emoji: game.emoji, title: game.title,
                             subtitle: game.subtitle, color: game.color) {
                        playing = "park-" + game.rawValue
                    }
                }

                sectionTitle("🔤 拼音小游戏", color: Theme.blue)
                parkCard(emoji: "🐹", title: "拼音打地鼠",
                         subtitle: "听发音，敲中正确的拼音地鼠", color: Theme.green) { playing = "mole" }
                parkCard(emoji: "🎈", title: "拼音气球",
                         subtitle: "听发音，点破正确的拼音气球", color: Theme.pink) { playing = "balloon" }
                ForEach(oldPinyin) { game in
                    parkCard(emoji: game.emoji, title: game.title,
                             subtitle: game.subtitle, color: game.color) { playing = game.rawValue }
                }

                sectionTitle("🔢 数学小游戏", color: Theme.green)
                ForEach(oldMath) { game in
                    parkCard(emoji: game.emoji, title: game.title,
                             subtitle: game.subtitle, color: game.color) { playing = game.rawValue }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 44)
        }
        .background(Theme.cream)
        .fullScreenCover(item: Binding(
            get: { playing.map { ParkKind(id: $0) } },
            set: { playing = $0?.id }
        )) { kind in
            parkGameView(kind.id).environmentObject(store)
        }
    }

    private struct ParkKind: Identifiable { let id: String }

    @ViewBuilder
    private func parkGameView(_ id: String) -> some View {
        if id == "park-dragBlend" {
            DragBlendView { playing = nil }
        } else if id == "park-toneSlide" {
            ToneSlideView { playing = nil }
        } else if id == "park-bridge" {
            BridgeView { playing = nil }
        } else if id == "park-eliminate" {
            EliminateView { playing = nil }
        } else if id == "park-feedPanda" {
            FeedPandaView { playing = nil }
        } else if id == "park-wheel" {
            WheelView { playing = nil }
        } else if id == "park-memoryPlus" {
            MemoryPlusView { playing = nil }
        } else if id == "park-makeTenDrag" {
            MakeTenDragView { playing = nil }
        } else if id == "mole" {
            WhackMoleView { playing = nil }
        } else if id == "balloon" {
            BalloonGameView(kind: .pinyin) { playing = nil }
        } else if id == NewGame.mathBalloon.rawValue {
            BalloonGameView(kind: .math) { playing = nil }
        } else if let game = NewGame(rawValue: id) {
            TimedChoiceGameView(game: game) { playing = nil }
        } else {
            DragBlendView { playing = nil }
        }
    }

    private func sectionTitle(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 27, weight: .heavy, design: .rounded))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
    }

    private func parkCard(emoji: String, title: String, subtitle: String,
                          color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Text(emoji).font(.system(size: 54))
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 29, weight: .bold, design: .rounded))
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
            .padding(22)
            .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: color.opacity(0.2), radius: 14, y: 6)
        }
        .buttonStyle(PressScaleStyle())
    }
}
