// DSEG7 は Info.plist の UIAppFonts に "DSEG7ClassicMini-Bold.ttf" を登録すること。

import SwiftUI

extension Font {
    static func dseg7(size: CGFloat) -> Font {
        .custom("DSEG7ClassicMini-Bold", size: size)
    }

    static func futuraBold(size: CGFloat) -> Font {
        .custom("Futura-Bold", size: size)
    }

    static func futuraMedium(size: CGFloat) -> Font {
        .custom("Futura-Medium", size: size)
    }
}
