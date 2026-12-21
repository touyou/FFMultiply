// Siri AI（27.3）がツールとして呼べる Intent。ツールを足すと Siri は App Shortcut を使わなくなるので、
// App Shortcut の 4 本を必ず含める。消す操作は確認する版だけで、確認なしの …NowIntent は入れない。
// 型に @available を付けると 27.2 以前の Shortcuts から消えるので拡張に分け、ToolIntent の無い
// 27.2 の SDK は AppIntents の版（27.3 = 301.2）で外す。
import AppIntents

#if canImport(AppIntents, _version: 301.2)

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension StartTimeAttackIntent: ToolIntent {}

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension GetHighScoreIntent: ToolIntent {}

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension ShowScoresIntent: ToolIntent {}

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension RegisterHighScoreIntent: ToolIntent {}

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension SetUserNameIntent: ToolIntent {}

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension LeaveRankingIntent: ToolIntent {}

@available(iOS 27.3, macOS 27.3, visionOS 27.3, *)
extension DeleteAllScoresIntent: ToolIntent {}

#endif
