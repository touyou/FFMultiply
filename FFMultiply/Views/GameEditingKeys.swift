import SwiftUI
import UIKit

/// キーボードの Return と Delete を受ける、見えないビュー。
///
/// 画面のボタンに `keyboardShortcut` を付けても、この 2 つは効かなかった（文字のキーは効く）。
/// システムの文字入力やフォーカスより先に受けるには `UIKeyCommand` の優先指定が要る。
/// 名前の入力欄が開くとそちらが first responder になるので、入力のじゃまはしない。
struct GameEditingKeys: UIViewRepresentable {
    let onDelete: () -> Void
    let onDone: () -> Void

    func makeUIView(context: Context) -> GameEditingKeysView {
        GameEditingKeysView()
    }

    func updateUIView(_ view: GameEditingKeysView, context: Context) {
        view.onDelete = onDelete
        view.onDone = onDone
    }
}

final class GameEditingKeysView: UIView {
    var onDelete: (() -> Void)?
    var onDone: (() -> Void)?

    override var canBecomeFirstResponder: Bool { true }

    override var keyCommands: [UIKeyCommand]? {
        let delete = UIKeyCommand(
            input: UIKeyCommand.inputDelete, modifierFlags: [], action: #selector(pressDelete))
        let done = UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(pressDone))
        for command in [delete, done] {
            command.wantsPriorityOverSystemBehavior = true
        }
        // 押しっぱなしで DONE が続くと、空の答えのまま減点が重なる
        if #available(iOS 26, *) {
            done.repeatBehavior = .nonRepeatable
        }
        return [delete, done]
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { becomeFirstResponder() }
    }

    @objc private func pressDelete() { onDelete?() }

    @objc private func pressDone() { onDone?() }
}
