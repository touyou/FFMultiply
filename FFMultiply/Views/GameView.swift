import StoreKit
import SwiftUI
import SwiftData

struct GameView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(ScoreService.self) private var scoreService
    @Environment(\.requestReview) private var requestReview

    @State private var vm = GameViewModel()
    @State private var didStart = false
    @State private var didFinish = false
    @State private var showResult = false
    @State private var isHighScore = false
    @State private var showNamePrompt = false
    @State private var nameInput = ""

    var body: some View {
        GameLayout(vm: vm)
        .onGameEditingKeys(delete: { vm.delete() }, done: { vm.done() })
        .background(FFColor.blackBackground.ignoresSafeArea())
        .statusBarHidden()
        .toast($vm.toast)
        .sensoryFeedback(trigger: vm.lastJudgement) { _, judgement in
            judgement.map { $0.accepted ? .success : .error }
        }
        .task {
            // 広告表示などで一時的に view が disappear→reappear すると .task が
            // 再実行される。その際にゲームを初期化し直して score が 0 に戻るのを防ぐ。
            guard !didStart else { return }
            didStart = true
            #if DEBUG
            if ScreenshotFixture.isActive {
                // 撮影用: タイマーを進めず固定の盤面で止める。リザルト指定ならすぐに終了させる。
                vm.startForScreenshot(finished: ScreenshotFixture.showsResult)
                if vm.isFinished {
                    // 画面が開き切る前だと、名前の入力も広告の代わりの画面も出せない
                    if ScreenshotFixture.asksForName { try? await Task.sleep(for: .seconds(1)) }
                    finishGame()
                }
                return
            }
            #endif
            vm.start()
            while !vm.isFinished {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                vm.tick()
            }
            finishGame()
        }
        .overlay {
            if showResult {
                ZStack {
                    FFColor.blackReversible.opacity(0.3).ignoresSafeArea()
                    ResultView(score: vm.score, isHighScore: isHighScore) {
                        dismiss()
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: showResult)
        .alert("register name", isPresented: $showNamePrompt) {
            TextField("user name", text: $nameInput)
            Button("OK") {
                let name = RankingService.normalizedName(nameInput)
                guard !name.isEmpty else { return }
                scoreService.playerName = name
                RankingService.shared.register(name: name, score: vm.score)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("please set your username")
        }
        // 名前の入力と広告は同時に出せない。入力を閉じ終わってから広告を出す
        .onChange(of: showNamePrompt) { _, isShown in
            guard !isShown else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                AdManager.shared.presentInterstitial()
            }
        }
    }

    // MARK: - 終了処理

    private func finishGame() {
        guard !didFinish else { return }
        didFinish = true

        let store = ScoreStore(context: modelContext)
        // レビューは前回までの最高を上回ったときだけ頼む（初回や同点は達成とみなさない）
        let beatsPreviousBest = store.highScore().map { vm.score > $0.score } ?? false
        store.add(score: vm.score)

        // ハイスコア判定（保存後の最高スコアが今回スコア以下なら更新）。
        let best = store.highScore()?.score ?? vm.score
        isHighScore = best <= vm.score

        // スクリーンショット撮影中はランキングに登録しない（名前の入力も求めない）。
        let registers = isHighScore && vm.score > 0 && !ScreenshotFixture.isActive
        let asksForName = ScreenshotFixture.asksForName || (registers && scoreService.playerName.isEmpty)
        var asksForReview = false
        if asksForName {
            nameInput = ""
            showNamePrompt = true
        } else if registers {
            RankingService.shared.register(name: scoreService.playerName, score: vm.score)
            asksForReview = beatsPreviousBest && ReviewPrompt.recordAchievement()
        }

        // レビューを頼むときは広告を重ねない。リザルトを見てもらってから頼む
        if asksForReview {
            Task {
                try? await Task.sleep(for: .seconds(1))
                requestReview()
            }
        } else if !asksForName {
            AdManager.shared.presentInterstitial()
        }
        showResult = true
    }
}

/// iOS 27.1 以降は `ArrangementView` に任せ、iPhone Duo の半開きなどハードウェアの状態に
/// 合わせて表示部と操作部（キーパッド）をシステムが分割配置できるようにする。
private struct GameLayout: View {
    let vm: GameViewModel

    var body: some View {
        if #available(iOS 27.1, *) {
            ArrangementView {
                GameDisplay(vm: vm)
            } secondary: {
                GameKeypad(vm: vm)
            }
            // 分割方向はシステムに任せる。上下に限定すると、iPhone Duo の内側画面を
            // 横長にしたとき上下に収まらずキーパッドが非表示になるため。
            .arrangementViewStyle(.split)
        } else {
            VStack(spacing: 0) {
                GameDisplay(vm: vm)
                GameKeypad(vm: vm)
            }
        }
    }
}

// 盤面は 7 セグの固定サイズで組んでいるので、記号や数字も Dynamic Type で伸ばさない。
// 大きい文字の設定では、キーと操作ボタンを長押しの拡大表示で読めるようにする。
private struct GameDisplay: View {
    let vm: GameViewModel

    var body: some View {
        VStack(spacing: 16) {
            // 上バー: 閉じる（左・安全領域内）/ タイマー（横幅いっぱいを基準に中央）。
            // 右上はシステムの予約領域になり得るため閉じるボタンは左に置き、
            // タイマーは下のキーパッド等と中心線を揃える。
            ZStack {
                Text(vm.timeText)
                    .font(.dseg7(fixedSize: 17))
                    .foregroundStyle(FFColor.green)
                    .frame(maxWidth: .infinity)
                    .ignoresSafeArea(edges: .horizontal)
                HStack {
                    GameCloseButton()
                        .ffGlassCircleButtonStyle()
                        .accessibilityShowsLargeContentViewer()
                    Spacer()
                }
                .padding(.horizontal)
            }
            .padding(.top, 8)

            Spacer()

            HStack(spacing: 12) {
                OperandLabel(text: vm.leftText)
                Text("×")
                    .font(.system(size: 41))
                    .foregroundStyle(FFColor.white)
                OperandLabel(text: vm.rightText)
            }
            // キーパッドと中心線を揃えるため、問題・入力表示も横幅いっぱいを基準に中央寄せする。
            .frame(maxWidth: .infinity)
            .ignoresSafeArea(edges: .horizontal)

            Text(vm.displayInput)
                .accessibilityIdentifier("answerInput")
                .font(.dseg7(fixedSize: 40))
                .foregroundStyle(FFColor.white)
                .frame(maxWidth: .infinity)
                .ignoresSafeArea(edges: .horizontal)

            Spacer()

            // 操作バー: DELETE(破壊的=赤) / score / DONE(確定=緑) を役割で明確に差別化
            HStack {
                Button {
                    vm.delete()
                } label: {
                    ActionLabel(title: "DELETE", systemImage: "delete.left.fill", background: FFColor.red)
                }
                .accessibilityIdentifier("deleteButton")
                .accessibilityShowsLargeContentViewer()
                Spacer(minLength: 8)
                Text(vm.scoreText)
                    .font(.dseg7(fixedSize: 20))
                    .foregroundStyle(FFColor.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(FFColor.lightGrayBackground)
                    .clipShape(.rect(cornerRadius: 8))
                Spacer(minLength: 8)
                Button {
                    vm.done()
                } label: {
                    ActionLabel(title: "DONE", systemImage: "checkmark", background: FFColor.green)
                }
                .accessibilityShowsLargeContentViewer()
            }
            .padding(.horizontal)
            // iPad でキーパッドと同じ上限の幅に寄せる。iPhone と Duo には掛からない
            .frame(maxWidth: 600)
            // 操作バーもキーパッドと同じ横幅に揃える（右上のタイマー・閉じるボタンは安全領域内に残す）。
            .ignoresSafeArea(edges: .horizontal)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 閉じるボタン。自作の bar なので縦のバーには載らないが、役割は `.close`（iOS 26+）で伝える。
private struct GameCloseButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if #available(iOS 26, *) {
            Button(role: .close) {
                dismiss()
            } label: {
                GameCloseLabel()
            }
        } else {
            Button {
                dismiss()
            } label: {
                GameCloseLabel()
            }
        }
    }
}

// ツールバーのボタンと同様の円形ガラスにして押せる場所を明確にする。
// iPhone Duo では上端の安全領域が 0 になり画面最上部に来るため、
// ガラス込みで 44pt 程度のタップ領域を確保する。
private struct GameCloseLabel: View {
    var body: some View {
        Label("Close", systemImage: "xmark")
            .labelStyle(.iconOnly)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(FFColor.white)
            .frame(width: 30, height: 30)
    }
}

private struct ActionLabel: View {
    let title: LocalizedStringKey
    let systemImage: String
    let background: Color

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.futuraBold(fixedSize: 16))
            .foregroundStyle(FFColor.onProminent)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(background, in: .capsule)
    }
}

