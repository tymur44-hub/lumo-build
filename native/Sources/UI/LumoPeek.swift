import SwiftUI
import UIKit

struct PeekRequest: Identifiable, Equatable {
    let chatId: String
    let folder: String?
    let fromBanner: Bool
    var id: String { chatId }
}
private struct PeekModeKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var lumoPeekMode: Bool {
        get { self[PeekModeKey.self] }
        set { self[PeekModeKey.self] = newValue }
    }
}

struct LumoPeekHost: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var extra = ExtraStore.shared
    var body: some View {
        if let r = model.peekRequest, model.loggedIn, !(extra.hasLock && extra.locked) {
            LumoPeekPanel(request: r).id(r.id)
        }
    }
}

private struct LumoPeekPanel: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var store = FolderStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduced
    let request: PeekRequest
    @State private var shown = false
    @State private var expanding = false
    @State private var deleting: ChatItem?
    @State private var addFolder = false
    @State private var keyboard = false
    private var chat: ChatItem? { model.chat(request.chatId) }

    var body: some View {
        GeometryReader { g in
            let showMenu = !request.fromBanner && !keyboard
            let menuHeight: CGFloat = showMenu ? 224 : 0
            let previewHeight = max(120, min(g.size.height - menuHeight - 34, g.size.height * (showMenu ? 0.59 : 0.83)))
            let previewWidth = max(1, g.size.width - 26)
            let previewTop = request.fromBanner ? CGFloat(5) : max(0, (g.size.height - previewHeight - (showMenu ? menuHeight + 8 : 0)) / 2)
            let radius: CGFloat = expanding ? 0 : 27
            ZStack(alignment: .topLeading) {
                Color.black.opacity(shown && !expanding ? 0.42 : 0).ignoresSafeArea()
                    .contentShape(Rectangle()).onTapGesture { close() }
                // The live ChatView is laid out at its animated bounds. No
                // scaleEffect on text, photos, controls or the scroll view.
                NavigationStack {
                    ChatView(chatId: request.chatId, pushed: true, peek: true,
                             onPeekExpand: { expand() }, onPeekClose: { close() }, peekExpanding: expanding)
                        .id(request.chatId)
                }
                .frame(width: expanding ? g.size.width : previewWidth,
                       height: expanding ? g.size.height : previewHeight)
                .background(Theme.bg)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(.white.opacity(expanding ? 0 : 0.14), lineWidth: 0.7).allowsHitTesting(false) }
                .position(x: g.size.width / 2,
                          y: expanding ? g.size.height / 2 : previewTop + previewHeight / 2)
                .offset(y: shown ? 0 : 15)
                .opacity(shown ? 1 : 0)
                .shadow(color: .black.opacity(expanding ? 0 : 0.20), radius: expanding ? 0 : 14, y: 7)
                .allowsHitTesting(!expanding)
                if showMenu, let c = chat {
                    actions(c)
                        .frame(width: previewWidth, height: menuHeight)
                        .position(x: g.size.width / 2, y: previewTop + previewHeight + 8 + menuHeight / 2)
                        .offset(y: shown && !expanding ? 0 : 12)
                        .opacity(shown && !expanding ? 1 : 0)
                        .allowsHitTesting(shown && !expanding)
                        .accessibilityHidden(expanding)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .onAppear { withAnimation(reduced ? nil : .spring(response: 0.34, dampingFraction: 0.90)) { shown = true } }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in withAnimation(.easeOut(duration: 0.2)) { keyboard = true } }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in withAnimation(.easeOut(duration: 0.2)) { keyboard = false } }
        .chatDeletion($deleting,onDone: { close() })
        .sheet(isPresented: $addFolder) { folderPicker }
    }
    private func close() {
        guard !expanding else { return }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),to: nil,from: nil,for: nil)
        withAnimation(reduced ? nil : .easeInOut(duration: 0.23)) { shown = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduced ? 0 : 0.24)) {
            if model.peekRequest == request { model.peekRequest = nil }
        }
    }
    private func expand() {
        guard !expanding else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        let owner = model.myId
        withAnimation(reduced ? nil : .timingCurve(0.22, 0.74, 0.24, 1, duration: 0.32)) { expanding = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduced ? 0 : 0.33)) {
            guard model.peekRequest == request, model.myId == owner else { return }
            if let owner = owner, model.messages[request.chatId] != nil {
                PeekNavigationHandoff.prepare(owner: owner, chat: request.chatId)
            }
            // The card has already reached its final bounds. Do not push
            // a second horizontal navigation transition underneath it.
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                model.open(request.chatId)
                model.peekRequest = nil
            }
        }
    }
    private func action(_ title: String,_ symbol: String, danger: Bool = false, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack { Text(title).font(.system(size: 15,weight: .medium)); Spacer(); Image(systemName: symbol).font(.system(size: 17)) }
                .foregroundColor(danger ? Theme.danger : Theme.text).padding(.horizontal,16).frame(height: 43).contentShape(Rectangle())
        }.buttonStyle(RowButtonStyle())
    }
    private func actions(_ c: ChatItem) -> some View {
        VStack(spacing: 0) {
            action(c.pinned ? "Открепить" : "Закрепить",c.pinned ? "pin.slash" : "pin") { Task { await model.setPinned(c.id,!c.pinned) }; close() }
            Divider().padding(.horizontal,12)
            action(request.folder == ChatFolder.all.rawValue ? "Добавить в папку" : "Убрать из папки",request.folder == ChatFolder.all.rawValue ? "folder.badge.plus" : "folder.badge.minus") {
                if let f = request.folder, f.hasPrefix("custom:") {
                    let id = String(f.dropFirst(7))
                    if var item = store.folders.first(where: { $0.id == id }) { item.chats.removeAll { $0 == c.id }; store.save(item) }
                    close()
                } else if let f = request.folder, let built = ChatFolder(rawValue:f), built != .all {
                    store.exclude(c.id,from:built); close()
                } else { addFolder = true }
            }
            Divider().padding(.horizontal,12)
            action(c.muted ? "Включить уведомления" : "Без звука",c.muted ? "bell" : "bell.slash") { Task { await model.setMuted(c.id,!c.muted) }; close() }
            Divider().padding(.horizontal,12)
            action("Отметить прочитанным","checkmark.message") {
                model.peekRequest = nil
                Task { await model.loadMessages(c.id); model.markRead(c.id) }
            }
            Divider().padding(.horizontal,12)
            action("Удалить чат","trash",danger:true) { deleting = c }
        }.background(Theme.panel,in: RoundedRectangle(cornerRadius: 24)).lumoGlass(RoundedRectangle(cornerRadius: 24))
    }
    private var folderPicker: some View {
        NavigationStack {
            List {
                ForEach(store.folders) { f in
                    Button { var x = f; if !x.chats.contains(request.chatId) { x.chats.append(request.chatId); store.save(x) }; addFolder = false; close() } label: { Label(f.name,systemImage:f.icon) }
                }
                if let c = chat {
                    ForEach(ChatFolder.allCases.filter { $0 != .all && !store.includes(c.id,in:$0) },id: \.self) { f in
                        Button { store.restore(c.id,to:f); addFolder = false; close() } label: { Label(f.title,systemImage:"folder") }
                    }
                }
                if store.folders.isEmpty { Text("Создайте папку в списке чатов").foregroundColor(Theme.muted) }
            }.navigationTitle("Добавить в папку").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.cancellationAction) { LumoToolbarIcon(symbol:"xmark",label:"Закрыть") { addFolder = false } } }
        }
    }
}

/// One-shot, account-scoped marker for a just-prepared preview.
@MainActor
enum PeekNavigationHandoff {
    private static var entry: (owner: String, chat: String, at: Date)?
    static func prepare(owner: String, chat: String) { entry = (owner, chat, Date()) }
    static func take(owner: String?, chat: String) -> Bool {
        guard let value = entry, value.owner == owner, value.chat == chat else { return false }
        entry = nil
        return Date().timeIntervalSince(value.at) < 3
    }
}
