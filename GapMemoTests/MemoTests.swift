import Foundation
import Testing

@Test func titleUsesFirstLineAndCountsGraphemes() {
    let memo = Memo(content: "  周会🇨🇳计划👏🏽明天\n第二行")
    #expect(memo.title == "周会🇨🇳计划👏🏽明天")
    #expect(memo.shortTitle == "周会🇨🇳计划👏🏽…")
    #expect(Memo(content: " \t\r\n第二行").shortTitle == "未命名")
    #expect(Memo(content: "一二三四五六").shortTitle == "一二三四五六")
}

@Test func documentEnforcesLimitAndKeepsABlankMemoAfterFinalDeletion() throws {
    var document = MemoDocument()
    let original = document.selectedMemoID
    let updatedOriginal = document.updateContent("原文", for: original)
    #expect(updatedOriginal)
    for _ in 1..<MemoDocument.maximumCount {
        let added = document.addMemo()
        #expect(added)
    }
    let addedBeyondLimit = document.addMemo()
    #expect(!addedBeyondLimit)
    let selectedOriginal = document.select(original)
    #expect(selectedOriginal)
    let deletedOriginal = document.deleteSelectedMemo()
    #expect(deletedOriginal)
    #expect(document.selectedMemoID == document.memos.first?.id)
    while document.memos.count > 1 {
        let deleted = document.deleteSelectedMemo()
        try #require(deleted)
    }
    let updatedLast = document.updateContent("最后一张", for: document.selectedMemoID)
    #expect(updatedLast)
    let deletedLast = document.deleteSelectedMemo()
    #expect(deletedLast)
    #expect(document.memos.count == 1)
    #expect(document.selectedMemo.content.isEmpty)
}

@MainActor
@Test func savingRoundTripsOrderSelectionAndChineseText() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = MemoFile(url: folder.appending(path: "memos.json"))
    let store = MemoStore(file: file)
    let firstID = store.document.selectedMemoID
    store.edit("第一张\n正文🇨🇳", id: firstID)
    #expect(store.add())
    let secondID = store.document.selectedMemoID
    store.edit("第二张", id: secondID)
    store.select(firstID)
    let reopened = MemoStore(file: file)
    #expect(reopened.document.memos.map(\.id) == [firstID, secondID])
    #expect(reopened.document.memos.map(\.content) == ["第一张\n正文🇨🇳", "第二张"])
    #expect(reopened.document.selectedMemoID == firstID)
}

@MainActor
@Test func readFailurePreservesOriginalBytes() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    let bytes = Data(#"{"memos":[]}"#.utf8)
    try bytes.write(to: url)
    let store = MemoStore(file: MemoFile(url: url))
    #expect(store.loadError != nil)
    store.edit("试写", id: store.document.selectedMemoID)
    #expect(!store.add())
    #expect(try Data(contentsOf: url) == bytes)
}

@MainActor
@Test func failedWriteKeepsPendingTextAndCanRetry() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = MemoFile(url: folder.appending(path: "memos.json"))
    let store = MemoStore(file: file)
    try Data().write(to: folder)
    store.edit("待保存", id: store.document.selectedMemoID)
    #expect(!store.saveNow())
    #expect(store.saveError != nil)
    #expect(store.hasUnsavedChanges)
    try FileManager.default.removeItem(at: folder)
    #expect(store.saveNow())
    #expect(store.saveError == nil)
    #expect(try file.read()?.selectedMemo.content == "待保存")
}

@MainActor
@Test func textChangesSaveTheLatestSnapshotAfterDebounce() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = MemoFile(url: folder.appending(path: "memos.json"))
    let store = MemoStore(file: file)
    let id = store.document.selectedMemoID

    store.edit("初稿", id: id)
    store.edit("最新正文", id: id)
    #expect(try file.read() == nil)

    let clock = ContinuousClock()
    let deadline = clock.now + .seconds(2)
    while store.hasUnsavedChanges, clock.now < deadline {
        try await Task.sleep(for: .milliseconds(25))
    }
    #expect(try file.read()?.selectedMemo.content == "最新正文")
    #expect(!store.hasUnsavedChanges)
}
