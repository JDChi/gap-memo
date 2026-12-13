import Foundation
import Observation

nonisolated struct MemoFile {
    let url: URL

    func read() throws -> MemoDocument? {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
        let document = try JSONDecoder().decode(MemoDocument.self, from: data)
        guard document.isValid else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return document
    }

    func write(_ document: MemoDocument) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(document)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }
}

@MainActor
@Observable
final class MemoStore {
    let file: MemoFile
    private(set) var document = MemoDocument()
    private(set) var loadError: String?
    private(set) var saveError: String?
    private(set) var hasUnsavedChanges = false
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    init(file: MemoFile) {
        self.file = file
        reload()
    }

    func reload() {
        guard loadError != nil || !hasUnsavedChanges else { return }
        do {
            if let savedDocument = try file.read() {
                document = savedDocument
            }
            loadError = nil
        } catch {
            loadError = error.localizedDescription
        }
    }

    func edit(_ content: String, id: UUID) {
        guard loadError == nil, document.updateContent(content, for: id) else { return }
        hasUnsavedChanges = true
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(500))
            } catch {
                return
            }
            self?.saveNow()
        }
    }

    func select(_ id: UUID) {
        guard loadError == nil, document.select(id) else { return }
        hasUnsavedChanges = true
        saveNow()
    }

    @discardableResult
    func add() -> Bool {
        guard loadError == nil, document.addMemo() else { return false }
        hasUnsavedChanges = true
        saveNow()
        return true
    }

    func deleteSelected() {
        guard loadError == nil, document.deleteSelectedMemo() else { return }
        hasUnsavedChanges = true
        saveNow()
    }

    @discardableResult
    func saveNow() -> Bool {
        saveTask?.cancel()
        saveTask = nil
        guard hasUnsavedChanges else { return true }
        guard loadError == nil else { return false }
        do {
            try file.write(document)
            hasUnsavedChanges = false
            saveError = nil
            return true
        } catch {
            saveError = error.localizedDescription
            return false
        }
    }
}
