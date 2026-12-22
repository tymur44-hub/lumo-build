import SwiftUI
import UIKit

private struct ChatSearchOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

enum ChatFolder: String, CaseIterable {
    case all, privateChats, groups, channels
    var title: String {
        switch self {
        case .all: return "Все"
        case .privateChats: return "Частный"
        case .groups: return "Группы"
        case .channels: return "Каналы"
        }
    }
}

struct ChatListView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var vice = ViceState.shared
    @ObservedObject private var liveLocation=LumoLiveLocation.shared
    @ObservedObject private var rcfg = RemoteConfig.shared
    @State private var query = ""
    @State private var results: [SearchResult] = []
    @State private var searching = false
    @State private var folder: ChatFolder = .all
    /// выбранная своя папка (если есть — главнее встроенной)
    @State private var customFolder: String?
    @ObservedObject private var fstore = FolderStore.shared
    @State private var editFolder: FolderStore.Folder?
    @State private var newFolder = false
    @State private var manageFolders = false
    @State private var showArchive = false
    @State private var showNew = false
    @State private var chosen = Set<String>()
    @State private var deleteBatch = false
    private var editingList: Bool { model.chatListEditing }

    private func toggleEditing() {
        withAnimation(reduceDropMotion ? nil : .spring(response: 0.26,dampingFraction: 0.84)) {
            swipeOpen = nil
            chosen.removeAll()
            model.chatListEditing.toggle()
        }
    }

    private var selectionBar: some View {
        HStack {
            Button(chosen.isEmpty ? "Прочитать все" : "Прочитать") {
                let ids = chosen
                if ids.isEmpty { model.markAllRead() }
                else {
                    let owner = model.myId
                    Task {
                        for id in ids where owner == model.myId {
                            await model.loadMessages(id)
                            if owner == model.myId { model.markRead(id) }
                        }
                    }
                }
                toggleEditing()
            }
            Spacer()
            Button("В архив") {
                for id in chosen { fstore.setArchived(id, true) }
                toggleEditing()
            }.disabled(chosen.isEmpty)
            Spacer()
            Button("Удалить",role: .destructive) {
                if chosen.count == 1, let id = chosen.first {
                    deleting = model.chat(id); toggleEditing()
                } else { deleteBatch = true }
            }.disabled(chosen.isEmpty)
        }
        .font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
        .padding(.horizontal,18).frame(height:54)
        .lumoGlass(Capsule()).padding(.horizontal,10).padding(.bottom,5)
        .confirmationDialog("Удалить выбранные чаты у себя и выйти из выбранных групп и каналов?", isPresented: $deleteBatch, titleVisibility: .visible) {
            Button("Удалить у меня",role: .destructive) {
                let ids = chosen, owner = model.myId
                toggleEditing()
                Task {
                    for id in ids where owner == model.myId {
                        guard let c = model.chat(id) else { continue }
                        if !c.isPrivate && c.role == "owner" {
                            model.say("Для выхода из своего чата передайте права владельца")
                            continue
                        }
                        await model.deleteChat(id,everyone:false)
                    }
                }
            }
            Button("Отмена",role:.cancel) {}
        }
    }

    private func selectionRow(_ c: ChatItem) -> some View {
        Button {
            withAnimation(.easeOut(duration:0.14)) {
                if !chosen.insert(c.id).inserted { chosen.remove(c.id) }
            }
        } label: {
            HStack(spacing:4) {
                Image(systemName:chosen.contains(c.id) ? "checkmark.circle.fill" : "circle")
                    .font(.system(size:23)).foregroundColor(chosen.contains(c.id) ? Theme.a1 : Theme.muted.opacity(0.45))
                    .frame(width:32)
                ChatRow(chat:c).allowsHitTesting(false)
            }.contentShape(Rectangle())
        }.buttonStyle(RowButtonStyle())
    }

    @State private var deleting: ChatItem?
    @State private var swipeOpen: String?
    /// идёт свайп между папками — нажатие на строку не открывает чат
    @State private var folderSwiping = false
    @ObservedObject private var marks = UnreadMarks.shared
    @State private var storyStart: String?
    @State private var addStory = false
    @State private var showNet = false
    @State private var showEmoji = false
    @State private var storiesOpen = false
    @State private var spread: CGFloat = 0
    @State private var counts: [String:Int] = [:]
    @State private var recents: [String] = []
    @State private var category = "Чаты"
    private var historyKey: String { "search.history." + (model.myId ?? "") }
    @State private var searchOffset: CGFloat = 0
    @State private var archiveMode: String?
    @Environment(\.accessibilityReduceMotion) private var reduceDropMotion
    @Namespace private var foldNS
    @Namespace private var searchCategorySpace
    /// поиск уезжает, когда листаешь список вниз, и возвращается, когда тянешь к началу
    // 48 pt field + two 10 pt margins, leaving a 6 pt gap above the folders.
    private let searchTravel: CGFloat = 62
    private var searchRemaining: CGFloat {
        model.chatSearchActive || storiesOpen ? searchTravel : searchTravel - searchOffset
    }
    @FocusState private var searchFocused: Bool
    /// iPad: список слева, чат справа (без собственной навигации)
    var sidebar = false

    private var filtered: [ChatItem] {
        if let id = customFolder, let f = fstore.folders.first(where: { $0.id == id }) {
            return model.chats.filter { f.chats.contains($0.id) }
        }
        let base = model.chats.filter { !fstore.archived.contains($0.id) }
        switch folder {
        case .all: return base
        case .privateChats: return base.filter { ($0.isPrivate || $0.isSystemLumo) && fstore.includes($0.id,in: folder) }
        case .groups: return base.filter { $0.type == "group" && fstore.includes($0.id,in: folder) }
        case .channels: return base.filter { $0.isChannel && fstore.includes($0.id,in: folder) }
        }
    }
    private var archivedChats: [ChatItem] { model.chats.filter { fstore.archived.contains($0.id) } }

    /// число непрочитанных чатов в папке и есть ли среди них не заглушённые (тогда значок синий, иначе серый)
    private func count(_ f: ChatFolder) -> (Int, Bool) {
        let u = model.chats.filter { $0.unread > 0 && fstore.includes($0.id,in: f) }
        let l: [ChatItem]
        switch f {
        case .all: return (0, false)
        case .privateChats: l = u.filter { $0.isPrivate || $0.isSystemLumo }
        case .groups: l = u.filter { $0.type == "group" }
        case .channels: l = u.filter { $0.isChannel }
        }
        return (l.count, l.contains { !$0.muted })
    }

    var body: some View {
        if sidebar {
            listContent.safeAreaInset(edge:.top,spacing:0){LiveLocationBanner()}
        } else {
            NavigationStack(path: $model.path) {
                listContent.safeAreaInset(edge:.top,spacing:0){LiveLocationBanner()}
                    .toolbar(.hidden, for: .navigationBar)
                    .background(SwipeBackInstaller().frame(width: 0, height: 0))
                    .navigationDestination(for: String.self) { id in ChatView(chatId: id).id(id) }
            }
        }
    }

    @ViewBuilder private func chatLink(_ c: ChatItem) -> some View {
        if sidebar {
            Button { model.path = [c.id] } label: { ChatRow(chat: c) }
                .background(model.path.last == c.id ? Theme.a1.opacity(0.22) : Color.clear, in: RoundedRectangle(cornerRadius: 16))
        } else {
            Button { guard !folderSwiping, swipeOpen == nil else { return }; model.path.append(c.id) } label: { ChatRow(chat: c) }
        }
    }

    private var listContent: some View {
            VStack(spacing: 0) {
                if let s = model.netStatus {
                    HStack(spacing: 8) {
                        ProgressView().scaleEffect(0.8)
                        Text(s).font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text)
                    }
                    .frame(maxWidth: .infinity).frame(height: 30)
                    .padding(.top, 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
                if !model.chatSearchActive {
                    SeasonalHeader()
                    header.padding(.horizontal, 14).padding(.top, 6)
                    if spread > 0 && rcfg.on("stories") {
                        StoriesBar(open: { storyStart = $0 }, add: { addStory = true }, menu: { archiveMode = $0 })
                            .frame(height: 112)
                            .scaleEffect(x: reduceDropMotion ? 1 : 0.88 + spread * 0.12, y: reduceDropMotion ? 1 : 0.66 + spread * 0.34, anchor: .top)
                            .opacity(spread)
                            .frame(height: 112 * spread, alignment: .top)
                            .clipped()
                            .allowsHitTesting(storiesOpen)
                    }
                    MiniPlayerBar()
                    BirthdayBar().padding(.horizontal, 14).padding(.top, 8)
                }
                if model.chatSearchActive { VoicePlaybackBar() }
                HStack {
                    if model.chatSearchActive {
                        SearchField(placeholder: "Поиск сообщений и людей", text: $query, focused: $searchFocused, showClear: false)
                            .onAppear { if model.chatSearchActive { searchFocused = true } }
                        Button(action:endSearch) {
                            Image(systemName:"xmark").font(.headline).frame(width:48,height:48)
                                .contentShape(Rectangle()).lumoGlass(Circle(),interactive:true)
                        }.buttonStyle(.plain).fixedSize().layoutPriority(2).accessibilityLabel("Закрыть поиск")
                    } else {
                        // Only an explicit tap may enter search. A late focus change from
                        // the dismissing keyboard must never hide the dock again.
                        Button { model.chatSearchActive = true } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass").foregroundColor(Theme.muted)
                                Text(Lang.tr("Поиск сообщений и людей")).foregroundColor(.secondary).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 48)
                            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Поиск сообщений и людей")
                    }
                }.padding(.horizontal, 14).padding(.vertical, 10)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(Double(min(1, searchRemaining / 44)))
                .frame(height: 6 + searchRemaining, alignment: .bottom)
                .clipped()
                .contentShape(Rectangle())
                .zIndex(model.chatSearchActive ? 5 : 0)
                .allowsHitTesting(model.chatSearchActive || searchRemaining >= 34)
                .accessibilityHidden(searchRemaining < 34)
                if model.chatSearchActive {
                    searchList.safeAreaInset(edge: .bottom) { categories }
                } else {
                    AnnounceCard()
                    folders
                    // Cancel the changing header height outside the scroll view.
                    // The matching spacer inside it scrolls away with the first row.
                    GeometryReader { viewport in
                        chatList(bottomInset: viewport.safeAreaInsets.bottom)
                            .padding(.top, -searchRemaining)
                            .frame(width: viewport.size.width,
                                   height: viewport.size.height + viewport.safeAreaInsets.bottom,
                                   alignment: .top)
                            .clipped()
                            .contentShape(Rectangle())
                    }
                }
            }
            .onChange(of: model.path) { path in
                if !path.isEmpty && model.chatSearchActive { endSearch() }
            }
            .onChange(of: model.myId) { _ in endSearch(); counts = [:]; recents = [] }
            .task(id: model.chatSearchActive) {
                guard model.chatSearchActive, let id = model.myId else { return }
                recents = UserDefaults.standard.stringArray(forKey: historyKey) ?? []
                let key = "frequency." + id
                counts = UserDefaults.standard.dictionary(forKey: key) as? [String:Int] ?? [:]
                if let rows = try? await API.shared.select("lm_messages", ["select":"chat_id", "sender_id":"eq." + id,
                    "order":"id.desc", "limit":"1000"]), model.myId == id, !Task.isCancelled {
                    counts = rows.reduce(into: [String:Int]()) { result, row in
                        if let chat = row.str("chat_id") { result[chat, default: 0] += 1 }
                    }
                    UserDefaults.standard.set(counts, forKey: key)
                }
            }
            .animation(.easeOut(duration: 0.17), value: model.chatSearchActive)
            .animation(.easeInOut(duration: 0.25), value: model.netStatus)
            .animation(.spring(response: 0.4, dampingFraction: 0.82), value: storiesOpen)
            .background(alignment: .top) { if vice.on { ViceSky().ignoresSafeArea(edges: .top) } }
            .background(Theme.bg.ignoresSafeArea())
            .onChange(of: query) { q in runSearch(q) }
            .overlay(alignment: .bottom) {
                if editingList { selectionBar.transition(.move(edge:.bottom).combined(with:.opacity)) }
            }
            .onDisappear { model.chatListEditing = false; chosen.removeAll() }
            .onChange(of: model.chatSearchActive) { active in if active && editingList { toggleEditing() } }
            .onAppear { fstore.use(model.myId) }
            .task(id: model.myId) { if model.myId != nil, rcfg.on("stories") { await model.loadStories() } }
            .onChange(of: rcfg.on("stories")) { enabled in
                if enabled { Task { await model.loadStories() } } else { setStories(false) }
            }
            .onChange(of: model.myId) { fstore.use($0) }
            .sheet(isPresented: $showNew) { NewChatView().environmentObject(model) }
            .fullScreenCover(item: Binding(get: { storyStart.map { IdentifiedString(value: $0) } }, set: { storyStart = $0?.value })) { s in
                StoryViewer(startUser: s.value).environmentObject(model)
            }
            .fullScreenCover(isPresented: $addStory) { AddStoryView().environmentObject(model) }
            .sheet(item: Binding(get: { archiveMode.map { IdentifiedString(value: $0) } }, set: { archiveMode = $0?.value })) { m in
                StoryArchiveView(postsOnly: m.value == "posts").environmentObject(model)
            }
    }

    /// Шапка как в Telegram: «Изм.», истории + «Чаты», кнопки справа и синяя «Новый чат»
    private var header: some View {
        HStack(spacing: 8) {
            Button { toggleEditing() } label: {
                Text(editingList ? "Готово" : "Изм.").font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(width: 58, height: 40)
                    .lumoGlass(Capsule(), interactive: true)
            }
            .buttonStyle(.plain)
            HStack(spacing: 5) {
                if rcfg.on("stories"), !storiesOpen { storyStack }
                if vice.on {
                    Text("ЧАТЫ").viceTitle(24).lineLimit(1).minimumScaleFactor(0.75)
                    ViceStars(n: min(5, model.chats.filter { $0.unread > 0 && !$0.muted }.count))
                } else {
                    Button { if rcfg.on("stories") { setStories(!storiesOpen) } } label: {
                        HStack(spacing: 3) {
                            Text("Чаты").font(.system(size: 23, weight: .bold)).lineLimit(1).minimumScaleFactor(0.75)
                            if rcfg.on("stories") { Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).rotationEffect(.degrees(storiesOpen ? 180 : 0)) }
                        }.foregroundColor(Theme.text)
                    }.buttonStyle(.plain).accessibilityLabel(storiesOpen ? "Свернуть истории" : "Раскрыть истории")
                }
                if model.me?.premium == true {
                    // эмодзи-статус рядом с «Чаты»; нажатие — выбрать другой
                    Button { showEmoji = true } label: {
                        if let e = model.me?.emojiStatus, !e.isEmpty { StatusEmojiView(s: e, size: 20) }
                        else { Image(systemName: "star.fill").font(.system(size: 15, weight: .bold)).foregroundColor(Theme.a1) }
                    }
                    .buttonStyle(BouncyButtonStyle(drop: true, glass: true))
                }
            }
            .frame(maxWidth: .infinity)
            if !editingList {
            HStack(spacing: 0) {
                Button { showNet = true } label: {
                    Image(systemName: Net.mode == .direct ? "checkmark.shield" : "bolt.shield")
                        .font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text).frame(width: 44, height: 44).contentShape(Rectangle())
                }
                if rcfg.on("stories") {
                    Button { setStories(!storiesOpen) } label: {
                        Image(systemName: storiesOpen ? "chevron.up" : "plus.circle.dashed")
                            .font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.text).frame(width: 36, height: 44).contentShape(Rectangle())
                    }.accessibilityLabel("Мои истории и истории контактов")
                }
            }
            .buttonStyle(BouncyButtonStyle(drop: true))
            .lumoGlass(Capsule())
            .overlay(Capsule().stroke(Color.primary.opacity(0.13), lineWidth: 0.6).allowsHitTesting(false))
            Button { showNew = true } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Theme.a1))
            }
            .buttonStyle(BouncyButtonStyle(drop: true, glass: true))
            } else if !chosen.isEmpty { Text(String(chosen.count)).font(.headline).foregroundColor(Theme.a1) }
        }
        .frame(maxWidth: .infinity)
        .sheet(isPresented: $showEmoji) { EmojiStatusSheet().environmentObject(model) }
        .alert("Соединение", isPresented: $showNet) {
            Button("Проверить заново") { Task { await Net.pick(force: true); await model.loadChats() } }
            Button("Закрыть", role: .cancel) {}
        } message: {
            Text(Net.mode == .direct ? "Прямое подключение к серверу Lumo." : (Net.mode == .proxy ? "Подключение через зеркало Lumo — прямой путь сейчас недоступен." : "Подключение через защищённый узел — прямой путь сейчас режется."))
        }
    }

    /// Миниатюрные статусы всегда доступны, даже если ни у кого нет опубликованных историй.
    private var storyStack: some View {
        let others = model.stories.filter { $0.userId != model.myId }.sorted { $0.unseen && !$1.unseen }
        return Button { setStories(true) } label: {
            HStack(spacing: -10) {
                ZStack(alignment: .bottomTrailing) {
                    AvatarView(name: model.me?.name ?? "", url: model.me?.avatarURL, color: model.me?.color ?? 0, size: 24).padding(2)
                        .overlay(Circle().strokeBorder(Theme.a1, lineWidth: 1.5))
                    Image(systemName: "plus").font(.system(size: 7, weight: .heavy)).foregroundColor(.white)
                        .frame(width: 12, height: 12).background(Circle().fill(Theme.a1))
                }.background(Circle().fill(Theme.bg)).zIndex(3)
                ForEach(Array(others.prefix(2).enumerated()), id: \.offset) { i, g in
                    AvatarView(name: g.name, url: g.avatarURL, color: g.color, size: 24)
                        .padding(2).overlay(StoryRing(unseen: g.unseen, mine: false))
                        .background(Circle().fill(Theme.bg)).zIndex(Double(2-i))
                }
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel("Истории, включая мои истории")
    }

    private func setStories(_ open: Bool) {
        guard !open || rcfg.on("stories") else { return }
        withAnimation(reduceDropMotion ? nil : .spring(response: 0.36, dampingFraction: 0.86)) {
            storiesOpen = open; spread = open ? 1 : 0
            if open { searchOffset = 0 }
        }
        if open { Task { await model.loadStories() } }
    }

    private var orderedChats: [ChatItem] {
        let items = filtered
        return items.filter { $0.pinned } + items.filter { !$0.pinned }
    }

    private var folders: some View {
        VStack(spacing: 0) {
        Group {
            if fstore.folders.isEmpty {
                HStack(spacing: 2) { builtinChips; if !editingList { addFolderChip } }
                    .padding(4)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        builtinChips
                        ForEach(fstore.folders) { f in
                            Button {
                                withAnimation(reduceDropMotion ? nil : .interactiveSpring(response: 0.27, dampingFraction: 0.77)) { customFolder = f.id }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: f.icon).font(.system(size: 13, weight: .semibold))
                                    Text(f.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                                    let n = model.chats.filter { f.chats.contains($0.id) && $0.unread > 0 }.count
                                    if n > 0 {
                                        Text("\(n)").font(.system(size: 11.5, weight: .bold)).foregroundColor(.white)
                                            .padding(.horizontal, 6).frame(minWidth: 20, minHeight: 20)
                                            .background(Capsule().fill(Theme.a1))
                                    }
                                }
                                .padding(.horizontal, 14).frame(height: 38)
                                .foregroundColor(Theme.text)
                                .background { if customFolder == f.id { DropPill(tint: Theme.a1.opacity(0.13)).matchedGeometryEffect(id: "fold", in: foldNS) } }
                                .contentShape(Capsule())
                            }
                            .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                            .contextMenu {
                                Button { editFolder = f } label: { Label("Изменить папку", systemImage: "pencil") }
                                Button { manageFolders = true } label: { Label("Изменить порядок", systemImage: "arrow.left.arrow.right") }
                                Button(role: .destructive) { if customFolder == f.id { customFolder = nil }; fstore.delete(f.id) } label: { Label("Удалить папку", systemImage: "trash") }
                            }
                        }
                        addFolderChip
                    }
                    .padding(4)
                }
            }
        }
        VoicePlaybackBar(inFolders: true)
        }
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.line, lineWidth: 0.6).allowsHitTesting(false))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
        .sheet(isPresented: $newFolder) {
            FolderEditor(folder: .init(id: UUID().uuidString, name: "", icon: "folder.fill", chats: []), isNew: true, onSaved: { id in withAnimation(.spring(response: 0.3,dampingFraction: 0.8)) { customFolder = id } }).environmentObject(model)
        }
        .sheet(item: $editFolder) { f in FolderEditor(folder: f, isNew: false).environmentObject(model) }
        .sheet(isPresented: $manageFolders) { FolderManagementView().environmentObject(model) }
        .onChange(of: fstore.hiddenBuiltins) { _ in if !fstore.visible(folder) { folder = .all } }
        .onChange(of: fstore.folders) { values in if let id = customFolder, !values.contains(where: { $0.id == id }) { customFolder = nil } }
    }

    private var addFolderChip: some View {
        Button { newFolder = true } label: {
            Image(systemName: "plus").font(.system(size: 15, weight: .bold)).foregroundColor(Theme.muted)
                .frame(width: 38, height: 38).contentShape(Circle())
        }
        .buttonStyle(BouncyButtonStyle())
        .contextMenu { Button { manageFolders = true } label: { Label("Управление папками", systemImage: "folder") } }
        .accessibilityLabel("Новая папка")
    }

    @ViewBuilder private var builtinChips: some View {
        ForEach(ChatFolder.allCases.filter { fstore.visible($0) }, id: \.self) { f in
            Button {
                withAnimation(reduceDropMotion ? nil : .interactiveSpring(response: 0.27, dampingFraction: 0.77)) { folder = f; customFolder = nil }
            } label: {
                HStack(spacing: 6) {
                    Text(f.title).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                    let (n, loud) = count(f)
                    if editingList && f != .all {
                        Image(systemName:"xmark").font(.caption.bold()).onTapGesture {
                            fstore.setVisible(f,false)
                        }
                    } else if n > 0 {
                        Text(n > 999 ? "999+" : "\(n)").font(.system(size: 11.5, weight: .bold)).foregroundColor(.white)
                            .padding(.horizontal, 6).frame(minWidth: 20, minHeight: 20)
                            .background(Capsule().fill(loud ? Theme.a1 : Color(hex: 0xa3a6b8)))
                    }
                }
                .frame(maxWidth: fstore.folders.isEmpty ? .infinity : nil).frame(height: 38)
                .padding(.horizontal, fstore.folders.isEmpty ? 0 : 14)
                .foregroundColor(vice.on ? (folder == f && customFolder == nil ? Vice.night : .white) : Theme.text)
                .background {
                    if folder == f && customFolder == nil {
                        if vice.on {
                            // временная тема: выбранная папка — жёлтая плашка с тенью
                            RoundedRectangle(cornerRadius: 10).fill(Vice.sun)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0x0c0620)).offset(x: 2, y: 2))
                                .rotationEffect(.degrees(-2)).padding(.horizontal, 4)
                                .matchedGeometryEffect(id: "fold", in: foldNS)
                        } else {
                            DropPill(tint: Theme.a1.opacity(0.13)).matchedGeometryEffect(id: "fold", in: foldNS)
                        }
                    }
                }
                .contentShape(Capsule())
            }
            .buttonStyle(BouncyButtonStyle(drop: true))
        }
    }

    /// строка «Архив» над списком
    private var archiveRow: some View {
        Button { showArchive = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "archivebox.fill").font(.system(size: 22, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 54, height: 54).background(Circle().fill(Color(hex: 0x8e93a6)))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Архив").font(.system(size: 16.5, weight: .bold)).foregroundColor(Theme.text)
                    Text(archivedChats.prefix(4).map { $0.displayName }.joined(separator: ", ")).font(.system(size: 14.5)).foregroundColor(Theme.muted).lineLimit(1)
                }
                Spacer()
                let n = archivedChats.reduce(0) { $0 + ($1.muted ? 0 : $1.unread) }
                if n > 0 {
                    Text("\(n)").font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                        .padding(.horizontal, 7).frame(minWidth: 22, minHeight: 22).background(Capsule().fill(Color(hex: 0xa3a6b8)))
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
        .sheet(isPresented: $showArchive) { ArchiveView().environmentObject(model) }
    }

    private func chatList(bottomInset: CGFloat) -> some View {
        ScrollViewReader { proxy in
        ScrollView {
            Color.clear.frame(height: searchTravel).id("chatsTop")
                .background(StoryPanObserver(enabled: rcfg.on("stories"), open: storiesOpen,
                    onPull: { spread = $0 }, onCommit: setStories))
                .background(GeometryReader { g in
                    Color.clear.preference(key: ChatSearchOffsetKey.self,
                        value: min(searchTravel, max(0, -g.frame(in: .named("clist")).minY)))
                })
            LazyVStack(spacing: 0) {
                if folder == .all { RemindersBar() }
                if folder == .all, customFolder == nil, !archivedChats.isEmpty { archiveRow }
                if !model.chatsLoaded {
                    ForEach(0..<8, id: \.self) { i in SkeletonChatRow(delay: Double(i) * 0.08) }
                } else if filtered.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bubble.left.and.bubble.right").font(.system(size: 44)).foregroundColor(Theme.muted)
                        Text(folder == .all ? "Пока нет чатов" : "Здесь пока пусто").font(.headline)
                        if folder == .all {
                            Text("Найдите человека по имени или @юзернейму в поиске сверху").foregroundColor(Theme.muted)
                                .multilineTextAlignment(.center).padding(.horizontal, 40)
                        }
                    }
                    .padding(.top, 60)
                } else {
                    ForEach(orderedChats) { c in
                        if editingList { selectionRow(c) } else {
                        SwipeChatRow(id: c.id, openId: $swipeOpen, leading: leadingSwipes(c), trailing: trailingSwipes(c)) {
                            Button { choose(c) } label: { ChatRow(chat: c) }.buttonStyle(RowButtonStyle())
                        }
                            .simultaneousGesture(LongPressGesture(minimumDuration: 0.27).onEnded { _ in
                                guard !folderSwiping, swipeOpen == nil else { return }
                                model.showPeek(c.id, folder: customFolder.map { "custom:" + $0 } ?? folder.rawValue)
                            })
                        }
                    }
                }
                // 62 pt dock, 8 pt internal padding, 4 pt outer margin and 12 pt clearance.
                Color.clear.frame(height: bottomInset + 86)
            }
            .padding(.horizontal, 8)
        }
        .coordinateSpace(name: "clist")

        .onPreferenceChange(ChatSearchOffsetKey.self) { offset in
            guard searchOffset != offset else { return }
            // The scroll physics already supply the animation, including deceleration.
            withTransaction(Transaction(animation: nil)) { searchOffset = offset }
        }
        // свайп из середины экрана — соседняя папка (от края — кнопки строки)
        .simultaneousGesture(
            DragGesture(minimumDistance: 12, coordinateSpace: .global)
                .onChanged { g in
                    if !folderSwiping, !SwipeEdge.isEdge(g.startLocation.x),
                       abs(g.translation.width) > 12, abs(g.translation.width) > abs(g.translation.height) * 1.2 { folderSwiping = true }
                }
                .onEnded { g in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { folderSwiping = false }
                    guard !SwipeEdge.isEdge(g.startLocation.x), swipeOpen == nil,
                          abs(g.translation.width) > 70, abs(g.translation.width) > abs(g.translation.height) * 1.6 else { return }
                    let all = ChatFolder.allCases.filter { fstore.visible($0) }
                    guard let i = all.firstIndex(of: folder) else { return }
                    let j = g.translation.width < 0 ? i + 1 : i - 1
                    guard all.indices.contains(j) else { return }
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { folder = all[j]; customFolder = nil }
                }
        )
        // нажали «Чаты» на панели — наверх списка
        .onReceive(NotificationCenter.default.publisher(for: .lumoChatsTop)) { _ in
            withAnimation(Motion.snappy) { proxy.scrollTo("chatsTop", anchor: .top) }
        }
        }
        .chatDeletion($deleting)
    }

    /// свайп вправо: «Не прочитан» (крайняя, синяя) и «Закрепить» (зелёная)
    private func leadingSwipes(_ c: ChatItem) -> [SwipeAction] {
        let unread = c.unread > 0 || marks.has(c.id)
        return [
            SwipeAction(icon: unread ? "checkmark.message.fill" : "message.badge.filled.fill", title: unread ? "Прочитан" : "Не прочитан", color: Color(hex: 0x0A84FF)) {
                if c.unread > 0 { Task { await model.loadMessages(c.id); model.markRead(c.id) } }
                marks.set(c.id, !unread)
            },
            SwipeAction(icon: c.pinned ? "pin.slash.fill" : "pin.fill", title: c.pinned ? "Открепить" : "Закрепить", color: Color(hex: 0x34C759)) {
                Task { await model.setPinned(c.id, !c.pinned) }
            },
        ]
    }

    /// свайп влево: «Убрать звук» (оранжевая) и «Удалить» (крайняя, красная)
    private func trailingSwipes(_ c: ChatItem) -> [SwipeAction] {
        [
            SwipeAction(icon: c.muted ? "speaker.wave.2.fill" : "speaker.slash.fill", title: c.muted ? "Вкл. звук" : "Убрать звук", color: Color(hex: 0xFF9F0A)) {
                Task { await model.setMuted(c.id, !c.muted) }
            },
            SwipeAction(icon: fstore.archived.contains(c.id) ? "tray.and.arrow.up.fill" : "archivebox.fill",
                        title: fstore.archived.contains(c.id) ? "Вернуть" : "В архив", color: Color(hex: 0x8e93a6)) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { fstore.setArchived(c.id, !fstore.archived.contains(c.id)) }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            },
        ] + (c.isSystemLumo ? [] : [SwipeAction(icon: "trash.fill", title: "Удалить", color: Color(hex: 0xFF3B30)) { deleting = c }])
    }

    private func endSearch() {
        guard model.chatSearchActive else { return }
        searchFocused = false
        searchOffset = 0
        model.chatSearchActive = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to:nil, from:nil, for:nil)
        query = ""
        category = "Чаты"
    }

    private func rememberResult(_ id: String) {
        recents = Array(([id] + recents.filter { $0 != id }).prefix(40))
        UserDefaults.standard.set(recents, forKey: historyKey)
    }

    private func choose(_ chat: ChatItem) {
        guard model.peekRequest == nil else { return }
        rememberResult(chat.id)
        endSearch()
        model.open(chat.id)
    }

    private var categories: some View {
        HStack(spacing: 0) {
            ForEach(["Чаты", "Каналы", "Приложения", "Посты"], id: \.self) { item in
                Button { category = item } label: {
                    Text(item).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 9).frame(height: 40)
                        .background { if category == item { Color.clear.lumoGlass(Capsule(), tint: Theme.a1.opacity(0.17)).matchedGeometryEffect(id: "searchCategory", in: searchCategorySpace) } }
                }.foregroundColor(Theme.text)
            }
        }.padding(4).lumoGlass(Capsule()).padding(.bottom, 6)
            .animation(reduceDropMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: category)
    }

    private func matches(_ c: ChatItem) -> Bool {
        switch category {
        case "Каналы": return c.isChannel
        case "Приложения": return c.peerBot
        case "Посты": return c.isChannel && c.lastBody != nil
        default: return true
        }
    }

    private var suggested: some View {
        let people = model.chats.filter { $0.isPrivate && !$0.peerBot && $0.peerId != model.myId && ($0.lastId != nil || counts[$0.id] != nil) }
            .sorted { counts[$0.id, default: 0] > counts[$1.id, default: 0] }
        let history = recents.compactMap { id in model.chats.first { $0.id == id || $0.peerId == id } }
        return VStack(spacing: 0) {
            if category == "Чаты" && !people.isEmpty {
                SectionTitle(text: "Частые контакты")
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 4) {
                        ForEach(Array(people.prefix(20))) { chat in
                            Button { choose(chat) } label: {
                                VStack {
                                    AvatarView(name: chat.displayName, url: chat.displayAvatar, color: chat.displayColor, size: 60)
                                    Text(chat.displayName).font(.caption).lineLimit(1).foregroundColor(Theme.text)
                                }.frame(width: 76)
                            }
                        }
                    }
                }.frame(height: 94)
            }
            if category == "Чаты" {
                HStack {
                    Text("НЕДАВНИЕ")
                    Spacer()
                    Button("Очистить") { recents = []; UserDefaults.standard.removeObject(forKey: historyKey) }
                }.font(.subheadline).foregroundColor(Theme.muted).padding(10)
            }
            ForEach(category == "Чаты" ? history : model.chats.filter(matches)) { chat in
                Button { choose(chat) } label: {
                    HStack(spacing: 12) {
                        AvatarView(name: chat.displayName, url: chat.displayAvatar, color: chat.displayColor, size: 42,
                                   icon: chat.isPrivate && chat.peerId == model.myId ? "bookmark.fill" : nil)
                            .onTapGesture{model.openInfoFor=chat.id;choose(chat)}
                        VStack(alignment: .leading) {
                            Text(chat.isPrivate && chat.peerId == model.myId ? "Избранное" : chat.displayName).foregroundColor(Theme.text).lineLimit(1)
                            Text(category == "Посты" ? chat.lastBody ?? "" : chat.isPrivate ? model.lastSeenText(chat.peerId, fallback: chat.peerLastSeen) : "\(chat.membersCount) уч.")
                                .foregroundColor(Theme.muted).font(.footnote).lineLimit(1)
                        }
                        Spacer()
                    }.padding(.horizontal, 8).padding(.vertical, 5).contentShape(Rectangle())
                }.buttonStyle(RowButtonStyle())
                Divider().padding(.leading, 62)
            }
        }
    }

    private var searchList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                let q = query.lowercased().replacingOccurrences(of: "@", with: "")
                if q.isEmpty { suggested } else {
                let local = model.chats.filter { c in
                    matches(c) && (category == "Посты" ? (c.lastBody ?? "").lowercased().contains(q) :
                        c.displayName.lowercased().contains(q) || (c.peerUsername ?? "").contains(q))
                }
                if !local.isEmpty {
                    SectionTitle(text: "Чаты")
                    ForEach(local) { c in
                        Button { choose(c) } label: { ChatRow(chat: c) }.buttonStyle(RowButtonStyle())
                    }
                }
                let global = results.filter { r in (category == "Чаты" || (category == "Каналы" && r.kind == "channel")) && !local.contains { $0.id == r.id || $0.peerId == r.id } }
                if !global.isEmpty {
                    SectionTitle(text: "Глобальный поиск")
                    ForEach(global) { r in
                        Button { openResult(r) } label: {
                            HStack(spacing: 12) {
                                AvatarView(name: r.name, url: r.avatarURL, color: r.color, size: 50, online: model.isOnline(r.id),
                                           icon: r.kind == "channel" ? "megaphone.fill" : r.kind == "group" ? "person.2.fill" : nil)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                                    Text(r.kind == "user" ? "@" + (r.username ?? "") : (r.kind == "channel" ? "Канал" : "Группа") + " · " + (r.extra ?? "0") + " уч.")
                                        .font(.subheadline).foregroundColor(Theme.muted)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 10).padding(.vertical, 8)
                        }
                        .buttonStyle(RowButtonStyle())
                    }
                }
                if searching && results.isEmpty && local.isEmpty {
                    HStack { Spacer(); ProgressView(); Spacer() }.padding(30)
                } else if !searching && local.isEmpty && global.isEmpty {
                    Text("Ничего не найдено").foregroundColor(Theme.muted).frame(maxWidth: .infinity).padding(30)
                }
                }
                Color.clear.frame(height: 100)
            }
            .padding(.horizontal, 8)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func openResult(_ r: SearchResult) {
        rememberResult(r.id)
        endSearch()
        Task {
            if r.kind == "user" { await model.openProfile(r.id) }
            else if model.chat(r.id) != nil { model.open(r.id) }
            else { await model.join(r.id) }
        }
    }

    private func runSearch(_ q: String) {
        let t = q.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "")
        guard !t.isEmpty else { results = []; searching = false; return }
        searching = true
        Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard t == query.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "") else { return }
            let r = await model.search(t)
            if t == query.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "") {
                results = r.filter { $0.id != model.myId }
                searching = false
            }
        }
    }
}

