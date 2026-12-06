import Foundation
import SwiftData

@Model
final class ScoreEntry {
    var date: Date
    var score: Int

    init(date: Date = Date(), score: Int = 0) {
        self.date = date
        self.score = score
    }
}
