import Foundation
import SwiftData

@MainActor
struct ScoreStore {
    let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func allScores() -> [ScoreEntry] {
        let descriptor = FetchDescriptor<ScoreEntry>(
            sortBy: [SortDescriptor(\.score, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func highScore() -> ScoreEntry? {
        allScores().first
    }

    @discardableResult
    func add(score: Int, date: Date = Date()) -> ScoreEntry {
        let entry = ScoreEntry(date: date, score: score)
        context.insert(entry)
        try? context.save()
        return entry
    }

    func deleteAll() {
        try? context.delete(model: ScoreEntry.self)
        try? context.save()
    }
}
