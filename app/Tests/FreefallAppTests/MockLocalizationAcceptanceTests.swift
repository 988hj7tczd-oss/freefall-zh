import AVFoundation
import FreefallClient
import FreefallCore
import SwiftUI
import Testing
@testable import FreefallApp

/// Offscreen, pure-mock acceptance for the R2 localization fixes. No real
/// permission, microphone, Keychain, credential, CLI, running-app or brain
/// query is made through the injected paths.
@MainActor
private func renderSettingsPermissions(_ state: AppState, mic: MicrophonePermission) -> [OBAccessibilityLog.Entry] {
    _ = NSApplication.shared
    OBAccessibilityLog.entries = []
    OBAccessibilityLog.recording = true
    defer { OBAccessibilityLog.recording = false }
    let view = SettingsView(state: state, pane: .privacy, mic: mic)
    let r = ImageRenderer(content: VStack(alignment: .leading) { view.permissionsRows }
        .frame(width: 700, height: 520))
    r.scale = 0.25
    #expect(r.cgImage != nil, "settings permissions rows did not render")
    return OBAccessibilityLog.entries
}

@MainActor
private func settingsMockState(_ granted: InputReadiness.Permissions) -> AppState {
    let s = onboardingState()
    s.readPermissions = { granted }
    s.keyInKeychain = { _ in false }
    s.captureMode = .screen
    s.companion.memoryEnabled = false
    return s
}

@MainActor
private func noteOnMacOS27_3() -> String? {
    ControlPermission.note(OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0))
}

@MainActor
@Test(arguments: [nil, 84])
func firstLookDoneLineIsVisibleAndSpoken(ms: Int?) async {
    let s = onboardingState()
    s.firstLookState = .done(planned: 0, said: "")
    s.firstLookMS = ms
    let line = ms.map { "Done in \($0) ms: “scroll down” became a scroll, with no model. Dry run, nothing moved." }
        ?? "Done: “scroll down” became a scroll, with no model. Dry run, nothing moved."
    let entries = await spoken(.agent, s)
    #expect(entries.contains { !$0.control && $0.label == line }, "first-look line is not in visible/VoiceOver text")
    #expect(entries.contains { $0.control && $0.hint?.contains("no model, no key and no permission") == true })
}

@MainActor
@Test(arguments: [AVAuthorizationStatus.denied, AVAuthorizationStatus.restricted])
func onboardingPermissionErrorIsVisibleAndSpoken(status: AVAuthorizationStatus) async {
    let s = onboardingState()
    let note = noteOnMacOS27_3()
    #expect(note != nil)
    s.controlPermissionNote = { note }
    let expectedNote = status == .denied
        ? "Turn on Freefall in Privacy & Security > Microphone."
        : "Your Mac restricts microphone access."
    let entries = await spoken(.permissions, s, mic: mockMicrophonePermission(status),
                               previewGrants: [false, false, false])
    #expect(entries.contains { !$0.control && $0.label == expectedNote })
    #expect(entries.contains { $0.control && $0.label == "Open System Settings for Microphone" })
    #expect(entries.contains { $0.control && $0.label == "Open System Settings for Screen Recording" })
    #expect(entries.contains { $0.control && $0.label == "Open System Settings for Accessibility" })
    if let expectedNote = note {
        #expect(expectedNote.contains("System & App Protection Override"))
        #expect(entries.contains { !$0.control && $0.label == expectedNote },
                "the macOS 27.3 permission note is not visible/VoiceOver text")
    }
}

@MainActor
@Test func onboardingPermissionNotAskedOffersLocalizedAllowControl() async {
    let s = onboardingState()
    let entries = await spoken(.permissions, s, mic: mockMicrophonePermission(.notDetermined),
                               previewGrants: [false, false, false])
    #expect(entries.contains { $0.control && $0.label == "Allow Microphone" })
    #expect(!entries.contains { $0.label == "Turn on Freefall in Privacy & Security > Microphone." })
    #expect(!entries.contains { $0.label == "Your Mac restricts microphone access." })
}

