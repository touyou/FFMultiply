import SwiftUI

/// トーストで表示するメッセージ。表示ごとに新しい id を割り当てて再アニメーションさせる。
struct ToastMessage: Equatable {
    let id: UUID
    let text: String
    /// 見出しの下に添える 1 行（不正解のときの正しい答えなど）。読み取れるよう少し長く出す。
    let detail: String?

    init(_ text: String, detail: String? = nil) {
        self.id = UUID()
        self.text = text
        self.detail = detail
    }

    var duration: Duration { detail == nil ? .milliseconds(700) : .milliseconds(1200) }
}

private struct ToastModifier: ViewModifier {
    @Binding var message: ToastMessage?

    func body(content: Content) -> some View {
        content.overlay(alignment: .center) {
            if let message {
                VStack(spacing: 6) {
                    Text(message.text)
                        .font(.futuraBold(size: 20))
                        .foregroundStyle(FFColor.white)
                    if let detail = message.detail {
                        Text(detail)
                            .font(.futuraBold(size: 28))
                            .foregroundStyle(FFColor.green)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .ffGlassCard(cornerRadius: 16)
                // 出ている間も次の問題を打ち続けられるよう、下のキーへのタップを通す
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .scale))
                .id(message.id)
                .task(id: message.id) {
                    // すぐ消えるので VoiceOver のフォーカスが届かない。出した時点で読み上げる
                    let announcement = [message.text, message.detail].compactMap(\.self).joined(separator: ", ")
                    AccessibilityNotification.Announcement(announcement).post()
                    try? await Task.sleep(for: message.duration)
                    withAnimation { self.message = nil }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: message)
    }
}

extension View {
    /// 中央に短いトーストを表示する。`message` に値をセットすると表示され、自動で消える。
    func toast(_ message: Binding<ToastMessage?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}
