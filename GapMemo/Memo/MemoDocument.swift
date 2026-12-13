import Foundation

nonisolated struct Memo: Codable, Equatable, Identifiable {
    let id: UUID
    var content: String

    init(id: UUID = UUID(), content: String = "") {
        self.id = id
        self.content = content
    }

    var title: String {
        let firstLine = content.prefix { !$0.isNewline }
            .trimmingCharacters(in: .whitespaces)
        return firstLine.isEmpty ? "未命名" : firstLine
    }

    var shortTitle: String {
        title.count > 6 ? String(title.prefix(6)) + "…" : title
    }
}

nonisolated struct MemoDocument: Codable, Equatable {
    static let maximumCount = 6

    private(set) var memos: [Memo]
    private(set) var selectedMemoID: UUID

    init() {
        let memo = Memo()
        memos = [memo]
        selectedMemoID = memo.id
    }

    var isValid: Bool {
        (1...Self.maximumCount).contains(memos.count)
            && Set(memos.map(\.id)).count == memos.count
            && memos.contains { $0.id == selectedMemoID }
    }

    var selectedMemo: Memo {
        memos.first { $0.id == selectedMemoID } ?? memos[0]
    }

    @discardableResult
    mutating func select(_ id: UUID) -> Bool {
        guard id != selectedMemoID, memos.contains(where: { $0.id == id }) else { return false }
        selectedMemoID = id
        return true
    }

    @discardableResult
    mutating func updateContent(_ content: String, for id: UUID) -> Bool {
        guard let index = memos.firstIndex(where: { $0.id == id }),
              memos[index].content != content else { return false }
        memos[index].content = content
        return true
    }

    @discardableResult
    mutating func addMemo() -> Bool {
        guard memos.count < Self.maximumCount else { return false }
        let memo = Memo()
        memos.append(memo)
        selectedMemoID = memo.id
        return true
    }

    @discardableResult
    mutating func deleteSelectedMemo() -> Bool {
        guard let index = memos.firstIndex(where: { $0.id == selectedMemoID }) else { return false }
        memos.remove(at: index)
        if memos.isEmpty { memos.append(Memo()) }
        selectedMemoID = memos[min(index, memos.count - 1)].id
        return true
    }
}
