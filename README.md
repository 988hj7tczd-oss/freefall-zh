# Freefall 中文版

**用中文说出你想做什么，让 AI 在 Mac 上帮你找按钮、做操作。**

Freefall 是运行在 macOS 菜单栏的开源语音控屏助手。你可以按住快捷键说话，也可以直接输入任务。第一次使用一款应用时，可以让它指出“导出”按钮，你再自己点；想让 AI 操作前，也可以先看它准备做哪些步骤。

本仓库是基于 [Freefall v0.3.2](https://github.com/walidboulanouar/freefall/releases/tag/v0.3.2) 的**非官方中文分叉**。中文版 v0.2.0 提供简体中文和繁体中文界面，保留上游 v0.3.2 的安全确认、协议与权限逻辑。部分模型输出、命令和后端提示仍使用原语言。

[下载中文版 v0.2.0](https://github.com/988hj7tczd-oss/freefall-zh/releases/tag/zh-v0.2.0) · [AI House 中文工具说明](https://www.aibunkhouse.com/tools#freefall)

## 四种操作模式

| 模式 | 它会做什么 | 适合什么时候用 |
| --- | --- | --- |
| 预演（Dry-run） | 列出拟执行的步骤，不点击、不输入 | 第一次试用，先确认它理解了任务 |
| 引导（Guide） | 解释步骤并指出屏幕位置，不代你操作 | “告诉我导出按钮在哪” |
| 后台（Background） | 在目标应用中操作，不移动你的系统鼠标指针 | 让它在目标应用里点击、输入或滚动 |
| 接管（Drive） | 在你允许后使用系统鼠标和键盘 | 确实需要前台操作时再用 |

想停止当前任务，可以在一秒内按两次 Esc。首次使用建议先选预演或引导，不要一开始就交给 AI 接管鼠标。

## 下载安装

1. 需要 **Apple 芯片 Mac（M 系列）和 macOS 14 或更新版本**。本次未提供 Intel、Windows 或 Linux 中文安装包。
2. 打开 [GitHub 发布页](https://github.com/988hj7tczd-oss/freefall-zh/releases/tag/zh-v0.2.0)，在 Assets（附件）下载 `Freefall-ZH-v0.2.0-macOS-arm64.dmg` 和 `SHA256SUMS`。下载到同一文件夹后，可运行 `shasum -a 256 -c SHA256SUMS` 核验。
3. 打开 DMG，将 **Freefall-ZH.app** 拖到「应用程序」。如果官方原版正在运行，请先退出。**中文版和官方原版不要同时运行。**
4. 启动后按界面提示设置。界面跟随 macOS 的应用语言。离线 Demo（演示）不需要 API Key；正式使用时，再进入「设置 → 模型」选择服务商、模型和对应密钥。

### 与官方原版的共存说明

中文版恢复了旧 v0.1.0 的独立身份：Bundle ID 为 `ai.freefall.app.zh`，显示名称为「Freefall 中文版」；Swift 应用的默认钥匙串服务为 `ai.freefall.app.zh`（仍可用 `FREEFALL_KEYCHAIN_SERVICE` 环境变量覆盖）。中文版安装包内的应用文件名为 `Freefall-ZH.app`，可以与官方原版 `Freefall.app` 并存于「应用程序」。

但是，**中文版和官方原版共享本地数据目录、后端默认端口和部分状态**：

- `~/.freefall`（任务数据、记忆、`acting.lock` 等）
- `~/Library/Application Support/Freefall`（任务历史、手册状态等）
- `~/.config/freefall`（后端配置）
- 本地后端默认地址 `ws://127.0.0.1:8765/v1/session`（`127.0.0.1:8765`）
- Python/CLI 路径仍使用原版应用标识和钥匙串服务 `ai.freefall.app`，与官方原版相同

因此两者可能读写同一批文件、争用同一后端端口和操作锁。不要同时运行中文版和官方原版，以免出现数据覆盖、端口冲突或误操作。

安装包使用 ad-hoc 签名并启用 Hardened Runtime，未做 Apple Developer ID 签名及 Apple 公证。macOS 第一次打开时可能提示无法验证来源。请从本仓库下载并核对校验值，不要关闭系统安全功能。中文版已禁用上游应用内更新（检查、下载、安装和回滚均不会启动），以免被自动换回英文原版；更新请查看本仓库 Releases（发行版）。

## 从一个小任务开始

- **先试文字：**选「预演」，输入“看看这页能不能向下滚动，先告诉我你准备怎么做”。先看步骤是否正确，再决定要不要执行。
- **再学操作：**选「引导」，输入“指出这个窗口的导出按钮，不要点击”。适合边学边操作。
- **确认后再执行：**需要它代你做时才切到「后台」；请给出具体应用和目标，不要把银行卡、账号设置或发布页面当成首次测试。

## 权限和隐私

- 要让它看见桌面内容，需要授权屏幕录制；要实际操作应用，需要辅助功能权限；只有用语音输入时才需要麦克风权限。
- **后台操作不等于本地推理。** 使用云端模型时，屏幕图像、任务文字和语音可能发给所选服务商。测试时建议只分享一个无敏感内容的应用，并先关掉 Live（实时）模式。
- v0.2.0 已验证候选 App 的离线构建、签名/权限项、界面本地化资源和安装包完整性。离线验证不启动 App，也不读取真实账户、钥匙串、麦克风或屏幕，不能代替对真实云模型、语音、权限组合或联网行为的验收。

## 来源和许可

上游：[walidboulanouar/freefall](https://github.com/walidboulanouar/freefall)，基线版本 v0.3.2，提交 `23c2f77a6c980ef8a0a006e224c8325723bce5bb`。
中文翻译来自 [be154 的社区提交](https://github.com/be154/freefall/commit/91b3665497cf191fcb27ad013064da21828f9071)，并沿用上游中文翻译贡献的兼容适配。保留 [MIT 许可证和原版权声明](LICENSE)。原项目说明见 [README.upstream.md](README.upstream.md)。

开发者可在 Apple 芯片 Mac 上运行 `zh-release/build-app.sh`，复用经过固定 SHA-256 校验的上游 v0.3.2 后端；也可通过 `FREEFALL_OFFICIAL_DMG` 指向已下载的官方 DMG 以离线构建。运行 `zh-release/package-dmg.sh` 生成 `Freefall-ZH-v0.2.0-macOS-arm64.dmg`。构建脚本不安装、不启动应用。
