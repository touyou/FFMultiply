import GameController
import SwiftUI

extension View {
    /// ハードウェアキーボードの Delete と Return を受ける。
    ///
    /// この 2 つは `keyboardShortcut` でも `UIKeyCommand` でも届かなかった（文字のキーは届く）。
    /// GameController はキーの上げ下げをフォーカスに関係なく直接知らせる。
    func onGameEditingKeys(delete: @escaping @MainActor () -> Void, done: @escaping @MainActor () -> Void) -> some View {
        modifier(GameEditingKeysModifier(delete: delete, done: done))
    }
}

private struct GameEditingKeysModifier: ViewModifier {
    let delete: @MainActor () -> Void
    let done: @MainActor () -> Void

    func body(content: Content) -> some View {
        content
            .onAppear { listen() }
            .onDisappear { GCKeyboard.coalesced?.keyboardInput?.keyChangedHandler = nil }
            // 遊んでいる途中でつないだキーボードも受ける
            .onReceive(NotificationCenter.default.publisher(for: .GCKeyboardDidConnect)) { _ in listen() }
    }

    private func listen() {
        GCKeyboard.coalesced?.keyboardInput?.keyChangedHandler = { [delete, done] _, _, keyCode, isPressed in
            guard isPressed else { return }
            let action: (@MainActor () -> Void)? = switch keyCode {
            case .deleteOrBackspace: delete
            case .returnOrEnter, .keypadEnter: done
            default: nil
            }
            guard let action else { return }
            // `handlerQueue` の既定はメインキュー
            MainActor.assumeIsolated { action() }
        }
    }
}
