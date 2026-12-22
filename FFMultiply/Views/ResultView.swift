import SwiftUI

struct ResultView: View {
    let score: Int
    let isHighScore: Bool
    let onExit: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let shareURL = URL(string: "https://itunes.apple.com/us/app/ffmultiplier/id1151801381?l=ja&ls=1&mt=8")!
    private var shareText: String {
        "I got \(score) points! Let's play FFMultiplier with me! #FFMultiplier"
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("Result")
                .font(.futuraBold(size: 22))
                .foregroundStyle(.primary)

            if isHighScore {
                // 明るいガラス下地でも読めるよう、文字を赤カプセルに載せたバッジにする。
                Label("High Score", systemImage: "crown.fill")
                    .font(.futuraBold(size: 15))
                    .foregroundStyle(FFColor.onProminent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(FFColor.red, in: .capsule)
            }

            // 得点はゲーム画面と同じ「黒地に緑セブンセグ」チップで高コントラストに。
            Text(String(score))
                .accessibilityIdentifier("resultScore")
                .font(.dseg7(size: 72))
                .foregroundStyle(FFColor.green)
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .background(FFColor.blackBackground, in: .rect(cornerRadius: 20))

            // 大きい文字で横に並べると、カードの幅では 1 文字ずつ縦に折り返してしまう
            let buttonLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))
            buttonLayout {
                ShareLink(item: shareURL, message: Text(shareText)) {
                    Text("SHARE").frame(maxWidth: .infinity)
                }
                .ffButtonStyle(prominent: true, tint: FFColor.green)

                Button(action: onExit) {
                    Text("EXIT").frame(maxWidth: .infinity)
                }
                .ffSecondaryButtonStyle()
            }
            .controlSize(.large)
        }
        .padding(28)
        .frame(maxWidth: 320)
        .ffGlassCard(cornerRadius: 28)
        .padding(.horizontal, 24)
    }
}
