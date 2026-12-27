import GameController
import SwiftUI

extension View {
    /// ハードウェアキーボードの Delete と Return を受ける。
    ///
    /// GameController はキーを押した瞬間だけ知らせるので、Return を押しっぱなしにしても答えは 1 回しか送られない。
    /// UI テストの `typeKey` からは、この 2 つのキーが届かない。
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
