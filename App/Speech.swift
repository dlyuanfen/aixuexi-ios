import Foundation
import Combine
import AVFoundation
import Speech

final class Speaker: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var clipQueue: [URL] = []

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
        playNextClip()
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

    func speak(_ text: String, slow: Bool = false) {
        synth.stopSpeaking(at: .immediate)
        player?.stop()
        clipQueue = []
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

final class Recognizer: ObservableObject {
    @Published var isListening = false
    @Published var heardText = ""
    @Published var statusMessage = ""

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let engine = AVAudioEngine()

    func requestPermissions() async -> Bool {
        let speechOK = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard speechOK else {
            statusMessage = "请在设置里允许语音识别，这样才能听你读哦。"
            return false
        }
        let micOK = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        if !micOK { statusMessage = "请在设置里允许使用麦克风，这样才能听你读哦。" }
        return micOK
    }

    func start(onFinal: @escaping (String) -> Void) async {
        stop()
        guard await requestPermissions() else { return }
        guard let recognizer, recognizer.isAvailable else {
            statusMessage = "语音识别暂时用不了，请稍后再试。"
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            self.request = request
            heardText = ""
            statusMessage = "我在听，大声读出来吧！"

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }
            engine.prepare()
            try engine.start()
            isListening = true

            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let result {
                        self.heardText = result.bestTranscription.formattedString
                        if result.isFinal {
                            let text = self.heardText
                            self.stop()
                            onFinal(text)
                        }
                    }
                    if error != nil {
                        let text = self.heardText
                        self.stop()
                        if !text.isEmpty { onFinal(text) }
                    }
                }
            }

            // 6 秒后自动结束，避免小朋友一直等
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                guard let self, self.isListening else { return }
                let text = self.heardText
                self.stop()
                onFinal(text)
            }
        } catch {
            statusMessage = "麦克风打开失败，请再试一次。"
            stop()
        }
    }

    func stop() {
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isListening = false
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
