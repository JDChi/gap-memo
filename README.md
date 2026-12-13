# Gap Memo

Gap Memo 是一款从 MacBook 屏幕刘海展开的本地便签。运行后，它没有 Dock 图标和菜单栏图标。支持 macOS 14 及更新版本，需要带内建刘海的 MacBook。

## 使用

- 把指针停在刘海约 200 毫秒，黑色面板会向下展开。预览时把指针移出面板约 300 毫秒，面板会收起。
- 点击正文开始编辑。编辑期间移开指针仍可继续输入，按 Esc 或点击面板外结束编辑。中文正在组字时，Esc 先由输入法处理。
- 点击标签切换便签，悬停标签可查看完整首行。点击「＋」新建并编辑，最多六张。
- 从「···」菜单删除当前便签或退出。删除最后一张会留下一张新的空白便签。

便签保存在 `~/Library/Application Support/GapMemo/memos.json`。出现保存错误时，面板会保留当前文字，可以点击「重试」。

## 构建与测试

用 Xcode 26 打开 `GapMemo.xcodeproj`，选择 `GapMemo` scheme 运行或测试。现有工程可直接使用。修改文件结构后，可用 XcodeGen 和 `project.yml` 重新生成工程。

```sh
xcodebuild -project GapMemo.xcodeproj -scheme GapMemo \
  -destination 'platform=macOS' -derivedDataPath .build/DevDerivedData \
  CODE_SIGNING_ALLOWED=NO test
```

需求和实机验收见[产品说明](docs/product.md)。模块分工和文件格式见[架构说明](docs/architecture.md)。