private struct OperandLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.dseg7(fixedSize: 48))
            .foregroundStyle(FFColor.blackReversible)
            .frame(minWidth: 64, minHeight: 72)
            .padding(8)
            .background(FFColor.whiteBackground)
            .clipShape(.rect(cornerRadius: 8))
    }
}

private struct GameKeypad: View {
    let vm: GameViewModel

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { col in
                        KeypadKey(number: FNum(rawValue: row * 4 + col) ?? .zero, vm: vm)
                    }
                }
            }
        }
        // iPad ではマスが大きくなりすぎて指の移動が長くなるので、上限を置いて真ん中に寄せる。
        // 上限は iPhone と Duo（開いた状態で高さ約 669pt）には掛からない大きさにする
        .frame(maxWidth: 600, maxHeight: 680)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(FFColor.blackBackground)
        // 電卓と同様にキーパッドは横幅いっぱいに広げる。iPhone Duo などで
        // 左右に縦型バーの安全領域があっても、キーをそこまで均等に配置する。
        .ignoresSafeArea(edges: .horizontal)
    }
}

private struct KeypadKey: View {
    let number: FNum
    let vm: GameViewModel

    var body: some View {
        Button {
            vm.tapNumber(number)
        } label: {
            Text(number.symbol)
                .font(.dseg7(fixedSize: 36))
                .foregroundStyle(FFColor.gray)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
        }
        .keyboardShortcut(keyEquivalent, modifiers: [])
        .accessibilityShowsLargeContentViewer()
        .background {
            if number.rawValue >= FNum.a.rawValue {
                ShiftedLetterShortcut(letter: keyEquivalent) { vm.tapNumber(number) }
            }
        }
    }

    private var keyEquivalent: KeyEquivalent {
        KeyEquivalent(Character(number.symbol.lowercased()))
    }
}

/// Shift を押しながらの英字を受ける見えないボタン。1 つのボタンに付けられるショートカットは 1 つなので分けている。
private struct ShiftedLetterShortcut: View {
    let letter: KeyEquivalent
    let action: () -> Void

    var body: some View {
        Button(action: action) { Color.clear }
            .keyboardShortcut(letter, modifiers: .shift)
            .accessibilityHidden(true)
    }
}
