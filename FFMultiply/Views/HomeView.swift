import SwiftUI
import AppIntents

struct HomeView: View {
    @Environment(AppNavigator.self) private var navigator
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showTutorial = false

    private let storage = UserDefaults.standard

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if dynamicTypeSize.isAccessibilitySize {
                    // 大きい文字ではボタンが縦に伸びて画面に収まらない。詰めると 1 行に切れてしまうのでスクロールにする
                    ScrollView {
                        VStack(spacing: 24) {
                            HomeKeyVisual()
                            HomeMenu()
                        }
                        .padding(.bottom, 24)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                } else {
                    Spacer(minLength: 24)
                    HomeKeyVisual()
                    Spacer(minLength: 24)
                    HomeMenu()
                    Spacer(minLength: 24)
                }

                AdBannerView()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FFColor.homeBackground.ignoresSafeArea())
        }
        .fullScreenCover(isPresented: Bindable(navigator).isPlayingTimeAttack) {
            GameView()
                .id(navigator.timeAttackID)
        }
        .sheet(item: Bindable(navigator).sheet) { sheet in
            switch sheet {
            case .localScore: LocalScoreView()
            case .onlineRanking: OnlineRankingView()
            case .settings: SettingsView()
            }
        }
        .overlay {
            if showTutorial {
                ZStack {
                    FFColor.blackReversible.opacity(0.3).ignoresSafeArea()
                    TutorialView { showTutorial = false }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: showTutorial)
        .onChange(of: navigator.isPlayingTimeAttack) { _, isPlaying in
            // シートの上には全画面カバーを出せない。Siri から始めたときに開いていたシートは閉じて、
            // 閉じ終わってから出し直す（フラグが true のまま残るとボタンが効かなくなる）。
            guard isPlaying, navigator.sheet != nil else { return }
            navigator.sheet = nil
            navigator.isPlayingTimeAttack = false
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                navigator.isPlayingTimeAttack = true
            }
        }
        .onAppear(perform: presentTutorialIfNeeded)
    }

    private func presentTutorialIfNeeded() {
        // スクリーンショット撮影中はチュートリアルを出さない（表示済みの記録も残さない）。
        guard !ScreenshotFixture.isActive, storage.object(forKey: "tutorial") == nil else { return }
        showTutorial = true
        storage.set(true, forKey: "tutorial")
    }
}

private struct HomeKeyVisual: View {
    var body: some View {
        Image("key_visual")
            .resizable()
            .scaledToFit()
            .frame(maxHeight: 200)
            .padding(.horizontal, 40)
            .padding(.top, 32)
    }
}

private struct HomeMenu: View {
    @Environment(AppNavigator.self) private var navigator

    var body: some View {
        VStack(spacing: 14) {
            // Siri から始めたときと同じ経路を通す。
            Button(intent: StartTimeAttackIntent()) {
                MenuLabel(title: "TIME ATTACK")
            }
            .ffButtonStyle(prominent: true, tint: FFColor.green)
            .accessibilityIdentifier("timeAttackButton")
            // スコアの 2 つは Siri から開くときと同じ Intent を通す。
            Button(intent: ShowScoresIntent(board: .local)) {
                MenuLabel(title: "LOCAL SCORE")
            }
            .ffSecondaryButtonStyle()
            .accessibilityIdentifier("localScoreButton")
            Button(intent: ShowScoresIntent(board: .online)) {
                MenuLabel(title: "ONLINE RANKING")
            }
            .ffSecondaryButtonStyle()
            .accessibilityIdentifier("onlineRankingButton")
            MenuButton(title: "SETTINGS") { navigator.sheet = .settings }
                .accessibilityIdentifier("settingsButton")
        }
        .controlSize(.large)
        // iPad で画面幅いっぱいに伸びて間延びしないよう、iPhone と同じくらいの幅で止める
        .frame(maxWidth: 420)
        .padding(.horizontal, 40)
    }
}

private struct MenuButton: View {
    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MenuLabel(title: title)
        }
        .ffSecondaryButtonStyle()
    }
}

private struct MenuLabel: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}
