# Gap Memo 开发约定

- 从可观察行为出发，沿 App 生命周期、面板事件、文本控件和存储入口验证变更。
- 使用 macOS 14+ 原生 API 和 Swift 6。用 AppKit 管理窗口、鼠标和原生编辑器，用 SwiftUI 管理面板布局。
- 按 `App`、`Notch`、`Memo`、`Design` 和 `Resources` 的现有边界放置代码。优先复用项目已有逻辑。
- 保持本地 JSON 的顺序和选中项，读失败时保留原文件，写失败时保留可重试的内存状态。
- 行为变化时更新中文产品或架构文档，并按需复跑 [实机验收](docs/acceptance.md)。

## 构建与测试

使用 Xcode 26 打开已提交的 `GapMemo.xcodeproj`，选择共享 `GapMemo` scheme。调整版本、文件结构或工程配置时，更新 `project.yml`、运行 `xcodegen generate` 并提交重新生成的工程。构建和测试无需安装 XcodeGen。

```sh
xcodebuild -project GapMemo.xcodeproj -scheme GapMemo \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/DevDerivedData \
  CODE_SIGNING_ALLOWED=NO test
```

## 打包与发布

1. 运行 `scripts/build-dmg.sh 0.1.0`，将示例版本换成实际版本。脚本先跑测试，再以传入的版本号构建 arm64 Release。本地构建号为 1，GitHub Actions 使用工作流运行编号。
2. 脚本校验应用内的版本并生成 `dist/GapMemo-<版本号>.dmg`。其中包含 ad-hoc 签名应用和「应用程序」快捷方式。
3. 将发布提交推到远端，再将同一提交的 `vX.Y.Z` 标签推到远端。GitHub Actions 在 `macos-26` 上运行同一脚本，然后将 DMG 复制为固定文件名 `GapMemo.dmg` 并发布 Release。
