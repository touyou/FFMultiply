import SwiftUI
import AppIntents

struct OnlineRankingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ScoreService.self) private var scoreService

    @State private var vm = OnlineRankingViewModel()
    @State private var showNamePrompt = false
    @State private var nameInput = ""

    private let shareURL = URL(string: "https://itunes.apple.com/us/app/ffmultiplier/id1151801381?l=ja&ls=1&mt=8")!

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("", selection: $vm.isTop) {
                    Text("Top50").tag(true)
                    Text("Nearby").tag(false)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 24)
                .padding(.top, 8)

                List(vm.displayedEntries) { entry in
                    ScoreRow(rank: entry.rank, score: entry.score) {
                        Text(verbatim: entry.name)
                    }
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .overlay {
                    if vm.entries.isEmpty {
                        ContentUnavailableView("No Data", systemImage: "trophy")
                            .foregroundStyle(FFColor.white)
                    }
                }

                Text("Your Rank: \(vm.myRank)")
                    .accessibilityIdentifier("yourRankLabel")
                    .font(.futuraMedium(size: 14))
                    .foregroundStyle(Color(white: 0.33))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(FFColor.whiteBackground)

                RegisterScoreButton(hasPlayerName: !scoreService.playerName.isEmpty) {
                    nameInput = ""
                    showNamePrompt = true
                }
                .ffButtonStyle(prominent: true, tint: FFColor.blackReversible)
                .controlSize(.large)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FFColor.greenBackground.ignoresSafeArea())
            // 見た目のタイトルは principal の Futura だが、システムが使うタイトルも渡しておく。
            .navigationTitle("Online Ranking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Online Ranking")
                        .font(.futuraBold(size: 17))
                        .foregroundStyle(FFColor.white)
                }
                ToolbarItem(placement: .cancellationAction) {
                    FFCloseButton { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: shareURL, message: Text(shareText)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                }
                .ffLowVisibilityPriority()
            }
        }
        // 登録したら（Siri からでも）読み直す。
        .task(id: scoreService.lastRegistration) { await vm.load() }
        .alert("register name", isPresented: $showNamePrompt) {
            TextField("user name", text: $nameInput)
            Button("OK") {
                let name = RankingService.normalizedName(nameInput)
                guard !name.isEmpty else { return }
                scoreService.playerName = name
                Task { try? await scoreService.registerHighScore() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("please set your username")
        }
    }

    private var shareText: String {
        "My rank is \(vm.myRank)! Let's play FFMultiplier with me! #FFMultiplier"
    }
}

/// 名前があれば Siri と同じ Intent で登録し、無ければ名前の入力を促す。
private struct RegisterScoreButton: View {
    let hasPlayerName: Bool
    let askName: () -> Void

    var body: some View {
        if hasPlayerName {
            Button(intent: RegisterHighScoreIntent()) { RegisterScoreLabel() }
        } else {
            Button(action: askName) { RegisterScoreLabel() }
        }
    }
}

private struct RegisterScoreLabel: View {
    var body: some View {
        Text("REGISTER MY SCORE").frame(maxWidth: .infinity)
    }
}

/// ランキングとローカルスコアの 1 行。順位は控えめに、主役（名前や日付）を左、点数を右端に大きく置く。
/// 文字が大きい設定では主役を省略せずに折り返し、点数をその下に回す。
struct ScoreRow<Title: View>: View {
    let rank: Int
    let score: Int
    @ViewBuilder let title: Title

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var stacksScoreBelowTitle: Bool { dynamicTypeSize.isAccessibilitySize }

    private var titleAndScoreLayout: AnyLayout {
        stacksScoreBelowTitle
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(rank, format: .number)
                .font(.futuraMedium(size: 14).monospacedDigit())
                .foregroundStyle(FFColor.white.opacity(0.6))
                .frame(minWidth: 28, alignment: .trailing)
            titleAndScoreLayout {
                title
                    .font(.futuraMedium(size: 17))
                    .foregroundStyle(FFColor.white)
                    .lineLimit(stacksScoreBelowTitle ? nil : 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ScorePoints(score: score)
            }
        }
        // 区切り線は既定だと最初の文字の左端から引かれ、2 桁の順位だけずれるので行の左端にそろえる
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .accessibilityElement(children: .combine)
    }
}

private struct ScorePoints: View {
    let score: Int

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(score, format: .number)
                .font(.futuraBold(size: 22).monospacedDigit())
            Text(verbatim: "pt")
                .font(.futuraMedium(size: 12))
                .foregroundStyle(FFColor.white.opacity(0.6))
        }
        .foregroundStyle(FFColor.white)
    }
}
