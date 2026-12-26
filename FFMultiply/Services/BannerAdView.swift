// 控えめに標準バナー（320x50 固定）を使い、レイアウトを圧迫しないようにする。

import SwiftUI
import GoogleMobileAds

/// 画面下部に置くバナー領域。広告無効時（スクショ/UIテスト）と 18 歳未満と分かった人には何も表示しない。
/// 同意が取れず SDK を起動していない間は、レイアウトが跳ねないよう枠だけ確保して読み込まない。
struct AdBannerView: View {
    var body: some View {
        if AdManager.adsDisabled || AgeSignal.shared.isKnownMinor {
            EmptyView()
        } else if AdManager.shared.isStarted {
            BannerAdView()
                .frame(width: 320, height: BannerAdView.height)
        } else {
            Color.clear
                .frame(width: 320, height: BannerAdView.height)
        }
    }
}

struct BannerAdView: UIViewRepresentable {
    var adUnitID: String = AdManager.bannerAdUnitID

    static let height: CGFloat = 50

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = AdManager.rootViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}
