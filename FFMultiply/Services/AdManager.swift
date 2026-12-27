// 起動の順番は年齢の範囲（必要な地域だけ）→ UMP の同意 → ATT の許可 → SDK 起動 → 広告の読み込み（`prepareAds()`）。

import Foundation
import UIKit
import AppTrackingTransparency
import GoogleMobileAds

@Observable
@MainActor
final class AdManager {
    static let shared = AdManager()

    static let bannerAdUnitID = "ca-app-pub-2853999389157478/6345144062"
    static let interstitialAdUnitID = "ca-app-pub-2853999389157478/3692728869"

    private var interstitial: InterstitialAd?

    /// SDK を起動済みか。起動前（同意が取れていない間）はバナーも読み込まない。
    private(set) var isStarted = false

    /// スクリーンショット / UI テスト用に広告一式を無効化するフラグ。
    /// 起動引数 `-disableAds` を付けて実行すると true になる（App Store 用スクショで
    /// 「Test Ad」表示の広告が写り込まないようにするため）。
    /// 撮影用の固定データ（`ScreenshotFixture`）で動かしている間も無効にする。
    static var adsDisabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-disableAds") || ScreenshotFixture.isActive
    }

    private init() {}

    func prepareAds() async {
        guard !Self.adsDisabled else { return }
        await AgeSignal.shared.resolve()
        guard !AgeSignal.shared.isKnownMinor else { return }
        await ConsentManager.shared.gatherConsent()
        // ATT の許可を求めてから広告をロードする（許可状況に応じて配信が決まる）。
        await requestTrackingAuthorization()
        startIfAllowed()
    }

    /// 同意が取れていれば SDK を起動し、インタースティシャルを事前ロードする。
    /// プライバシーの設定で同意が変わったあとにも呼ぶ。
    func startIfAllowed() {
        guard !Self.adsDisabled, !AgeSignal.shared.isKnownMinor, !isStarted,
              ConsentManager.shared.canRequestAds else { return }
        MobileAds.shared.start(completionHandler: nil)
        isStarted = true
        loadInterstitial()
    }

    /// 未決定のときのみプロンプトが表示される。アプリがアクティブな状態で呼ぶこと。
    /// 許可が得られた場合のみ AdMob が IDFA を用いたパーソナライズ広告を配信する。
    func requestTrackingAuthorization() async {
        guard !Self.adsDisabled else { return }
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    func loadInterstitial() {
        guard !Self.adsDisabled, isStarted else { return }
        Task {
            do {
                interstitial = try await InterstitialAd.load(
                    with: Self.interstitialAdUnitID,
                    request: Request()
                )
            } catch {
                print("Failed to load interstitial: \(error.localizedDescription)")
                interstitial = nil
            }
        }
    }

    func presentInterstitial() {
        #if DEBUG
        if ScreenshotFixture.asksForName {
            presentPlaceholderAd()
            return
        }
        #endif
        guard !Self.adsDisabled else { return }
        guard let interstitial, let root = Self.rootViewController() else { return }
        interstitial.present(from: root)
        self.interstitial = nil
        loadInterstitial()
    }

    #if DEBUG
    private func presentPlaceholderAd() {
        let label = UILabel()
        label.text = "Ad"
        label.accessibilityIdentifier = "placeholderAd"
        label.backgroundColor = .systemBackground
        let ad = UIViewController()
        ad.view = label
        ad.modalPresentationStyle = .fullScreen
        Self.rootViewController()?.present(ad, animated: true)
    }
    #endif

    static func rootViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive } ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
