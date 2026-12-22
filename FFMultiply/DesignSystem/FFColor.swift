import SwiftUI

enum FFColor {
    static let blackBackground = Color("FFBlackBackground")
    static let blackReversible = Color("FFBlackReversible")
    static let brown = Color("FFBrown")
    static let darkGray = Color("FFDarkGray")
    static let gray = Color("FFGray")
    static let green = Color("FFGreen")
    static let homeBackground = Color("FFHomeBackground")
    static let greenBackground = Color("FFGreenBackground")
    static let lightGrayBackground = Color("FFLightGrayBackground")
    static let mutedText = Color("FFMutedText")
    static let red = Color("FFRed")
    static let settingGray = Color("FFSettingGray")
    static let white = Color("FFWhite")
    static let whiteBackground = Color("FFWhiteBackground")

    /// 塗りのボタン・バッジの文字。ダークの塗りは明るいので、白ではなく黒にする
    static let onProminent = whiteBackground
}
