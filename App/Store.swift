import Foundation
import Combine

final class Store: ObservableObject {
    @Published var stars: Int { didSet { save() } }
    @Published var completedReadIDs: Set<String> { didSet { save() } }
    @Published var wrongItemIDs: Set<String> { didSet { save() } }
    @Published var quizAnswered: Int { didSet { save() } }
    @Published var quizCorrect: Int { didSet { save() } }
    @Published var studyDays: Set<String> { didSet { save() } }
    @Published var mathAnswered: Int { didSet { save() } }
    @Published var mathCorrect: Int { didSet { save() } }
    @Published var mathWrongKinds: Set<String> { didSet { save() } }
    @Published var completedLessons: Set<String> { didSet { save() } }
    @Published var seenItemIDs: Set<String> { didSet { save() } }
    @Published var testRecords: [String] { didSet { save() } } // "名称|得分|总分|日期" 

    private let key = "pinyin-store-v1"
    private var loading = true

    private struct Snapshot: Codable {
        var stars: Int
        var completedReadIDs: [String]
        var wrongItemIDs: [String]
        var quizAnswered: Int
        var quizCorrect: Int
        var studyDays: [String]
        var mathAnswered: Int?
        var mathCorrect: Int?
        var mathWrongKinds: [String]?
        var completedLessons: [String]?
        var seenItemIDs: [String]?
        var testRecords: [String]?
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            stars = snap.stars
            completedReadIDs = Set(snap.completedReadIDs)
            wrongItemIDs = Set(snap.wrongItemIDs)
            quizAnswered = snap.quizAnswered
            quizCorrect = snap.quizCorrect
            studyDays = Set(snap.studyDays)
            mathAnswered = snap.mathAnswered ?? 0
            mathCorrect = snap.mathCorrect ?? 0
            mathWrongKinds = Set(snap.mathWrongKinds ?? [])
            completedLessons = Set(snap.completedLessons ?? [])
            seenItemIDs = Set(snap.seenItemIDs ?? [])
            testRecords = snap.testRecords ?? []
        } else {
            stars = 0
            completedReadIDs = []
            wrongItemIDs = []
            quizAnswered = 0
            quizCorrect = 0
            studyDays = []
            mathAnswered = 0
            mathCorrect = 0
            mathWrongKinds = []
            completedLessons = []
            seenItemIDs = []
            testRecords = []
        }
        loading = false
        markToday()
    }

    private func save() {
        guard !loading else { return }
        let snap = Snapshot(stars: stars,
                            completedReadIDs: Array(completedReadIDs),
                            wrongItemIDs: Array(wrongItemIDs),
                            quizAnswered: quizAnswered,
                            quizCorrect: quizCorrect,
                            studyDays: Array(studyDays),
                            mathAnswered: mathAnswered,
                            mathCorrect: mathCorrect,
                            mathWrongKinds: Array(mathWrongKinds),
                            completedLessons: Array(completedLessons),
                            seenItemIDs: Array(seenItemIDs),
                            testRecords: testRecords)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func markToday() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        studyDays.insert(formatter.string(from: Date()))
    }

    var streakDays: Int {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        var streak = 0
        var day = Date()
        while studyDays.contains(formatter.string(from: day)) {
            streak += 1
            guard let prev = Calendar.current.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return max(streak, studyDays.isEmpty ? 0 : 1)
    }

    var accuracyText: String {
        guard quizAnswered > 0 else { return "还没有做题" }
        return "\(Int(Double(quizCorrect) / Double(quizAnswered) * 100))%"
    }

    func completeRead(_ item: ReadItem) {
        if !completedReadIDs.contains(item.id) {
            completedReadIDs.insert(item.id)
            stars += 2
        } else {
            stars += 1
        }
        wrongItemIDs.remove(item.id)
        markToday()
    }

    func addStars(_ count: Int) {
        guard count > 0 else { return }
        stars += count
        markToday()
    }

    func recordQuiz(itemID: String, correct: Bool) {
        quizAnswered += 1
        if correct {
            quizCorrect += 1
            stars += 1
            wrongItemIDs.remove(itemID)
        } else {
            wrongItemIDs.insert(itemID)
        }
        markToday()
    }

    func completeLesson(_ id: String) {
        if !completedLessons.contains(id) {
            completedLessons.insert(id)
            stars += 3
        } else {
            stars += 1
        }
        markToday()
    }

    func markSeen(_ ids: [String]) {
        // 洗牌袋：记录已出过的题，抽完一轮才清空重新洗
        var next = seenItemIDs.union(ids)
        if next.count >= Curriculum.readItems.count { next = Set(ids) }
        seenItemIDs = next
    }

    func addTestRecord(name: String, score: Int, total: Int) {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM月dd日"
        testRecords.insert("\(name)|\(score)|\(total)|\(formatter.string(from: Date()))", at: 0)
        if testRecords.count > 30 { testRecords = Array(testRecords.prefix(30)) }
        markToday()
    }

    func recordMath(kind: MathKind, correct: Bool) {
        mathAnswered += 1
        if correct {
            mathCorrect += 1
            stars += 1
            mathWrongKinds.remove(kind.rawValue)
        } else {
            mathWrongKinds.insert(kind.rawValue)
        }
        markToday()
    }
}
