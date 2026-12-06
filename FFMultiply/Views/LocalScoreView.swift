import SwiftUI
import SwiftData
import AppIntents

struct LocalScoreView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ScoreService.self) private var scoreService
    @Query(sort: [SortDescriptor(\ScoreEntry.score, order: .reverse),
                  SortDescriptor(\ScoreEntry.date, order: .reverse)]) private var scores: [ScoreEntry]

    @State private var showDeleteConfirm = false

    private struct RankedScore: Identifiable {
        let id: PersistentIdentifier
        let rank: Int
        let score: Int
        let date: Date
    }

    private var ranked: [RankedScore] {
        var result: [RankedScore] = []
        var currentRank = 0
        var previousScore: Int?
        for (index, entry) in scores.prefix(50).enumerated() {
            if entry.score != previousScore {
                currentRank = index + 1
                previousScore = entry.score
            }
            result.append(RankedScore(id: entry.persistentModelID, rank: currentRank, score: entry.score, date: entry.date))
        }
        return result
    }

    var body: some View {
        NavigationStack {
            Group {
                if scores.isEmpty {
                    ContentUnavailableView("No Data", systemImage: "tray")
                        .foregroundStyle(FFColor.white)
                } else {
                    List(ranked) { row in
                        ScoreRow(rank: row.rank, score: row.score) {
                            Text(row.date, format: .dateTime.year().month().day())
                        }
                        .listRowBackground(Color.clear)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .accessibilityIdentifier("localScoreList")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FFColor.brown.ignoresSafeArea())
            // 見た目のタイトルは principal の Futura だが、システムが使うタイトルも渡しておく。
            .navigationTitle("Local Score")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Local Score")
                        .font(.futuraBold(size: 17))
                        .foregroundStyle(FFColor.white)
                }
                ToolbarItem(placement: .cancellationAction) {
                    FFCloseButton { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Delete All", systemImage: "trash", role: .destructive) {
                        showDeleteConfirm = true
                    }
                    .tint(FFColor.red)
                }
                .ffLowVisibilityPriority()
            }
            .alert("delete data", isPresented: $showDeleteConfirm) {
                Button("OK", role: .destructive, intent: DeleteAllScoresNowIntent())
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Do you really want to delete all your data? Your scores will also be removed from the online ranking.")
            }
            .alert("Couldn't delete from ranking", isPresented: Bindable(scoreService).rankingDeleteFailed) {
                Button("Retry") { Task { await scoreService.deleteFromRanking(alertOnFailure: true) } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Check your connection and try again.")
            }
        }
    }
}
