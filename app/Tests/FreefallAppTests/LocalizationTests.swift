import Foundation
import Testing
@testable import FreefallClient

private struct Catalog: Decodable {
    struct Unit: Decodable {
        let state: String
        let value: String
    }
    struct Translation: Decodable { let stringUnit: Unit }
    struct Entry: Decodable { let localizations: [String: Translation] }
    let sourceLanguage: String
    let strings: [String: Entry]

    static func load(_ name: String) throws -> Catalog {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: app.appendingPathComponent("Resources/\(name).xcstrings"))
        return try JSONDecoder().decode(Catalog.self, from: data)
    }
}

@Test(arguments: ["Localizable", "InfoPlist"])
func everyShippedLanguageHasEveryString(table: String) throws {
    let catalog = try Catalog.load(table)
    #expect(catalog.sourceLanguage == "en")
    #expect(!catalog.strings.isEmpty)
    for (key, entry) in catalog.strings {
        for language in ["zh-Hans", "zh-Hant"] {
            let unit = try #require(entry.localizations[language]?.stringUnit, "\(table) / \(language) / \(key)")
            #expect(unit.state == "translated", "\(language) / \(key)")
            #expect(!unit.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(language) / \(key)")
        }
    }
}

// Exercise Foundation lookup and argument reordering without changing the
// test runner's language, opening the app or asking for any permissions.
@Test(arguments: ["zh-Hans", "zh-Hant"])
func confirmationKeepsItsActionAndCountdown(language: String) throws {
    let catalog = try Catalog.load("Localizable")
    let table = catalog.strings.compactMapValues { $0.localizations[language]?.stringUnit.value }
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let folder = directory.appendingPathComponent("\(language).lproj")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let data = try PropertyListSerialization.data(fromPropertyList: table, format: .binary, options: 0)
    try data.write(to: folder.appendingPathComponent("Localizable.strings"))
    let bundle = try #require(Bundle(url: folder))
    let action = "Save CaseSensitive.PDF 100% %@"
    let seconds = 7
    let spoken = BuddyModel.Confirm.prompt(summary: action, seconds: seconds, bundle: bundle)
    #expect(spoken.contains(language == "zh-Hans" ? "7 秒内确认" : "7 秒內確認"))
    #expect(spoken.hasSuffix(action))
    let timer = String(localized: "\(seconds) s left", bundle: bundle)
    #expect(timer == (language == "zh-Hans" ? "剩余 7 秒" : "剩餘 7 秒"))
    let approve = String(localized: "confirmation.now", defaultValue: "Now", bundle: bundle)
    #expect(approve == (language == "zh-Hans" ? "立即执行" : "立即執行"))
    #expect(approve != String(localized: "Now", bundle: bundle))

    let appName = "Safari"
    let recipient = "OpenAI"
    let suffix = ""
    let disclosure = String(localized: "Private: sending only \(appName) to \(recipient)\(suffix)", bundle: bundle)
    #expect(disclosure.contains(recipient))
    #expect(disclosure.hasSuffix(appName))
    let voice = String(localized: "; your voice stays on this Mac", bundle: bundle)
    let local = String(localized: "Private: sending only \(appName) to \(recipient)\(voice)", bundle: bundle)
    #expect(local == disclosure + voice)
    #expect(String(localized: "Untranslated example", bundle: bundle) == "Untranslated example")
}

// R2: the four previously plain-English display strings must resolve through
// the shipped catalog in both Chinese scripts and keep their format arguments.
@Test(arguments: ["zh-Hans", "zh-Hant"])
func firstLookPermissionAndStaleNotesAreLocalized(language: String) throws {
    let catalog = try Catalog.load("Localizable")
    let table = catalog.strings.compactMapValues { $0.localizations[language]?.stringUnit.value }
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let folder = directory.appendingPathComponent("\(language).lproj")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let data = try PropertyListSerialization.data(fromPropertyList: table, format: .binary, options: 0)
    try data.write(to: folder.appendingPathComponent("Localizable.strings"))
    let bundle = try #require(Bundle(url: folder))

    let hans = language == "zh-Hans"
    let done = String(localized: "Done: “scroll down” became a scroll, with no model. Dry run, nothing moved.", bundle: bundle)
    let doneMS = String(localized: "Done in \(84) ms: “scroll down” became a scroll, with no model. Dry run, nothing moved.", bundle: bundle)
    let note = String(localized: "On this macOS, Accessibility for apps like Freefall is called System & App Protection Override. You can choose only the apps Freefall may control (Ask First or At Any Time) instead of Bypass System Protections.", bundle: bundle)
    // Compose the troubleshooting note the way InputReadiness.staleGrantNote
    // does: localized names, localized join, then the localized sentence.
    let screen = String(localized: "Screen Recording", bundle: bundle)
    let ax = String(localized: "Accessibility", bundle: bundle)
    let both = String(localized: "\(screen) and \(ax)", bundle: bundle)
    let stale = String(localized: "Already on for Freefall in System Settings? macOS can keep the entry of an older copy after an update or a rebuild. In \(both), select Freefall, remove it with -, add this copy with +, then quit and reopen Freefall.", bundle: bundle)
    let allow = String(localized: "Allow", bundle: bundle)
    let open = String(localized: "Open", bundle: bundle)
    #expect(screen == (hans ? "屏幕录制" : "螢幕錄製"))
    #expect(ax == (hans ? "辅助功能" : "輔助使用"))
    #expect(both == (hans ? "屏幕录制 和 辅助功能" : "螢幕錄製 和 輔助使用"))
    #expect(done == (hans ? "已完成：未使用模型，“向下滚动”已转为滚动。模拟运行，未实际移动。"
                            : "已完成：未使用模型，「向下捲動」已轉為捲動。模擬執行，未實際移動。"))
    #expect(doneMS == (hans ? "已在 84 毫秒内完成：未使用模型，“向下滚动”已转为滚动。模拟运行，未实际移动。"
                            : "已在 84 毫秒內完成：未使用模型，「向下捲動」已轉為捲動。模擬執行，未實際移動。"))
    #expect(note.contains(hans ? "辅助功能" : "輔助使用") && note.contains("System & App Protection Override"))
    #expect(note.contains(hans ? "“系统与 App 保护覆盖" : "「系統與 App 保護覆寫"))
    #expect(stale.contains(hans ? "“系统设置”" : "「系統設定」"))
    #expect(stale.contains(hans ? "请在 \(both) 中选择 Freefall，用 - 移除，再用 + 添加此副本"
                               : "請在 \(both) 中選擇 Freefall，用 - 移除，再用 + 加入此副本"))
    #expect(!stale.contains("Screen Recording") && !stale.contains("Accessibility") && !stale.contains("System Settings"))
    #expect(allow == (hans ? "允许" : "允許"))
    #expect(open == (hans ? "打开" : "打開"))
    for value in [done, doneMS, note, stale] {
        #expect(!value.isEmpty)
    }
}
