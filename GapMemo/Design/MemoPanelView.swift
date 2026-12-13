import SwiftUI

struct MemoPanelView: View {
    unowned let controller: NotchController
    let store: MemoStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let expanded = controller.expanded
        VStack(spacing: 10) {
            tabs
            if let error = store.loadError {
                storageMessage("无法读取便签", error: error, retry: store.reload)
                Spacer()
            } else {
                if let error = store.saveError {
                    storageMessage("尚未保存", error: error) { store.saveNow() }
                }
                MemoEditor(
                    memo: store.document.selectedMemo,
                    focusRequest: controller.focusRequest,
                    onAttach: controller.attachEditor,
                    onBeginEditing: controller.editByClick,
                    onEdit: { store.edit($0, id: $1) }
                )
                .id(store.document.selectedMemoID)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, controller.notchDepth + 3)
        .padding(.bottom, 13)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black, in: UnevenRoundedRectangle(bottomLeadingRadius: 16, bottomTrailingRadius: 16))
        .overlay {
            if controller.confirmingDelete {
                VStack(spacing: 14) {
                    Text("删除这张便签？")
                    HStack {
                        Button("取消", action: controller.cancelDelete)
                        Button("删除", role: .destructive, action: controller.deleteMemo)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black.opacity(0.94), in: UnevenRoundedRectangle(bottomLeadingRadius: 16, bottomTrailingRadius: 16))
            }
        }
        .opacity(expanded ? 1 : 0)
        .scaleEffect(x: expanded ? 1 : 0.46, y: expanded ? 1 : 0.12, anchor: .top)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.17), value: expanded)
        .preferredColorScheme(.dark)
    }

    private var tabs: some View {
        HStack(spacing: 6) {
            if store.loadError == nil {
                ForEach(store.document.memos) { memo in
                    let selected = memo.id == store.document.selectedMemoID
                    Button {
                        controller.selectMemo(memo.id)
                    } label: {
                        Text(memo.shortTitle)
                            .font(.system(size: 12, weight: selected ? .semibold : .regular))
                            .lineLimit(1)
                            .foregroundStyle(selected ? .white : Color(white: 0.67))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .overlay(alignment: .bottom) {
                                if selected {
                                    Rectangle()
                                        .fill(.white)
                                        .frame(width: 16, height: 1)
                                }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(memo.title)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
                if store.document.memos.count < MemoDocument.maximumCount {
                    icon("plus", label: "新建便签", action: controller.addMemo)
                }
            } else {
                Spacer()
            }
            icon("ellipsis", label: "更多操作", action: controller.openMenu)
        }
    }

    private func icon(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .frame(width: 22, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private func storageMessage(_ title: String, error: String, retry: @escaping () -> Void) -> some View {
        HStack {
            Text(title).font(.caption).foregroundStyle(.orange).help(error)
            Spacer()
            Button("重试", action: retry)
                .controlSize(.small)
        }
    }
}