@MainActor
@Test func settingsStaleAndErrorNotesAreVisibleAndSpoken() {
    let granted = InputReadiness.Permissions(screenRecording: false, accessibility: false, microphone: .denied)
    let s = settingsMockState(granted)
    let note = noteOnMacOS27_3()
    #expect(note != nil)
    s.controlPermissionNote = { note }
    let entries = renderSettingsPermissions(s, mic: mockMicrophonePermission(.denied))
    let stale = InputReadiness.staleGrantNote(granted)
    #expect(stale?.contains("Already on for Freefall in System Settings?") == true)
    #expect(stale?.contains("Screen Recording and") == true || stale?.contains("Accessibility and") == true)
    #expect(entries.contains { !$0.control && $0.label == stale },
            "stale-permission troubleshooting note is not visible/VoiceOver text")
    if let expectedNote = note {
        #expect(entries.contains { !$0.control && $0.label == expectedNote },
                "the macOS 27.3 permission note is not visible/VoiceOver text in Settings")
    }
    let micControls = entries.filter {
        $0.control && $0.hint?.contains("Privacy & Security > Microphone") == true
    }
    #expect(!micControls.isEmpty)
    #expect(micControls.allSatisfy { $0.label == "Open" }, "denied microphone button should read Open")
}

@MainActor
@Test func settingsMicrophoneNotDeterminedButtonUsesLocalizedAllow() {
    let granted = InputReadiness.Permissions(screenRecording: true, accessibility: true, microphone: .notAsked)
    let s = settingsMockState(granted)
    let entries = renderSettingsPermissions(s, mic: mockMicrophonePermission(.notDetermined))
    let micControls = entries.filter {
        $0.control && $0.hint?.contains("Privacy & Security > Microphone") == true
    }
    #expect(!micControls.isEmpty)
    #expect(micControls.allSatisfy { $0.label == "Allow" }, "not-asked microphone button should read Allow")
    #expect(entries.contains { $0.control && $0.label == "Allow" })
    #expect(!entries.contains { $0.control && $0.label == "Allow" && $0.hint?.contains("Privacy & Security > Microphone") == false })
}

@Test func staleGrantNoteNamesOnlyMissingPermissions() {
    let all = InputReadiness.Permissions(screenRecording: true, accessibility: true, microphone: .allowed)
    #expect(InputReadiness.staleGrantNote(all) == nil)
    let screenOnly = InputReadiness.staleGrantNote(.init(screenRecording: false, accessibility: true, microphone: .allowed),
                                                   page: "Accessibility")
    #expect(screenOnly?.contains("In Screen Recording, select Freefall") == true)
    let axOnly = InputReadiness.staleGrantNote(.init(screenRecording: true, accessibility: false, microphone: .allowed),
                                               page: "Accessibility")
    #expect(axOnly?.contains("In Accessibility, select Freefall") == true)
    let both = InputReadiness.staleGrantNote(.init(screenRecording: false, accessibility: false, microphone: .allowed),
                                             page: "Accessibility")
    #expect(both?.contains("In Screen Recording and Accessibility, select Freefall") == true)
}

/// Default production branches keep their original behaviour; only the list
/// source or host-dependent note branch is replaced by the mock seams.
@MainActor
@Test func r2DefaultBranchesKeepProductionBehaviour() {
    let s = onboardingState()
    #expect(s.controlPermissionNote() == ControlPermission.note())
    #expect(ControlPermission.note(OperatingSystemVersion(majorVersion: 27, minorVersion: 2, patchVersion: 0))?.contains(ControlPermission.deviceControlName) == true)
    let override = noteOnMacOS27_3()
    #expect(override == "On this macOS, Accessibility for apps like Freefall is called System & App Protection Override. You can choose only the apps Freefall may control (Ask First or At Any Time) instead of Bypass System Protections.")
    let defaultName = ControlPermission.page()
    let stale = InputReadiness.staleGrantNote(.init(screenRecording: false, accessibility: false, microphone: .allowed))
    #expect(stale?.contains("In Screen Recording and \(defaultName), select Freefall") == true)
    let overrideName = ControlPermission.overrideName
    let staleOverride = InputReadiness.staleGrantNote(.init(screenRecording: true, accessibility: false, microphone: .allowed),
                                                     page: overrideName)
    #expect(staleOverride?.contains("In \(overrideName), select Freefall") == true)
}

/// appChoices still inserts a saved app that is not in the running list and
/// keeps the supplied order; only the list source can be injected.
@MainActor
@Test func settingsAppChoicesPreserveSavedEntryAndOrder() {
    #expect(SettingsView.appChoices("Saved", from: ["Alpha", "Beta"]) == ["Saved", "Alpha", "Beta"])
    #expect(SettingsView.appChoices("Beta", from: ["Alpha", "Beta"]) == ["Alpha", "Beta"])
    #expect(SettingsView.appChoices("", from: ["Alpha", "Beta"]) == ["Alpha", "Beta"])
}
