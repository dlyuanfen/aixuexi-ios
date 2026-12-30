import Foundation
import Combine
import AVFoundation
import Speech

final class Speaker: NSObject, ObservableObject {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()

    func speak(_ text: String, slow: Bool = false) {
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = slow ? 0.36 : 0.46
        utterance.pitchMultiplier = 1.08
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        synth.speak(utterance)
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
