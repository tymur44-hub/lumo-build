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
            let showMenu = !request.fromBanner && !keyboard && !expanding
            let menuHeight: CGFloat = showMenu ? 224 : 0
            let panelHeight = expanding ? g.size.height : max(180,min(g.size.height-menuHeight-34,g.size.height * (showMenu ? 0.59 : 0.83)))
            ZStack(alignment: request.fromBanner ? .top : .center) {
                Color.black.opacity(shown && !expanding ? 0.42 : 0).ignoresSafeArea()
                    .contentShape(Rectangle()).onTapGesture { close() }
                VStack(spacing: 8) {
                    NavigationStack {
                        ChatView(chatId: request.chatId,pushed: false,peek: true,onPeekExpand: { expand() })
                            .id(request.chatId)
                    }
                    .frame(height: panelHeight)
                    .background(Theme.bg)
                    .clipShape(RoundedRectangle(cornerRadius: expanding ? 0 : 27,style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: expanding ? 0 : 27).stroke(.white.opacity(expanding ? 0 : 0.14),lineWidth: 0.7).allowsHitTesting(false) }
                    if showMenu, let c = chat { actions(c).transition(.opacity.combined(with: .scale(scale: 0.95,anchor: .top))) }
                }
                .padding(.horizontal,expanding ? 0 : 13)
                .padding(.top, request.fromBanner && !expanding ? 5 : 0)
                .scaleEffect(x: shown ? 1 : 0.65,y: shown ? 1 : 0.12,anchor: request.fromBanner ? .top : .center)
                .opacity(shown ? 1 : 0)
                .shadow(color: .black.opacity(expanding ? 0 : 0.27),radius: 22,y: 10)
            }
            .frame(maxWidth: .infinity,maxHeight: .infinity)
        }
        .onAppear { withAnimation(reduced ? nil : .spring(response: 0.44,dampingFraction: 0.84)) { shown = true } }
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
        withAnimation(reduced ? nil : .spring(response: 0.38,dampingFraction: 0.86)) { expanding = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduced ? 0 : 0.36)) {
            guard model.peekRequest == request else { return }
            model.peekRequest = nil; model.open(request.chatId)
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
