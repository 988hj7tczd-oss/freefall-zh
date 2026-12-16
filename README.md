# Freefall 中文版

**非官方汉化版 v0.1.0**，基于 [Freefall v0.2.0](https://github.com/walidboulanouar/freefall/releases/tag/v0.2.0)，不是上游项目的官方发行。

- 简体中文和繁体中文界面，跟随 macOS 的应用语言。部分模型输出、命令和后端消息仍使用原语言。
- 本发行的安装包仅针对 Apple 芯片 Mac，要求 macOS 14 或更新版本。Intel、Windows 和 Linux 不在本次发行范围。
- 与原版使用不同的应用标识和钥匙串服务。不要同时运行原版和中文版；它们默认使用同一本机后端端口，也会沿用上游的本地数据目录。
- 没有 Apple Developer ID 签名和 Apple 公证，安装后 macOS 可能要求确认来源。只从本仓库 Releases 下载，并用 SHA256SUMS 校验。无需关闭系统安全功能。
- 未启用上游应用内更新，避免将汉化版替换成上游英文版。更新请访问本仓库 Releases。
- 真实模型和权限由使用者自己设置。离线演练不录屏、不调用麦克风、不执行鼠标或键盘操作。

## 来源和许可

上游：[walidboulanouar/freefall](https://github.com/walidboulanouar/freefall)，基线提交 e92774592e0f7502c630040acdf3fe2df6da1872。
中文翻译来自 [be154 的社区提交](https://github.com/be154/freefall/commit/91b3665497cf191fcb27ad013064da21828f9071)，本发行对 v0.2.0 做了兼容合并。保留 [MIT 许可证和原版权声明](LICENSE)。原项目说明见 [README.upstream.md](README.upstream.md)。

开发者可在 Apple 芯片 Mac 上运行 zh-release/build-app.sh，复用经过固定 SHA-256 校验的上游后端。构建脚本不安装应用。
