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

    private static let declinedKey = "ageRangeDeclined"

    private init() {}

    /// 必要な地域でだけたずねる。ほかの地域・古い OS・失敗したときは、今までどおり広告を出す。
    func resolve() async {
        guard #available(iOS 26.2, *),
              !UserDefaults.standard.bool(forKey: Self.declinedKey),
              await Self.isRequestRequired(),
              let viewController = AdManager.rootViewController() else { return }
        do {
            let response = try await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: viewController)
            if case .sharing(let range) = response {
                // upperBound は、16〜17 歳のとき 17 とも 18 とも読める（Apple の文書が食い違う）。18 歳以上なら nil
                isKnownMinor = range.upperBound.map { $0 <= 18 } ?? false
            } else {
                UserDefaults.standard.set(true, forKey: Self.declinedKey)
            }
        } catch {
            // 案内を断られたら、もうたずねない。通信できないときなどは次の起動でたずね直す
            if #available(iOS 27.0, *), case AgeRangeService.Error.declinedOnboarding = error {
                UserDefaults.standard.set(true, forKey: Self.declinedKey)
            }
        }
    }

    @available(iOS 26.2, *)
    private static func isRequestRequired() async -> Bool {
        if (try? await AgeRangeService.shared.isEligibleForAgeFeatures) == true { return true }
        guard #available(iOS 26.4, *) else { return false }
        let features = try? await AgeRangeService.shared.requiredRegulatoryFeatures
        return features?.contains(.declaredAgeRangeRequired) == true
    }
}
