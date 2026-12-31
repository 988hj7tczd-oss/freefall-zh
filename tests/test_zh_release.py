"""Offline static checks for the Chinese v0.3.0 release.

These tests only read source files, plist/catalog text and the pinned update
key list. They never launch the app, read the real user's data, Keychain,
accounts, microphone or screen, or touch the network.
"""

import json
import plistlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def plist(path: str) -> dict:
    return plistlib.loads((ROOT / path).read_bytes())


def test_release_identity_is_isolated_and_matches_old_release() -> None:
    source_info = plist("app/Resources/Freefall-Info.plist")
    # The upstream source and core version stay 0.6.0; release identity is
    # overlaid by the pinned release build script, as in old v0.1.0.
    assert source_info["CFBundleShortVersionString"] == "0.6.0"
    assert source_info["CFBundleVersion"] == "1"
    assert source_info["LSMinimumSystemVersion"] == "14.0"
    assert source_info["CFBundleIdentifier"] == "ai.freefall.app"
    build = read("zh-release/build-app.sh")
    assert "plutil -replace CFBundleIdentifier -string ai.freefall.app.zh" in build
    assert "plutil -replace CFBundleDisplayName -string 'Freefall 中文版'" in build
    assert "plutil -replace CFBundleShortVersionString -string 0.3.0" in build
    assert "plutil -replace CFBundleShortVersionString -string 0.6.0" not in build
    assert "Freefall-ZH-v0.3.0-macOS-arm64.dmg" in build or "Freefall-ZH-v0.3.0-macOS-arm64.dmg" in read(
        "zh-release/package-dmg.sh"
    )
    # Sign the outer app last with hardened runtime and the official
    # entitlements; re-signing nested code with --deep is not allowed.
    sign_lines = [line for line in build.splitlines() if line.strip().startswith("codesign --force")]
    assert len(sign_lines) == 1
    assert "--options runtime" in sign_lines[0]
    assert "--entitlements app/Resources/Freefall.entitlements" in sign_lines[0]
    assert "--deep" not in sign_lines[0]


def test_official_entitlements_are_preserved() -> None:
    assert plist("app/Resources/Freefall.entitlements") == {
        "com.apple.security.app-sandbox": False,
        "com.apple.security.device.audio-input": True,
        "com.apple.security.automation.apple-events": True,
    }


def test_swift_keychain_service_is_chinese_and_override_remains() -> None:
    source = read("app/Sources/FreefallClient/KeychainWrite.swift")
    assert 'ProcessInfo.processInfo.environment["FREEFALL_KEYCHAIN_SERVICE"] ?? "ai.freefall.app.zh"' in source
    # The Python/CLI path is intentionally unchanged, matching old v0.1.0.
    cli = read("src/freefall/cli.py")
    assert 'APP_ID = "ai.freefall.app"' in cli
    assert 'return os.environ.get("FREEFALL_KEYCHAIN_SERVICE") or APP_ID' in cli


def test_shared_paths_ports_and_protocol_are_unchanged() -> None:
    assert 'public static let defaultBrainURL = "ws://127.0.0.1:8765/v1/session"' in read(
        "app/Sources/FreefallCore/Protocol.swift"
    )
    assert 'public static let version = "0.6.0"' in read("app/Sources/FreefallCore/Protocol.swift")
    appstate = read("app/Sources/FreefallApp/AppState.swift")
    assert 'appendingPathComponent(".config/freefall/config.toml")' in appstate
    assert 'appendingPathComponent("Freefall")' in appstate
    assert 'appendingPathComponent("history.json")' in appstate
    assert 'appendingPathComponent(".freefall")' in read("app/Sources/FreefallCore/Memory.swift")
    assert 'data_dir: str = str(Path.home() / ".freefall")' in read("src/freefall/config.py")
    assert 'serve.add_argument("--host", default="127.0.0.1")' in read("src/freefall/cli.py")
    assert 'serve.add_argument("--port", type=int, default=8765)' in read("src/freefall/cli.py")
    assert 'FILE_NAME = "acting.lock"' in read("src/freefall/safety/acting.py")


def test_in_app_upstream_update_is_disabled_at_every_entry_point() -> None:
    main = read("app/Sources/FreefallApp/main.swift")
    for token in (
        "UpdateController(",
        "UpdateController.menuAction",
        "UpdateController.rollbackAction",
        "updateItem",
        "refreshUpdateItem",
        "state.openUpdate",
    ):
        assert token not in main, token
    settings = read("app/Sources/FreefallApp/SettingsView.swift")
    assert "updateDaily" not in settings
    assert "Check for updates once a day" not in settings
    popover = read("app/Sources/FreefallApp/PopoverView.swift")
    for token in ("updateNote", "updateNotice", "openUpdate"):
        assert token not in popover, token
    controller = read("app/Sources/FreefallApp/UpdateController.swift")
    assert "static let isEnabled = false" in controller
    assert controller.count("Self.isEnabled") >= 9
    assert "SecureFieldMask.restoreAfterCrash()" in main
    assert "manual-accessibility.json" in main
    assert "6a56507a56c367b880d32a321398bc8c7170d790fec1181beb65dc5134b5f605" in read("zh-release/build-app.sh")
    assert "2987b1e4675310f695fc53ce60c212cc4b00a67b5430b195a31d59f1b19df9a8" in read("zh-release/build-app.sh")
    for guard in (
        "func start() {\n        guard Self.isEnabled else { return }",
        "func menuAction() {\n        guard Self.isEnabled else { return }",
        "func rollbackAction() {\n        guard Self.isEnabled else { return }",
        "func download(_ o: UpdateCheck.Offer) {\n        guard Self.isEnabled else { return }",
        "func install(_ s: UpdateInstaller.Staged) {\n        guard Self.isEnabled else { return }",
        "func askToRollback() {\n        guard Self.isEnabled else { return }",
    ):
        assert guard in controller, guard
    # No update verification key is shipped in the fork.
    keys = json.loads(read("src/freefall/update_keys.json"))
    assert keys == {"schema": 1, "keys": []}


def test_readme_documents_release_identity_compatibility_and_caveats() -> None:
    readme = read("README.md")
    for phrase in (
        "Freefall v0.6.0",
        "中文版 v0.3.0",
        "zh-v0.3.0",
        "Freefall-ZH-v0.3.0-macOS-arm64.dmg",
        "Apple 芯片",
        "macOS 14",
        "不要同时运行",
        "~/.freefall",
        "Application Support/Freefall",
        "~/.config/freefall",
        "127.0.0.1:8765",
        "ai.freefall.app.zh",
        "FREEFALL_KEYCHAIN_SERVICE",
        "Apple Developer ID",
        "公证",
        "应用内更新",
        "MIT",
    ):
        assert phrase in readme, phrase
    dmg_readme = read("zh-release/README-dmg.md")
    for phrase in (
        "不要同时运行",
        "~/.freefall",
        "Application Support/Freefall",
        "~/.config/freefall",
        "127.0.0.1:8765",
        "Apple 芯片",
        "macOS 14",
        "Apple Developer ID",
        "公证",
        "应用内更新",
        "MIT",
    ):
        assert phrase in dmg_readme, phrase
    # Keep the source README's upstream attribution and license section honest.
    assert re.search(r"walidboulanouar/freefall", readme)