struct IdentifiedString: Identifiable {
    var id: String { value }
    let value: String
}

/// Подсветка строки при нажатии (как hover на сайте)
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.interactiveSpring(response: 0.18, dampingFraction: 0.78), value: configuration.isPressed)
            .background(RoundedRectangle(cornerRadius: 16).fill(configuration.isPressed ? Theme.hover : Color.clear))
    }
}

struct ChatRow: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var marks = UnreadMarks.shared
    let chat: ChatItem

    var body: some View {
        HStack(spacing: 12) {
            if chat.isSystemLumo { LumoSystemAvatar(size: 54) } else { AvatarView(name: chat.displayName, url: chat.displayAvatar, color: chat.displayColor, size: 54,
                       online: chat.isPrivate && chat.peerId != model.myId && model.isOnline(chat.peerId),
                       icon: chat.isSystemLumo ? "shield.checkered" : (chat.isPrivate && chat.peerId == model.myId ? "bookmark.fill" : nil),
                       storyUid: chat.isPrivate && chat.peerId != model.myId ? chat.peerId : nil)
                .onTapGesture {
                    guard !model.chatListEditing else{return}
                    if chat.peerId==model.myId && chat.isPrivate {model.tab = .settings}
                    else {model.openInfoFor=chat.id;model.open(chat.id)}
                } }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    if chat.isChannel && !chat.isSystemLumo { Image(systemName: "megaphone.fill").font(.caption).foregroundColor(Theme.muted) }
                    else if chat.type == "group" { Image(systemName: "person.2.fill").font(.caption).foregroundColor(Theme.muted) }
                    Text(chat.isPrivate && chat.peerId == model.myId ? "Избранное" : chat.displayName)
                        .font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text).lineLimit(1)
                    if chat.isPrivate && chat.peerId != model.myId { NameBadges(bot: chat.peerBot, premium: chat.peerPremium, emoji: chat.peerId.flatMap { model.profiles[$0]?.emojiStatus }, verified: chat.peerVerified || (chat.peerId.flatMap { model.profiles[$0]?.verified } ?? false)); StreakBadge(chatId: chat.id) }
                    else if !chat.isPrivate && chat.peerVerified { NameBadges(bot: false, premium: false, verified: true, kind: chat.isChannel ? "канал" : "группа") }
                    if chat.muted { Image(systemName: "speaker.slash.fill").font(.caption2).foregroundColor(Theme.muted) }
                    Spacer(minLength: 4)
                    if chat.lastSender == model.myId, chat.lastId != nil, chat.lastKind != "system" {
                        let read = (chat.othersReadAt ?? .distantPast) >= (chat.lastAt ?? .distantFuture)
                        HStack(spacing: -5) {
                            Image(systemName: "checkmark")
                            if read { Image(systemName: "checkmark").transition(.scale.combined(with: .opacity)) }
                        }
                        .font(.caption2.weight(.semibold)).foregroundColor(Theme.a2)
                        .animation(.easeInOut(duration: 0.18), value: read)
                    }
                    Text(Fmt.time(chat.lastAt)).font(.system(size: 12.5)).foregroundColor(Theme.muted)
                }
                HStack(alignment: .top) {
                    if let t = model.typingText(chat.id) {
                        Text(t).font(.system(size: 14.5, weight: .semibold)).foregroundColor(Theme.a2).lineLimit(1)
                            .id(t).transition(.statusSwap)
                    } else if model.openChatId != chat.id, let d = model.draft(chat.id) {
                        (Text("Черновик: ").foregroundColor(Theme.danger).fontWeight(.semibold)
                         + Text(d.replacingOccurrences(of: "\n", with: " ")).foregroundColor(Theme.muted))
                            .font(.system(size: 14.5)).lineLimit(2)
                    } else if let ur = model.unseenReact[chat.id], ur.at >= (chat.lastAt ?? .distantPast) {
                        // свежая реакция на моё сообщение, которую ещё не смотрели
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Image(systemName: "arrowshape.turn.up.right.fill").font(.system(size: 13, weight: .semibold))
                            Text(ur.shown.map { "Реакция \($0) на Ваше сообщение" } ?? "Реакция на Ваше сообщение")
                                .font(.system(size: 14.5)).lineLimit(2)
                        }
                        .foregroundColor(Theme.muted)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            if chat.lastId != nil, !chat.lastDeleted, let ic = Message.previewIcon(kind: chat.lastKind ?? "") {
                                Image(systemName: ic).font(.system(size: 13, weight: .semibold))
                            }
                            Text(chat.preview(myId: model.myId)).font(.system(size: 14.5)).lineLimit(2)
                        }
                        .foregroundColor(Theme.muted)
                    }
                    Spacer(minLength: 4)
                    if model.unseenReact[chat.id] != nil {
                        Image(systemName: "heart.fill").font(.system(size: 20, weight: .semibold))
                            .foregroundColor(chat.muted ? Color(hex: 0xa3a6c2) : Color(hex: 0xF0384F))
                            .frame(minHeight: 22)
                            .transition(.scale.combined(with: .opacity))
                    }
                    if chat.unread > 0 {
                        PopBadge(value: chat.unread) {
                            Text(chat.unread > 99 ? "99+" : "\(chat.unread)")
                                .font(.system(size: 12, weight: .heavy)).monospacedDigit()
                                .padding(.horizontal, 7).frame(minWidth: 22, minHeight: 22)
                                .background(Capsule().fill(chat.muted ? Color(hex: 0xa3a6c2) : Theme.a1))
                                .foregroundColor(.white)
                        }
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                    } else if marks.has(chat.id) {
                        Circle().fill(chat.muted ? Color(hex: 0xa3a6c2) : Theme.a1).frame(width: 22, height: 22)
                    }
                    if chat.pinned {
                        Image(systemName: "pin.fill").font(.system(size: 12, weight: .semibold)).foregroundColor(Theme.muted)
                            .accessibilityLabel("Закреплённый чат")
                    }
                }
                .animation(.easeInOut(duration: 0.28), value: model.typingText(chat.id))
                .animation(.spring(response: 0.34, dampingFraction: 0.6), value: chat.unread)
                .animation(.spring(response: 0.34, dampingFraction: 0.6), value: model.unseenReact[chat.id] != nil)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            // тонкая полоска между чатами, от текста до края (как в Telegram)
            Rectangle().fill(Color(UIColor.separator).opacity(0.55)).frame(height: 0.5).padding(.leading, 76)
        }
    }
}


