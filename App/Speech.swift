import Foundation
import Combine
import AVFoundation
import Speech

/// 慢速拆读的一段：界面显示文字 + 实际朗读文本（汉字/呼读音，绝不喂字母串）
struct SpeechSegment: Equatable {
    let display: String
    let speak: String
}

final class Speaker: NSObject, ObservableObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var clipQueue: [URL] = []
    // 拆读序列状态
    private var segmentQueue: [SpeechSegment] = []
    private var segmentIndex = 0
    private var segmentGap: TimeInterval = 0.45
    private var segmentGeneration = 0
    private var onSegment: ((Int) -> Void)?
    private var segmentWork: DispatchWorkItem?

    override init() {
        super.init()
        synth.delegate = self
    }

    /// 内置神经语音包（晓晓女声预生成 mp3）：文本 -> 文件名
    static let audioManifest: [String: String] = {
        let urls = [Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: "Audio"),
                    Bundle.main.url(forResource: "manifest", withExtension: "json")]
        for url in urls {
            if let url, let data = try? Data(contentsOf: url),
               let dict = try? JSONDecoder().decode([String: String].self, from: data) {
                return dict
            }
        }
        return [:]
    }()

    private func clipURL(for text: String) -> URL? {
        guard let file = Speaker.audioManifest[text] else { return nil }
        let name = (file as NSString).deletingPathExtension
        return Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: "Audio")
            ?? Bundle.main.url(forResource: name, withExtension: "mp3")
    }

    /// 把文本拆成内置音频片段：整句命中优先；「没关系，正确答案是X」拼两段
    private func clips(for text: String) -> [URL]? {
        if let url = clipURL(for: text) { return [url] }
        let prefix = "没关系，正确答案是"
        if text.hasPrefix(prefix) {
            let rest = String(text.dropFirst(prefix.count))
            if let a = clipURL(for: prefix), let b = clipURL(for: rest) {
                return [a, b]
            }
        }
        return nil
    }

    private func playNextClip() {
        guard !clipQueue.isEmpty else { player = nil; return }
        let url = clipQueue.removeFirst()
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        player?.volume = 1.0
        player?.play()
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if !segmentQueue.isEmpty || onSegment != nil {
            scheduleNextSegment()
        } else {
            playNextClip()
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                           didFinish utterance: AVSpeechUtterance) {
        if onSegment != nil { scheduleNextSegment() }
    }

    /// 慢速拆读：逐段播放（内置 clip 优先，缺失系统 TTS 兜底），段间停顿，
    /// onSegment 回调当前段序号给界面高亮；-1 表示播完。
    func speakSegments(_ segments: [SpeechSegment], gap: TimeInterval = 0.45,
                       onSegment: @escaping (Int) -> Void) {
        stopPlayback()
        segmentGeneration += 1
        segmentQueue = segments
        segmentIndex = 0
        segmentGap = gap
        self.onSegment = onSegment
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        playSegment()
    }

    private func playSegment() {
        guard segmentIndex < segmentQueue.count else {
            let callback = onSegment
            onSegment = nil
            segmentQueue = []
            callback?(-1)
            return
        }
        let segment = segmentQueue[segmentIndex]
        onSegment?(segmentIndex)
        if let url = clipURL(for: segment.speak) {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.volume = 1.0
            if player?.play() == true { return }
        }
        // 无内置 clip 时系统 TTS 兜底，读完由 delegate 推进
        let utterance = AVSpeechUtterance(string: segment.speak)
        utterance.voice = Speaker.bestVoice
        utterance.rate = 0.40
        utterance.pitchMultiplier = 1.05
        utterance.volume = 1.0
        synth.speak(utterance)
    }

    private func scheduleNextSegment() {
        let generation = segmentGeneration
        segmentWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, generation == self.segmentGeneration else { return }
            self.segmentIndex += 1
            self.playSegment()
        }
        segmentWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + segmentGap, execute: work)
    }

    /// 系统里最高质量的中文语音：premium > enhanced > default，优先大陆音色（婷婷/美佳）
    static let bestVoice: AVSpeechSynthesisVoice? = {
        let chinese = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.hasPrefix("zh")
        }
        func score(_ v: AVSpeechSynthesisVoice) -> Int {
            var s = 0
            switch v.quality {
            case .premium: s += 300
            case .enhanced: s += 200
            default: s += 100
            }
            if v.language == "zh-CN" || v.language == "zh-Hans" { s += 40 }
            if v.name.contains("婷婷") || v.name.contains("Tingting")
                || v.name.contains("美佳") || v.name.contains("Meijia") { s += 20 }
            return s
        }
        return chinese.max { score($0) < score($1) }
            ?? AVSpeechSynthesisVoice(language: "zh-CN")
    }()

    /// 是否装了增强/高级中文语音（没有的话首页给家长一句小提示）
    static var hasEnhancedVoice: Bool {
        guard let v = bestVoice else { return false }
        return v.quality == .enhanced || v.quality == .premium
    }

    /// 跟读开始前停掉所有播放，避免和录音会话打架
    func stopPlayback() {
        segmentGeneration += 1
        segmentWork?.cancel()
        segmentQueue = []
        onSegment = nil
        synth.stopSpeaking(at: .immediate)
        player?.stop()
        clipQueue = []
    }

    func speak(_ text: String, slow: Bool = false) {
        stopPlayback()
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        // 优先播内置神经语音（标准普通话），未命中（如数学随机题）才用系统 TTS 兜底
        if let urls = clips(for: text) {
            clipQueue = urls
            playNextClip()
            return
        }
        // 按句拆开逐句朗读，句间留停顿，听得更清楚
        let sentences = text
            .components(separatedBy: CharacterSet(charactersIn: "。！？；"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        for (index, sentence) in sentences.enumerated() {
            let utterance = AVSpeechUtterance(string: sentence)
            utterance.voice = Speaker.bestVoice
            utterance.rate = slow ? 0.40 : 0.44
            utterance.pitchMultiplier = 1.05
            utterance.volume = 1.0
            utterance.preUtteranceDelay = index == 0 ? 0.05 : 0.25
            utterance.postUtteranceDelay = 0.1
            synth.speak(utterance)
        }
    }
}

@MainActor
final class Recognizer: ObservableObject {
    @Published var isListening = false
    @Published var heardText = ""
    @Published var statusMessage = ""
    /// 麦克风音量 0...1，给界面画波形，证明在收音
    @Published var micLevel: Float = 0

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let engine = AVAudioEngine()
    private var tapInstalled = false
    private var generation = 0
    private var finished = true
    private var gotPartial = false

    func requestPermissions() async -> Bool {
        let speechStatus = SFSpeechRecognizer.authorizationStatus()
        if speechStatus == .denied || speechStatus == .restricted {
            statusMessage = "请在设置里允许语音识别，这样才能听你读哦。"
            return false
        }
        if speechStatus == .notDetermined {
            let granted = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status == .authorized)
                }
            }
            guard granted else {
                statusMessage = "请在设置里允许语音识别，这样才能听你读哦。"
                return false
            }
        }
        let micStatus = AVAudioApplication.shared.recordPermission
        if micStatus == .denied {
            statusMessage = "请在设置里允许使用麦克风，这样才能听你读哦。"
            return false
        }
        if micStatus == .undetermined {
            let granted = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
            if !granted {
                statusMessage = "请在设置里允许使用麦克风，这样才能听你读哦。"
                return false
            }
        }
        return true
    }

    /// hint: 本次要读的汉字，给识别器做上下文提示，提高短词命中率
    func start(hint: String? = nil, onFinal: @escaping (String) -> Void) async {
        stop()
        generation += 1
        let gen = generation
        finished = false
        gotPartial = false
        Speaker.shared.stopPlayback()
        guard await requestPermissions() else { finished = true; return }
        guard gen == generation else { return }
        guard let recognizer else {
            statusMessage = "这台设备暂时不能语音识别，先听示范跟读吧。"
            finished = true
            return
        }
        guard recognizer.isAvailable else {
            statusMessage = "语音识别暂时用不了，请检查网络或稍后再试。"
            finished = true
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default,
                                    options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            // 先校验输入格式：采样率为 0 时 installTap 会抛无法捕获的异常直接闪退
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                statusMessage = "麦克风暂时打不开，请再试一次。"
                finished = true
                try? session.setActive(false, options: .notifyOthersOnDeactivation)
                return
            }

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            // 不强制离线识别：12 Pro / iOS 27 上 zh-CN 离线模型可能不可用，
            // 强制 on-device 会一直无结果（1.4.0 实测「正在听」没反应）。
            // 交给系统选：有离线模型用离线，没有走服务器。
            request.requiresOnDeviceRecognition = false
            request.taskHint = .dictation
            if let hint, !hint.isEmpty {
                request.contextualStrings = [hint]
            }
            self.request = request
            heardText = ""
            micLevel = 0
            statusMessage = "我在听，大声读出来吧！"

            if tapInstalled {
                input.removeTap(onBus: 0)
                tapInstalled = false
            }
            // format 传 nil 让系统用输入节点自身格式，避免格式不一致抛异常。
            // 同时算音量电平回传界面。
            input.installTap(onBus: 0, bufferSize: 1024, format: nil) { [weak self] buffer, _ in
                request.append(buffer)
                let level = Recognizer.level(of: buffer)
                Task { @MainActor in
                    guard let self, gen == self.generation, self.isListening else { return }
                    self.micLevel = level
                }
            }
            tapInstalled = true
            engine.prepare()
            try engine.start()
            isListening = true

            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self, gen == self.generation, !self.finished else { return }
                    if let result {
                        let text = result.bestTranscription.formattedString
                        if !text.isEmpty {
                            self.gotPartial = true
                            self.heardText = text
                            self.statusMessage = "听到：\(text)"
                        }
                        if result.isFinal {
                            self.finish(onFinal)
                            return
                        }
                    }
                    if let error {
                        // 识别出错也要结束本轮并提示，不能无限「正在听」
                        if self.heardText.isEmpty {
                            self.statusMessage = "没听清，再大声读一次吧！"
                        }
                        _ = error
                        self.finish(onFinal)
                    }
                }
            }

            // 6 秒无任何识别结果 → 结束本轮提示重试；有 partial 则再给 4 秒收尾
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                guard let self, gen == self.generation, !self.finished, self.isListening else { return }
                if !self.gotPartial {
                    self.statusMessage = "没听清，再大声读一次吧！"
                    self.finish(onFinal)
                    return
                }
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                guard gen == self.generation, !self.finished, self.isListening else { return }
                self.finish(onFinal)
            }
        } catch {
            statusMessage = "麦克风打开失败，请再试一次。"
            finished = true
            stop()
        }
    }

    /// 从 PCM buffer 算 RMS 电平，映射到 0...1
    nonisolated private static func level(of buffer: AVAudioPCMBuffer) -> Float {
        guard let channel = buffer.floatChannelData?[0] else { return 0 }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return 0 }
        var sum: Float = 0
        for i in 0..<count {
            sum += channel[i] * channel[i]
        }
        let rms = sqrt(sum / Float(count))
        // 人声 RMS 大约 0.01...0.3，对数映射更灵敏
        let db = 20 * log10(max(rms, 0.0001))
        return min(1, max(0, (db + 55) / 45))
    }

    private func finish(_ onFinal: (String) -> Void) {
        guard !finished else { return }
        finished = true
        let text = heardText
        stop()
        onFinal(text)
    }

    func stop() {
        generation += 1
        if engine.isRunning { engine.stop() }
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        engine.reset()
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isListening = false
        micLevel = 0
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

enum PinyinMatch {
    /// 汉字转无声调拼音（空格分隔），用于容忍同音字
    static func tonelessPinyin(_ text: String) -> String {
        let mutable = NSMutableString(string: text)
        CFStringTransform(mutable, nil, kCFStringTransformMandarinLatin, false)
        CFStringTransform(mutable, nil, kCFStringTransformStripDiacritics, false)
        return (mutable as String)
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    static func isMatch(heard: String, targetHanzi: String) -> Bool {
        let heardClean = heard.filter { !$0.isWhitespace && !"，。！？、,.!?".contains($0) }
        if heardClean.isEmpty { return false }
        if heardClean.contains(targetHanzi) { return true }
        let heardPinyin = tonelessPinyin(heardClean)
        let targetPinyin = tonelessPinyin(targetHanzi)
        if heardPinyin == targetPinyin { return true }
        // 允许识别结果包含目标（如多读了语气词）
        return heardPinyin.replacingOccurrences(of: " ", with: "")
            .contains(targetPinyin.replacingOccurrences(of: " ", with: ""))
    }
}

// MARK: - 慢速拆读构建（声母呼读 → 韵母 → 拼合 → 整读）

enum BlendSpeech {
    static let wholeSyllables: Set<String> = ["zhi", "chi", "shi", "ri", "zi", "ci", "si",
                                              "yi", "wu", "yu", "ye", "yue", "yuan",
                                              "yin", "yun", "ying"]

    /// 由带调拼音 + 汉字构建拆读段：rén/人 → [r/日, en/恩, 人/人, rén/人]
    /// 整体认读不拆声韵：呼读 → 汉字 → 整读；无声母（ài/爱）：韵母 → 汉字 → 整读。
    static func segments(pinyin: String, hanzi: String) -> [SpeechSegment] {
        let toneless = PinyinMatch.tonelessPinyin(pinyin).replacingOccurrences(of: " ", with: "")
        if wholeSyllables.contains(toneless) {
            let call = PinyinCard.callReading[toneless] ?? hanzi
            return [SpeechSegment(display: toneless, speak: call),
                    SpeechSegment(display: hanzi, speak: hanzi),
                    SpeechSegment(display: pinyin, speak: hanzi)]
        }
        let (initial, rawFinal) = QuizFactory.splitSyllable(pinyin)
        let final = displayFinal(initial: initial, final: rawFinal, pinyin: pinyin)
        var result: [SpeechSegment] = []
        if !initial.isEmpty, let call = PinyinCard.callReading[initial] {
            result.append(SpeechSegment(display: initial, speak: call))
        }
        if let call = PinyinCard.callReading[final] {
            result.append(SpeechSegment(display: final, speak: call))
        }
        result.append(SpeechSegment(display: hanzi, speak: hanzi))
        result.append(SpeechSegment(display: pinyin, speak: hanzi))
        return result
    }

    /// 拼读表点选（无汉字）：b + a → [b/玻, a/啊, bā/bā, bā/bā]
    static func segments(initial: String, final: String, syllable: String) -> [SpeechSegment] {
        var result: [SpeechSegment] = []
        if let call = PinyinCard.callReading[initial] {
            result.append(SpeechSegment(display: initial, speak: call))
        }
        if let call = PinyinCard.callReading[final] {
            result.append(SpeechSegment(display: final, speak: call))
        }
        result.append(SpeechSegment(display: syllable, speak: syllable))
        result.append(SpeechSegment(display: syllable, speak: syllable))
        return result
    }

    /// 词语/短句拆读组：先整读一遍，再逐字拆读。
    /// 老师/lǎo shī → [[老师], [l, ao, 老, lǎo], [sh, i, 师, shī]]
    /// 拼音按空格逐字对应汉字；对不齐时只整读，不乱拆。
    static func wordGroups(pinyin: String, hanzi: String) -> [[SpeechSegment]] {
        let syllables = pinyin.split(separator: " ").map(String.init)
        let chars = Array(hanzi)
        guard syllables.count == chars.count, chars.count > 1 else {
            return [[SpeechSegment(display: hanzi, speak: hanzi)]]
        }
        var groups: [[SpeechSegment]] = [[SpeechSegment(display: hanzi, speak: hanzi)]]
        for (syllable, char) in zip(syllables, chars) {
            groups.append(segments(pinyin: syllable, hanzi: String(char)))
        }
        return groups
    }

    /// j/q/x/y 后 u 实为 ü：ju→ü、jue→üe、juan→üan、jun→ün（显示与呼读按 ü）
    static func displayFinal(initial: String, final: String, pinyin: String) -> String {
        // 带 ü 声调字母（nǚ/lüè）或 j/q/x/y 后的 u，都是 ü
        let hasUmlaut = pinyin.contains(where: { "üǖǘǚǜ".contains($0) })
        guard hasUmlaut || ["j", "q", "x", "y"].contains(initial) else { return final }
        switch final {
        case "u": return "ü"
        case "ue": return "üe"
        case "uan": return "üan"
        case "un": return "ün"
        default: return final
        }
    }
}
