# Gap Memo 开发约定

- 从可观察行为出发，沿 App 生命周期、面板事件、文本控件和存储入口验证变更。
- 使用 macOS 14+ 原生 API 和 Swift 6。用 AppKit 管理窗口、鼠标和原生编辑器，用 SwiftUI 管理面板布局。
- 按 `App`、`Notch`、`Memo`、`Design` 和 `Resources` 的现有边界放置代码。优先复用项目已有逻辑。
- 保持本地 JSON 的顺序和选中项，读失败时保留原文件，写失败时保留可重试的内存状态。
- 交付前运行 README 中的命令，使用 `.build/DevDerivedData`。行为变化时更新相应中文文档。
