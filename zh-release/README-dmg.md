# Freefall 中文版 v0.2.0

本安装包基于 Freefall v0.3.2，提供简体中文和繁体中文界面。需要 **Apple 芯片 Mac（M 系列）和 macOS 14 或更新版本**。

## 安装

1. 将 `Freefall-ZH.app` 拖到「应用程序」。
2. 如果官方原版正在运行，请先退出。
3. 首次打开时，如果 macOS 提示无法验证开发者，请先确认 DMG 的 SHA-256 与本仓库 `SHA256SUMS` 一致，再从「隐私与安全性」允许打开。不要关闭系统安全功能。

## 与官方原版共存

中文版使用独立的 Bundle ID `ai.freefall.app.zh` 和显示名称「Freefall 中文版」，Swift 默认钥匙串服务为 `ai.freefall.app.zh`（可用 `FREEFALL_KEYCHAIN_SERVICE` 覆盖）。但中文版与官方原版共享以下本地路径和默认端口：

- `~/.freefall`
- `~/Library/Application Support/Freefall`
- `~/.config/freefall`
- `127.0.0.1:8765`

Python/CLI 路径仍使用原版钥匙串服务 `ai.freefall.app`。**中文版和官方原版不要同时运行**，以免争用端口、操作锁或互相覆盖数据。

## 更新与签名

- 本版本已禁用上游应用内更新，不会自动下载、安装或回滚为英文官方版；更新请查看本仓库 Releases。
- 安装包使用 ad-hoc 签名和 Hardened Runtime，未做 Apple Developer ID 签名及 Apple 公证。
- 保留官方三项权限项：音频输入、Apple Events 自动化和非沙盒（与上游一致）。

## 许可与来源

基于 [walidboulanouar/freefall](https://github.com/walidboulanouar/freefall) v0.3.2，保留 [MIT 许可证](LICENSE) 和原版权声明。
