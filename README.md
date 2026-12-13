# Gap Memo

藏在 MacBook 刘海里的极简便签。

[![最新版本](https://img.shields.io/github/v/release/JDChi/gap-memo?display_name=tag&label=%E7%89%88%E6%9C%AC)](https://github.com/JDChi/gap-memo/releases/latest)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-222222)
![Apple Silicon](https://img.shields.io/badge/%E6%9E%B6%E6%9E%84-Apple%20Silicon-222222)

把指针移到刘海即可查看，点击正文即可编辑。应用没有 Dock 图标和菜单栏图标。

[**下载 Gap Memo（DMG）**](https://github.com/JDChi/gap-memo/releases/latest/download/GapMemo.dmg)

支持搭载 Apple 芯片、内建屏幕带刘海且运行 macOS 14 或更新版本的 MacBook。

## 操作演示

https://github.com/user-attachments/assets/146e6335-569c-456a-99ac-89df111c39f4

[打开 H.264 兼容版 MP4](docs/media/gap-memo.mp4)

## 安装

1. 打开下载的 `GapMemo.dmg`。
2. 把 `GapMemo.app` 拖入「应用程序」，再从「应用程序」打开。
3. 将指针停在刘海约 200 毫秒，便签会向下展开。

目前的发行版采用 ad-hoc 签名，未经 Apple 公证。首次打开时，macOS 可能提示无法验证开发者。确认文件来自本项目的 GitHub Releases。尝试打开一次后，前往「系统设置 → 隐私与安全性」选择「仍要打开」。[发行页](https://github.com/JDChi/gap-memo/releases) · [Apple 官方说明](https://support.apple.com/zh-cn/102445)

## 使用

- 悬停时只预览，移开约 300 毫秒收起。点进正文后可以把指针移开继续输入，按 Esc 或点击面板外结束编辑。
- 点击标签切换便签，悬停标签可查看完整首行。「＋」新建便签，最多六张。「···」菜单可删除便签或退出。
- 便签自动保存在本机的 `~/Library/Application Support/GapMemo/memos.json`。

## 更新

从「···」菜单退出 Gap Memo，下载最新 DMG，再将新版本拖入「应用程序」并替换旧应用。新版本会继续读取同一份本地便签。

开发与发布流程见 [AGENTS.md](AGENTS.md)。更多细节见[产品说明](docs/product.md)和[架构说明](docs/architecture.md)。
