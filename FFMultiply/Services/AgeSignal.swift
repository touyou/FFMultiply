import DeclaredAgeRange
import Observation
import UIKit

/// 年齢の範囲をたずねることが法律で決まっている地域で、18 歳未満と分かった人には広告を出さない。
/// 答えはメモリに持つだけで、保存も送信もしない（広告 SDK にも渡さない）。
@MainActor
@Observable
final class AgeSignal {
    static let shared = AgeSignal()

    private(set) var isKnownMinor = false

    private init() {}

    /// 必要な地域でだけたずねる。ほかの地域・古い OS・失敗したときは、今までどおり広告を出す。
    func resolve() async {
        guard #available(iOS 26.4, *),
              let features = try? await AgeRangeService.shared.requiredRegulatoryFeatures,
              features.contains(.declaredAgeRangeRequired),
              let viewController = AdManager.rootViewController(),
              let response = try? await AgeRangeService.shared.requestAgeRange(ageGates: 18, in: viewController),
              case .sharing(let range) = response else { return }
        // たずねた区切りに届かない人は nil。地域の決まりで 18 以外の区切り（16 など）が返ることもある
        isKnownMinor = (range.lowerBound ?? 0) < 18
    }
}
