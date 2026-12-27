import Foundation
import Observation

@Observable
@MainActor
final class GameViewModel {
    // MARK: 状態
    private(set) var problems: [FFProblem] = []
    private(set) var current: FFProblem?
    private(set) var input: String = ""
    private(set) var score: Int = 0
    private(set) var combo: Int = 0
    private(set) var remaining: Int = 60
    private(set) var isFinished: Bool = false
    /// 直近の判定。同じ正誤が続いても毎回触覚を返せるよう、判定ごとに別の値にする。
    private(set) var lastJudgement: Judgement?
    var toast: ToastMessage?

    struct Judgement: Equatable {
        let id = UUID()
        let accepted: Bool
    }

    // MARK: スコア定数（旧実装踏襲）
    private let limitTime = 60
    private let pointsAccepted = 10
    private let pointsFailed = -5
    private let pointsCombo = 5
    private let maxComboBonus = 15

    // MARK: 表示用
    /// 入力中の値。空なら "--"。
    var displayInput: String { input.isEmpty ? "--" : input }
    var leftText: String { current?.left.symbol ?? "" }
    var rightText: String { current?.right.symbol ?? "" }
    var scoreText: String { String(score) }
    var timeText: String { String(remaining) }

    // MARK: ゲーム進行
    func start() {
        problems = FFProblem.makeSet(count: 1000)
        remaining = limitTime
        score = 0
        combo = 0
        isFinished = false
        input = ""
        pickProblem()
    }

    private func pickProblem() {
        guard !problems.isEmpty else { return }
        current = problems.popLast()
    }

    /// 数字キー入力（最大 2 文字）。
    func tapNumber(_ value: FNum) {
        guard !isFinished, input.count < 2 else { return }
        input += value.symbol
    }

    func delete() {
        guard !isFinished, !input.isEmpty else { return }
        input.removeLast()
    }

    func done() {
        guard !isFinished, let current else { return }
        let accepted = current.answer == input
        lastJudgement = Judgement(accepted: accepted)
        toast = accepted
            ? ToastMessage("accepted")
            : ToastMessage("failed", detail: "\(current.left.symbol) × \(current.right.symbol) = \(current.answer)")
        if accepted {
            score += pointsAccepted + min(pointsCombo * (combo / 5), maxComboBonus)
            combo += 1
        } else {
            score += pointsFailed
            combo = 0
        }
        input = ""
        pickProblem()
    }

    #if DEBUG
    /// スクリーンショット用の固定の盤面で始める（`ScreenshotFixture`）。
    /// `finished` なら残り時間 0・終了済みにする（そのままリザルトを出す用）。
    func startForScreenshot(finished: Bool) {
        problems = []
        current = ScreenshotFixture.problem
        combo = 0
        if finished {
            input = ""
            score = ScreenshotFixture.resultScore
            remaining = 0
            isFinished = true
        } else {
            input = ScreenshotFixture.input
            score = ScreenshotFixture.playingScore
            remaining = ScreenshotFixture.playingRemaining
            isFinished = false
        }
    }
    #endif

    func tick() {
        guard !isFinished else { return }
        remaining -= 1
        if remaining <= 0 {
            remaining = 0
            isFinished = true
        }
    }
}
