// DSEG7 は Info.plist の UIAppFonts に "DSEG7ClassicMini-Bold.ttf" を登録すること。

import SwiftUI

// `size:` は Dynamic Type に合わせて伸びる（`.custom(_:size:)` は body 基準で拡大される）。
// 枠に収める必要がある所だけ `fixedSize:` を使う。
extension Font {
    static func dseg7(size: CGFloat) -> Font {
        .custom("DSEG7ClassicMini-Bold", size: size)
    }

    static func dseg7(fixedSize: CGFloat) -> Font {
        .custom("DSEG7ClassicMini-Bold", fixedSize: fixedSize)
    }

    static func futuraBold(size: CGFloat) -> Font {
        .custom("Futura-Bold", size: size)
    }

    static func futuraBold(fixedSize: CGFloat) -> Font {
        .custom("Futura-Bold", fixedSize: fixedSize)
    }

    static func futuraMedium(size: CGFloat) -> Font {
        .custom("Futura-Medium", size: size)
    }
}