/// Превью чата в меню по долгому нажатию: последние сообщения
struct ChatPreviewCard: View {
    @EnvironmentObject var model: AppModel
    let chat: ChatItem

    var body: some View {
        let msgs = Array((model.messages[chat.id] ?? []).filter { !$0.deleted && $0.kind != "system" }.suffix(7))
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                Text(chat.isPrivate && chat.peerId == model.myId ? "Избранное" : chat.displayName)
                    .font(.system(size: 16, weight: .bold)).lineLimit(1)
                Text(chat.isPrivate ? (chat.peerBot ? "бот" : model.lastSeenText(chat.peerId, fallback: chat.peerLastSeen)) : "\(chat.membersCount) уч.")
                    .font(.system(size: 12)).foregroundColor(Theme.muted)
            }
            .padding(.horizontal, 18).padding(.vertical, 6)
            .background(Theme.panel.opacity(0.9), in: Capsule())
            VStack(spacing: 5) {
                if msgs.isEmpty {
                    Text(chat.preview(myId: model.myId)).font(.system(size: 14)).foregroundColor(Theme.muted).padding(.top, 30)
                }
                ForEach(msgs) { m in
                    let mine = m.senderId == model.myId
                    HStack {
                        if mine { Spacer(minLength: 40) }
                        Text(String(Message.previewText(kind: m.kind, body: m.body).prefix(160)))
                            .font(.system(size: 15)).foregroundColor(mine ? .white : Theme.text).lineLimit(4)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(mine ? AnyShapeStyle(Theme.out) : AnyShapeStyle(Theme.panel), in: RoundedRectangle(cornerRadius: 18))
                        if !mine { Spacer(minLength: 40) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: 320, height: 420, alignment: .top)
        .background(Theme.bg)
        .task { await model.loadMessages(chat.id) }
    }
}


/// Закреплённый чат кружком: аватарка, число непрочитанных и короткое имя
struct PinnedChatBubble: View {
    @EnvironmentObject var model: AppModel
    let chat: ChatItem
    var body: some View {
        VStack(spacing: 5) {
            AvatarView(name: chat.displayName, url: chat.displayAvatar, color: chat.displayColor, size: 60,
                       online: chat.isPrivate && chat.peerId != model.myId && model.isOnline(chat.peerId),
                       icon: chat.isPrivate && chat.peerId == model.myId ? "bookmark.fill" : nil)
                .overlay(alignment: .topTrailing) {
                    if chat.unread > 0 {
                        Text(chat.unread > 99 ? "99+" : "\(chat.unread)")
                            .font(.system(size: 11.5, weight: .bold)).foregroundColor(.white)
                            .padding(.horizontal, 5).frame(minWidth: 21, minHeight: 21)
                            .background(Capsule().fill(chat.muted ? Color(hex: 0xa3a6b8) : Theme.a1))
                            .overlay(Capsule().stroke(Theme.bg, lineWidth: 2))
                            .offset(x: 4, y: -2)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            Text(chat.isPrivate && chat.peerId == model.myId ? "Избранное" : (chat.displayName.split(separator: " ").first.map(String.init) ?? chat.displayName))
                .font(.system(size: 12, weight: chat.unread > 0 ? .semibold : .regular))
                .foregroundColor(Theme.text).lineLimit(1)
                .frame(width: 68)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: chat.unread)
    }
}

/// Заготовка строки чата, пока список грузится: серые плашки с бегущим бликом
struct SkeletonChatRow: View {
    var delay: Double = 0
    @State private var on = false
    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(Theme.text.opacity(0.08)).frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 9) {
                Capsule().fill(Theme.text.opacity(0.08)).frame(width: 140, height: 12)
                Capsule().fill(Theme.text.opacity(0.06)).frame(maxWidth: 220).frame(height: 10)
            }
            Spacer()
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .opacity(on ? 0.45 : 1)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true).delay(delay)) { on = true }
        }
    }
}


/// A fresh touch at rest at the actual top is required; returning to the top
/// during an existing drag or deceleration must never arm the stories.
private struct StoryPanObserver: UIViewRepresentable {
    let enabled: Bool
    let open: Bool
    let onPull: (CGFloat) -> Void
    let onCommit: (Bool) -> Void

    final class Probe: UIView {
        var resolve: (() -> Void)?
        override func didMoveToSuperview() { super.didMoveToSuperview(); resolve?() }
        override func didMoveToWindow() { super.didMoveToWindow(); resolve?() }
        override func layoutSubviews() { super.layoutSubviews(); resolve?() }
    }

    final class Coordinator: NSObject {
        var parent: StoryPanObserver
        weak var scroll: UIScrollView?
        private var eligible = false
        private var startedOpen = false
        private var closed = false
        private var baseline: CGFloat = 0
        private var fraction: CGFloat = 0
        init(_ parent: StoryPanObserver) { self.parent = parent }
        func attach(_ view: UIView) {
            var v = view.superview
            while let current = v {
                if let sv = current as? UIScrollView {
                    if sv !== scroll {
                        detach()
                        scroll = sv
                        sv.alwaysBounceVertical = true
                        sv.panGestureRecognizer.addTarget(self, action: #selector(pan(_:)))
                    }
                    return
                }
                v = current.superview
            }
        }
        func detach() { scroll?.panGestureRecognizer.removeTarget(self, action: #selector(pan(_:))); scroll = nil }
        @objc private func pan(_ g: UIPanGestureRecognizer) {
            guard let scroll else { return }
            let t = g.translation(in: scroll)
            let offset = scroll.contentOffset.y + scroll.adjustedContentInset.top
            switch g.state {
            case .began:
                startedOpen = parent.open; closed = false; fraction = 0
                baseline = t.y
                eligible = parent.enabled && !startedOpen && offset <= 2 && t.y >= 0
            case .changed:
                let dy = t.y - baseline
                if startedOpen && !closed && dy < -14 && abs(dy) > abs(t.x) {
                    closed = true; parent.onCommit(false)
                } else if eligible {
                    if dy < -6 || (abs(t.x) > 22 && abs(t.x) > abs(dy) * 1.25) {
                        eligible = false; fraction = 0; parent.onPull(0)
                    } else {
                        fraction = min(1, max(0, dy / 58))
                        parent.onPull(fraction)
                    }
                }
            case .ended:
                if eligible { parent.onCommit(parent.enabled && fraction >= 0.62) }
                eligible = false
            case .cancelled, .failed:
                if eligible { parent.onCommit(false) }
                eligible = false
            default: break
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> Probe {
        let v = Probe(frame: .zero)
        v.isUserInteractionEnabled = false
        v.resolve = { [weak v, weak c = context.coordinator] in
            guard let v else { return }; c?.attach(v)
        }
        return v
    }
    func updateUIView(_ uiView: Probe, context: Context) {
        context.coordinator.parent = self
        context.coordinator.attach(uiView)
    }
    static func dismantleUIView(_ uiView: Probe, coordinator: Coordinator) {
        uiView.resolve = nil; coordinator.detach()
    }
}
