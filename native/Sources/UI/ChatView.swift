import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import AVFoundation

/// Строка ленты, посчитанная заранее (чтобы список не обращался к индексам, которые уже изменились)
struct FeedItem: Identifiable {
    let id: Int
    let message: Message
    let first: Bool
    let last: Bool
    let showDay: Bool
    var album: [Message] = []
}

private final class ChatFeedCache {
    var revision: UInt64?
    var chatId: String?
    var owner: String?
    var items: [FeedItem] = []
}

struct ChatView: View {
    @Environment(\.verticalSizeClass) private var chatHeightClass
    @EnvironmentObject var model: AppModel
    @ObservedObject private var e2e = E2E.shared
    @EnvironmentObject var calls: CallManager
    @EnvironmentObject var look: Appearance
    let chatId: String
    @Environment(\.dismiss) private var dismissChat
    var pushed = true
    var peek = false
    var onPeekExpand: () -> Void = {}
    var onPeekClose: () -> Void = {}
    var peekExpanding = false

    @State private var text = ""
    @State private var openingMention = false
    @State private var sendingCommand = false
    @MainActor private func restoreCloudDraft() async {
        guard let owner = model.myId, !model.pendingDraft(chatId) else { return }
        let before = model.draft(chatId) ?? ""
        guard let raw = try? await E2E.shared.syncDraft(chatId, owner: owner),
              !Task.isCancelled, model.myId == owner, editing == nil, reply == nil,
              text == before, !model.pendingDraft(chatId) else { return }
        let parts = raw.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
        let value = parts.count == 2 ? String(parts[1]) : ""
        model.setDraft(chatId, value)
        text = value
        if let first = parts.first, let id = Int(first), id > 0 {
            reply = model.findMessage(id, in: chatId)
        }
    }

    @State private var reply: Message?
    @State private var editing: Message?
    @State private var loadingOlder = false
    @Namespace private var mediaSpace
    @State private var imageSource: Message?
    @State private var imageURL: IdentifiedURL?
    @State private var videoURL: IdentifiedURL?
    @State private var showInfo = false
    @Namespace private var profileSpace
    @State private var gcCount = 0
    @State private var gcBusy = false
    @State private var forwarding: ForwardBatch?
    @State private var selecting = false
    @State private var selected: Set<Int> = []
    @State private var reporting: ReportTarget?
    @State private var tipping: Message?
    @State private var readersFor: Message?
    @State private var commentsFor: Message?
    @ObservedObject private var lumens = Lumens.shared
    @State private var transcript: String?
    @ObservedObject private var prot = ProtStore.shared
    private var isProt: Bool { chat?.isSystemLumo == true || prot.map[chatId] == true }
    @State private var showSearch = false
    @State private var searchQuery = ""
    @State private var searchHits: [Message] = []
    @State private var searchIndex = 0
    @State private var searchingHistory = false
    @State private var jumpingSearch = false
    @State private var searchJumpTask: Task<Void, Never>?
    @FocusState private var searchFocus: Bool
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    @State private var confirmClear = false
    @State private var confirmLeave = false
    @State private var deleting: ChatItem?
    @State private var highlight: Int?
    @State private var menuMsg: Message?
    @State private var deleteList: [Message] = []
    @State private var confirmDelete = false
    @State private var atBottom = true
    @State private var translateText: String?
    /// плавающая дата и упоминания — отдельный объект, чтобы прокрутка не перерисовывала весь чат
    @State private var scrollInfo = ChatScrollInfo()
    @State private var feedCache = ChatFeedCache()
    @State private var scrollOwner: String?
    @State private var reopeningHistory = false
    @State private var initialHistoryReady = false
    @State private var sendMenu = false
    @State private var showBubSheet = false
    @State private var showWall = false
    @State private var showSchedule2 = false
    @State private var showScheduled2 = false
    @State private var scheduleText2 = ""
    @State private var fxPlay: String?
    @State private var fxSeen = 0
    @State private var newBelow = 0
    @State private var remindFor: Message?
    @State private var streakOpen = false
    @ObservedObject private var dnd = DNDStore.shared

    private var chat: ChatItem? { model.chat(chatId) }
    private var isBotChat: Bool { chat?.isPrivate == true && (chat?.peerBot == true || (chat?.peerId.flatMap { model.profiles[$0]?.isBot } ?? false)) }

    private func sendFromMenu(silent: Bool = false, fx: String? = nil) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var meta: JSON = [:]
        if silent { meta["silent"] = true }
        if let f = fx { meta["fx"] = f }
        text = ""
        let r = reply?.id
        reply = nil
        Task { await model.send(chatId: chatId, kind: "text", body: t, meta: meta, replyTo: r) }
    }

    private func checkFx() {
        guard let m = model.messages[chatId]?.last, m.id > 0, m.id != fxSeen, let f = m.meta["fx"] as? String, fxList.contains(f),
              Date().timeIntervalSince(m.createdAt) < 15 else { return }
        fxSeen = m.id
        fxPlay = f
    }

    /// Лента: новые сообщения первыми (список перевёрнут — открывается сразу на последнем сообщении)
    private var feed: [FeedItem] {
        let revision = model.messageFeedRevision
        if feedCache.revision == revision && feedCache.chatId == chatId && feedCache.owner == model.myId { return feedCache.items }
        let raw = (model.messages[chatId] ?? []).filter { !$0.deleted }
        // альбомы: подряд идущие фото/видео с общим meta.album сворачиваем в одно сообщение (по последнему)
        var albums: [Int: [Message]] = [:]
        var list: [Message] = []
        list.reserveCapacity(raw.count)
        var k = 0
        while k < raw.count {
            let m = raw[k]
            if let a = m.meta["album"] as? String, m.kind == "image" || m.kind == "video" {
                var grp = [m]
                var j = k + 1
                while j < raw.count, (raw[j].meta["album"] as? String) == a, raw[j].senderId == m.senderId { grp.append(raw[j]); j += 1 }
                let rep = grp[grp.count - 1]
                list.append(rep)
                if grp.count > 1 { albums[rep.id] = grp }
                k = j
            } else {
                list.append(m)
                k += 1
            }
        }
        var out: [FeedItem] = []
        out.reserveCapacity(list.count)
        let calendar = Calendar.current
        for i in stride(from: list.count - 1, through: 0, by: -1) {
            let m = list[i]
            let prev: Message? = i > 0 ? list[i - 1] : nil
            let next: Message? = i < list.count - 1 ? list[i + 1] : nil
            let newDay = prev == nil || !calendar.isDate(prev!.createdAt, inSameDayAs: m.createdAt)
            let first = newDay || prev?.senderId != m.senderId || prev?.kind == "system" || m.createdAt.timeIntervalSince(prev!.createdAt) > 300
            var last = true
            if let n = next {
                let nextNewDay = !calendar.isDate(n.createdAt, inSameDayAs: m.createdAt)
                last = nextNewDay || n.senderId != m.senderId || n.kind == "system" || n.createdAt.timeIntervalSince(m.createdAt) > 300
            }
            out.append(FeedItem(id: m.id, message: m, first: first, last: last, showDay: newDay, album: albums[m.id] ?? []))
        }
        feedCache.revision = revision
        feedCache.chatId = chatId
        feedCache.owner = model.myId
        feedCache.items = out
        return out
    }

    var body: some View {
        chatBody
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) { if showSearch { inlineSearchHeader } else { glassHeader } }
            .onChange(of: showSearch) { open in
                if open { searchFocus = true } else { searchFocus = false; searchJumpTask?.cancel(); jumpingSearch = false; searchQuery = ""; searchHits = []; highlight = nil }
            }
            .task(id: searchQuery) { await runInlineSearch() }
            .onAppear { if model.openInfoFor == chatId { model.openInfoFor = nil; showInfo = true } }
            .onChange(of: model.openInfoFor) { v in if v == chatId { model.openInfoFor = nil; showInfo = true } }
            // свайп вправо — назад (своя панель вместо системной, поэтому включаем его явно)
            .background { if !peek { SwipeBackInstaller().frame(width: 0, height: 0) } }
            .environment(\.lumoPeekMode, peek)
    }

    private var chatBody: some View {
        // Bound SwiftUI's deeply nested generic types at screen boundaries.
        let base = AnyView(VStack(spacing: 0) {
            MiniPlayerBar(compact: true)
            if !peek { VoicePlaybackBar() }
            if chat?.type == "group", gcCount > 0 { GroupCallBanner(count: gcCount) { joinGroupCall(video: false) } }
            if let pid = chat?.pinnedMessageId { pinnedBar(pid) }
            PaidBar(chat: chat, chatId: chatId).environmentObject(model)
            if isProt {
                ScreenShield { messagesList.environmentObject(model).environmentObject(look).environmentObject(calls) }
            } else {
                messagesList
            }
        }
        .background(ChatWallpaper(index: look.wall, custom: model.chatWalls[chatId]).ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            // панель выбора лежит поверх поля ввода (оно остаётся на месте и невидимо),
            // чтобы высота снизу не менялась и лента не дёргалась
            if showSearch { inlineSearchBar } else {
            VStack(spacing: 0) {
                Group {
                    ComposerView(chatId: chatId, text: $text, reply: $reply, editing: $editing, blockedText: blockedText, onSendMenu: { sendMenu = true })
                }
            }
            .opacity(selecting ? 0 : 1)
            .allowsHitTesting(!selecting)
            .overlay(alignment: .bottom) { if selecting { selectionBar } }
            }
        }
        )
        let overlays = AnyView(base.overlay {
            if confirmDelete { deleteOverlay }
        }
        .overlay {
            if let mm = menuMsg { menuOverlay(mm) }
        }
        .overlay {
            if sendMenu {
                SendMenuOverlay(text: text.trimmingCharacters(in: .whitespacesAndNewlines), onClose: { sendMenu = false },
                    onFx: { e in sendMenu = false; model.premium { sendFromMenu(fx: e) } },
                    onAction: { k in
                        sendMenu = false
                        if k == 0 { sendFromMenu(silent: true) }
                        else if k == 1 { scheduleText2 = text.trimmingCharacters(in: .whitespacesAndNewlines); showSchedule2 = true }
                        else { showScheduled2 = true }
                    },
                    onSend: { sendMenu = false; sendFromMenu() })
                    .environmentObject(model)
            }
        }
        .overlay { if let e = fxPlay { FxOverlayView(emoji: e) { fxPlay = nil } } }
        .sheet(isPresented: $showWall) {
            ChatWallSheet(chatId: chatId, peerName: chat?.peerName, isPrivate: chat?.isPrivate == true).environmentObject(model).environmentObject(look)
        }
        .sheet(isPresented: $showSchedule2) {
            ScheduleSheet(chatId: chatId, text: scheduleText2, replyTo: reply?.id) { text = ""; reply = nil }.environmentObject(model)
        }
        .sheet(isPresented: $showScheduled2) { ScheduledListSheet(chatId: chatId).environmentObject(model) }
        .sheet(isPresented: $showBubSheet) { BubbleColorSheet(chatId: chatId) }
        .onChange(of: model.messages[chatId]?.last?.id) { _ in checkFx() }
        )
        let lifecycle = AnyView(overlays.task(id: chatId) {
            guard chat?.type == "group" else { return }
            while !Task.isCancelled {
                let n = await model.groupCallCount(chatId)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { gcCount = n }
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
        .task(id: chat?.peerId) { if isBotChat, let pid = chat?.peerId { await model.loadBotMenu(pid) } }
        .onAppear {
            if !peek { model.openChatId = chatId; scrollOwner = model.myId }
            if text.isEmpty, editing == nil, let d = model.draft(chatId) { text = d }
            if !peek { Notifier.clear(chat: chatId) }
            if model.demo == "profile" || model.demo == "qr" || model.demo == "contact" { showInfo = true }
            if model.demo == "select" { selecting = true; selected = [3, 5] }
            if model.demo == "menu" { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { menuMsg = (model.messages[chatId] ?? []).first { $0.id == 4 } } }
        }
        .task(id: chatId) { if !peek { await restoreCloudDraft() } }
        .onChange(of: peekExpanding) { expanding in
            guard peek, expanding, let owner = model.myId else { return }
            ChatScrollMemory.save(owner, chatId, scrollInfo.snapshot ?? ChatScrollSpot(id: nil, anchor: 0))
        }
        .onChange(of: text) { value in
            guard !peek, editing == nil, (model.draft(chatId) ?? "") != value else { return }
            model.setDraft(chatId, value, publish: value.isEmpty)
            model.queueDraft(chatId, text: value, reply: reply?.id)
        }
        .onDisappear {
            if !peek, let owner = scrollOwner, model.myId == owner, let snapshot = scrollInfo.snapshot {
                ChatScrollMemory.save(owner, chatId, snapshot)
            }
            if !peek, editing == nil { model.setDraft(chatId, text) }
            if !peek && model.openChatId == chatId { model.openChatId = nil }
        }
        .task {
            if model.demo != nil { initialHistoryReady = true; return }
            let remembered = !peek && (reopeningHistory || ChatScrollMemory.recent(model.myId, chatId) != nil)
            let prepared = !peek && PeekNavigationHandoff.take(owner: model.myId, chat: chatId) && model.messages[chatId] != nil
            if !prepared { await model.loadMessages(chatId, preserveHistory: remembered) }
            guard !Task.isCancelled else { return }
            if !peek { model.markRead(chatId); applyPending() }
            // Сдерживаем автоматическую прокрутку только на время восстановления, а не навсегда.
            if reopeningHistory {
                await Task.yield()
                reopeningHistory = false
                if let id = restoreSpot?.id, !feed.contains(where: { $0.id == id }) { restoreSpot = nil }
            }
            initialHistoryReady = true
            if let p = chat?.peerId, chat?.isPrivate == true { await dnd.loadPeers([p]) }
            if !peek { await model.loadViews(chatId) }
            if let p = chat?.peerId { await model.refreshProfile(p) }
        }
        .onChange(of: model.messages[chatId]?.last?.id) { _ in if !peek { model.markRead(chatId); Task { await model.loadViews(chatId) } } }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "lumo", url.host == "user" {
                guard !openingMention else { return .handled }
                openingMention = true
                Task { await model.openByUsername(url.lastPathComponent); openingMention = false }
                return .handled
            }
            if url.scheme == "lumo", url.host == "spoiler" {
                withAnimation(.easeOut(duration: 0.25)) { _ = SpoilerState.shared.open.insert(url.lastPathComponent) }
                return .handled
            }
            if url.scheme == "lumo", url.host == "date", let ts = Int(url.lastPathComponent) {
                model.say(TextFormat.dateText(ts))
                return .handled
            }
            if url.scheme == "lumo", url.host == "cmd" {
                guard isBotChat, !sendingCommand else { return .handled }
                let cmd = "/" + url.lastPathComponent
                guard cmd.range(of: "^/[A-Za-z][A-Za-z0-9_]{0,31}$", options: .regularExpression) != nil else { return .handled }
                sendingCommand = true
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                Task { _ = await model.send(chatId: chatId, kind: "text", body: cmd); sendingCommand = false }
                return .handled
            }
            if url.scheme == "http" || url.scheme == "https" {
                InAppBrowser.shared.open(url)
                return .handled
            }
            return .systemAction
        })
        )
        return lifecycle.environment(\.chatMediaSpace, peek ? nil : mediaSpace)
        .fullScreenCover(item: $imageURL) { ImageScreen(url:$0.url, source:imageSource, protected:isProt).mediaZoom($0.sourceID, in: mediaSpace) }
        .fullScreenCover(item: $videoURL) { VideoScreen(url: $0.url, mediaTransition: $0.sourceID != nil).mediaZoom($0.sourceID, in: mediaSpace) }
        .navigationDestination(isPresented: $showInfo) {
            ChatInfoView(chatId: chatId, onSearch: {
                Task { try? await Task.sleep(nanoseconds: 450_000_000); showSearch = true }
            })
            .profileDestination(profileSpace)
        }
        .sheet(item: $forwarding) { b in ForwardView(messages: b.messages).environmentObject(model) }
        .modifier(TranslateHost(text: $translateText))
        .sheet(item: $reporting) { t in ReportView(target: t).environmentObject(model) }
        .sheet(item: $remindFor) { m in RemindPickerSheet(message: m) }
        .sheet(isPresented: $streakOpen) { StreakSheet(chatId: chatId) }
        .task(id: chatId) { if chat?.isPrivate == true { await Streaks.shared.load(force: false) } }
        .onChange(of: model.pendingReply) { _ in applyPending() }
        .task(id:model.storyTarget) {
            guard !peek,let target=model.storyTarget,target.chat==chatId else{return}
            while !initialHistoryReady && !Task.isCancelled {try? await Task.sleep(nanoseconds:50_000_000)}
            while !Task.isCancelled {
                let rows=model.messages[chatId] ?? []
                if rows.contains(where:{$0.id==target.message && !$0.deleted}) {highlight=target.message;break}
                guard model.hasMore[chatId]==true,let first=rows.first(where:{$0.id>0}),first.id>target.message else {model.say("Публикация недоступна");break}
                await model.loadMessages(chatId,older:true)
                if model.messages[chatId]?.count==rows.count {model.say("Не удалось загрузить публикацию");break}
            }
            if !Task.isCancelled && model.storyTarget==target {model.storyTarget=nil}
        }
        .onChange(of: model.pendingJump) { _ in applyPending() }
        .sheet(item: $tipping) { m in
            if chat?.isChannel == true { LumenReactSheet(message: m, channelName: chat?.displayName ?? "канала").environmentObject(model) }
            else { TipSheet(message: m).environmentObject(model) }
        }
        .sheet(item: $readersFor) { m in ReadersSheet(message: m).environmentObject(model) }
        .sheet(item: $commentsFor) { m in CommentsView(chatId: chatId, postId: m.id).environmentObject(model) }
        .task(id: chatId) { await prot.load(chatId) }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.userDidTakeScreenshotNotification)) { _ in
            if isProt { model.say("В этом чате запрещены скриншоты") }
        }
        .overlay {
            if isProt && prot.captured {
                ZStack {
                    Theme.bg.ignoresSafeArea()
                    VStack(spacing: 10) {
                        Image(systemName: "shield.lefthalf.filled").font(.system(size: 40)).foregroundColor(Theme.a1)
                        Text("Содержимое защищённого чата скрыто, пока идёт запись экрана").font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.text).multilineTextAlignment(.center).padding(.horizontal, 40)
                    }
                }
            }
        }
        .alert("Расшифровка", isPresented: Binding(get: { transcript != nil }, set: { if !$0 { transcript = nil } })) {
            Button("Копировать") { UIPasteboard.general.string = transcript; model.say("Скопировано") }
            Button("Закрыть", role: .cancel) {}
        } message: { Text(transcript ?? "") }

        .confirmationDialog("Очистить историю этого чата? Сообщения пропадут только у вас.", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Очистить", role: .destructive) { Task { await model.clearChat(chatId) } }
        }
        .chatDeletion($deleting)
    }

    // MARK: - выбор нескольких сообщений

    private var selectedMessages: [Message] {
        (model.messages[chatId] ?? []).filter { selected.contains($0.id) }.sorted { $0.id < $1.id }
    }

    private func endSelecting() {
        withAnimation(Motion.snappy) { selecting = false; selected = [] }
    }

    private func toggle(_ m: Message) {
        if selected.contains(m.id) { selected.remove(m.id) } else { selected.insert(m.id) }
    }

    private var canDeleteSelected: Bool {
        let list = selectedMessages
        return !list.isEmpty && (chat?.isAdmin == true || list.allSatisfy { $0.senderId == model.myId })
    }

    private var selectionBar: some View {
        let list = selectedMessages
        let texts = list.compactMap { $0.body }.filter { !$0.isEmpty }
        return HStack(spacing: 0) {
            selButton("trash", "Удалить", color: Theme.danger, enabled: !list.isEmpty) {
                let l = list
                endSelecting()
                askDelete(l)
            }
            selButton("doc.on.doc", "Копировать", enabled: !texts.isEmpty && !isProt) {
                UIPasteboard.general.string = texts.joined(separator: "\n\n")
                model.say(texts.count > 1 ? "Сообщения скопированы" : "Скопировано")
                endSelecting()
            }
            if list.count == 1, chat?.canPost ?? true {
                selButton("arrowshape.turn.up.left", "Ответить", enabled: true) {
                    reply = list.first
                    editing = nil
                    endSelecting()
                }
            }
            selButton("arrowshape.turn.up.right", "Переслать", enabled: !list.isEmpty && !isProt) {
                forwarding = ForwardBatch(messages: list)
                endSelecting()
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .lumoBarBackground()
    }

    private func selButton(_ icon: String, _ title: String, color: Color? = nil, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold))
                Text(title).font(.system(size: 11.5, weight: .semibold))
            }
            .foregroundColor(enabled ? (color ?? Theme.a1) : Theme.muted.opacity(0.5))
            .frame(maxWidth: .infinity, minHeight: 50)
        }
        .disabled(!enabled)
    }

    // MARK: - меню сообщения (своё, вместо системного — системное переворачивало сообщение)

    /// Пункты системного меню сообщения
    private func ctxMenu(_ m: Message) -> AnyView {
        let acts = actions(m)
        return AnyView(Group {
            ControlGroup {
                ForEach(MessageRow.quick.prefix(5), id: \.self) { e in
                    Button { Task { await model.react(m, e) } } label: { Text(e) }
                }
            }
            ForEach(Array(acts.enumerated()), id: \.offset) { _, a in
                if a.separated { Divider() }
                Button(role: a.destructive ? .destructive : nil) { a.run() } label: { Label(a.title, systemImage: a.icon) }
            }
        })
    }

    /// Крупное превью сообщения над меню
    private func ctxPreview(_ m: Message) -> AnyView {
        AnyView(
            MessageRow(m: m, chat: chat, first: true, last: true,
                       onReply: { _ in }, onEdit: { _ in }, onForward: { _ in },
                       onImage: { _ in }, onVideo: { _ in }, onReport: { _ in }, swipeEnabled: false)
                .environmentObject(model).environmentObject(look)
                .allowsHitTesting(false)
                .padding(.horizontal, 8).padding(.vertical, 6)
                .frame(width: UIScreen.main.bounds.width - 40)
                .background(Theme.bg)
        )
    }

    /// Удаление: сообщение остаётся на размытом фоне, снизу карточка с красными пунктами
    private var deleteOverlay: some View {
        let l = deleteList
        let mine = l.allSatisfy { $0.senderId == model.myId }
        let all = canDeleteForAll && chat?.peerId != model.myId
        let close = { withAnimation(.easeOut(duration: 0.16)) { confirmDelete = false } }
        func item(_ t: String, _ run: @escaping () -> Void) -> some View {
            Button { close(); run() } label: {
                Text(t).font(.system(size: 19)).foregroundColor(Theme.danger).multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.vertical, 14).contentShape(Rectangle())
            }.buttonStyle(RowButtonStyle())
        }
        return ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
                .overlay(Color.black.opacity(0.12).ignoresSafeArea())
                .onTapGesture { close() }
            VStack(alignment: mine ? .trailing : .leading, spacing: 10) {
                Spacer()
                if l.count == 1, let m = l.first {
                    MessageRow(m: m, chat: chat, first: true, last: true,
                               onReply: { _ in }, onEdit: { _ in }, onForward: { _ in },
                               onImage: { _ in }, onVideo: { _ in }, onReport: { _ in }, swipeEnabled: false)
                        .allowsHitTesting(false).frame(maxHeight: 300, alignment: .top).clipped()
                } else {
                    Text("Удалить \(l.count) сообщ.?").font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                        .padding(.horizontal, 16).padding(.vertical, 10).background(Capsule().fill(Theme.panel))
                }
                VStack(spacing: 0) {
                    if all && chat?.isPrivate == true {
                        item("Удалить у меня и у " + (chat?.displayName ?? "собеседника")) { Task { await model.delete(l, everyone: true) } }
                        Divider().overlay(Theme.line)
                    } else if all {
                        item("Удалить у всех") { Task { await model.delete(l, everyone: true) } }
                        Divider().overlay(Theme.line)
                    }
                    item(chat?.peerId == model.myId ? "Удалить" : "Удалить у меня") { Task { await model.delete(l, everyone: chat?.peerId == model.myId) } }
                }
                .frame(width: 290)
                .background(RoundedRectangle(cornerRadius: 28).fill(.regularMaterial))
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.white.opacity(0.25), lineWidth: 0.8))
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .shadow(color: .black.opacity(0.18), radius: 16, y: 6)
            }
            .padding(.horizontal, 10).padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
    }

    /// открыть на сообщении из «Ответить позже» (и сразу ответить) или из шкатулки капсул
    private func applyPending() {
        let list = model.messages[chatId] ?? []
        if let j = model.pendingJump, list.contains(where: { $0.id == j }) {
            model.pendingJump = nil
            highlight = j
        }
        guard let p = model.pendingReply, p.chat == chatId else { return }
        if let m = list.first(where: { $0.id == p.msg }) ?? Reminders.shared.previews[p.msg] {
            model.pendingReply = nil
            if list.contains(where: { $0.id == m.id }) { highlight = m.id }
            reply = m; editing = nil
        }
    }

    private func closeMenu() { withAnimation(.easeOut(duration: 0.16)) { menuMsg = nil }; NotificationCenter.default.post(name: .lumoMenuClose, object: nil) }

    private func actions(_ m: Message) -> [MsgAction] {
        let mine = m.senderId == model.myId
        var a: [MsgAction] = []
        if chat?.canPost ?? true { a.append(MsgAction(title: "Ответить", icon: "arrowshape.turn.up.left") { reply = m; editing = nil }) }
        if !mine && m.id > 0 && m.kind != "capsule_open" && (chat?.canPost ?? true) {
            a.append(MsgAction(title: "Ответить позже", icon: "bell.badge") { remindFor = m })
        }
        if !mine && m.meta.bool("urgent") && chat?.isPrivate == true {
            a.append(MsgAction(title: "Это было не срочно", icon: "bolt.slash") { Task { await DNDStore.shared.report(m) } })
        }
        if let b = m.body, !b.isEmpty, !isProt {
            a.append(MsgAction(title: "Копировать", icon: "doc.on.doc") { UIPasteboard.general.string = b; model.say("Скопировано") })
        }
        if m.kind == "text", let b = m.body, !b.isEmpty, b != E2E.locked, TranslateHost.available {
            a.append(MsgAction(title: "Перевести", icon: "character.bubble") { translateText = b })
        }
        if ["voice", "video_note"].contains(m.kind), let u = m.mediaURL {
            a.append(MsgAction(title: "Расшифровать", icon: "text.quote") {
                model.premium {
                    model.say("Расшифровываю…")
                    Task {
                        switch await Transcriber.run(urlString: u, ext: m.kind == "voice" ? "m4a" : "mp4") {
                        case .success(let t): transcript = t
                        case .failure(let e): model.say(e.localizedDescription)
                        }
                    }
                }
            })
        }
        if mine && ["text", "image", "video", "file"].contains(m.kind) {
            a.append(MsgAction(title: "Изменить", icon: "square.and.pencil") { editing = m; reply = nil; text = m.body ?? "" })
        }
        if chat?.isPrivate == true || chat?.isAdmin == true {
            let pinned = chat?.pinnedMessageId == m.id
            a.append(MsgAction(title: pinned ? "Открепить" : "Закрепить", icon: pinned ? "pin.slash" : "pin") {
                Task { await model.pin(pinned ? nil : m, in: m.chatId) }
            })
        }
        if !isProt { a.append(MsgAction(title: "Переслать", icon: "arrowshape.turn.up.right") { forwarding = ForwardBatch(messages: [m]) }) }
        if !isProt, let u = m.mediaURL.flatMap(URL.init(string:)), m.kind == "image" || m.kind == "video" {
            a.append(MsgAction(title: "Сохранить в галерею", icon: "arrow.down.to.line") { Task { if m.kind == "image" { await Gallery.saveImage(u) } else { await Gallery.saveVideo(u) } } })
        }
        if let c = chat, !c.isPrivate, !c.isChannel, mine {
            a.append(MsgAction(title: "Кто прочитал и отреагировал", icon: "eye") { readersFor = m })
        }
        if !mine && m.senderId != nil {
            a.append(MsgAction(title: "Отправить люмены", icon: "sparkle") { tipping = m })
        }
        if !mine {
            a.append(MsgAction(title: "Пожаловаться", icon: "exclamationmark.bubble") {
                reporting = ReportTarget(user: m.senderId, chat: chatId, message: m.id)
            })
        }
        a.append(MsgAction(title: "Удалить", icon: "trash", destructive: true) { askDelete([m]) })
        a.append(MsgAction(title: "Выбрать", icon: "checkmark.circle", separated: true) {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            withAnimation(.easeOut(duration: 0.18)) { selecting = true; selected = [m.id] }
        })
        return a
    }

    private func askDelete(_ list: [Message]) {
        deleteList = list.filter { $0.id > 0 }
        if !deleteList.isEmpty { withAnimation(.easeOut(duration: 0.18)) { confirmDelete = true } }
    }

    /// Можно ли удалить у всех: свои сообщения или я админ группы/канала
    private var canDeleteForAll: Bool {
        chat?.isAdmin == true && chat?.isPrivate == false || deleteList.allSatisfy { $0.senderId == model.myId }
    }

    /// «сегодня в 23:32»
    private func whenText(_ d: Date) -> String {
        let cal = Calendar.current
        let f = DateFormatter(); f.locale = Locale(identifier: "ru_RU"); f.dateFormat = "HH:mm"
        if cal.isDateInToday(d) { return "сегодня в " + f.string(from: d) }
        if cal.isDateInYesterday(d) { return "вчера в " + f.string(from: d) }
        f.dateFormat = "d MMM в HH:mm"
        return f.string(from: d)
    }

    /// Шапка меню: галочки и время
    private func menuHeader(_ m: Message) -> some View {
        let mine = m.senderId == model.myId
        let read = (chat?.othersReadAt ?? .distantPast) >= m.createdAt
        return HStack(spacing: 14) {
            if mine && chat?.isChannel != true {
                ZStack(alignment: .leading) {
                    Image(systemName: "checkmark").font(.system(size: 14, weight: .semibold))
                    if read { Image(systemName: "checkmark").font(.system(size: 14, weight: .semibold)).offset(x: 6) }
                }
                .frame(width: 24, alignment: .leading)
            } else {
                Image(systemName: "clock").font(.system(size: 15)).frame(width: 24)
            }
            Text((m.editedAt != nil ? "изм. · " : "") + whenText(m.createdAt)).font(.system(size: 15))
            Spacer()
        }
        .foregroundColor(Theme.text.opacity(0.75))
        .padding(.horizontal, 18).frame(height: 46)
    }

    /// Реакции, доступные в этом чате (админ канала может ограничить или отключить)
    private var menuReactions: [String] {
        guard chat?.isSystemLumo != true else { return [] }
        guard let a = lumens.allowed(chatId) else { return MessageRow.quick }
        return MessageRow.quick.filter { a.contains($0) } + a.filter { !MessageRow.quick.contains($0) }
    }

    private func menuOverlay(_ m: Message) -> some View {
        let acts = actions(m)
        let album: [Message] = feed.first(where: { $0.message.id == m.id })?.album ?? []
        let choices = menuReactions
        return GeometryReader { geo in
            menuContents(m, acts: acts, album: album, choices: choices, size: geo.size)
        }
        .transition(.opacity)
    }

    private func menuContents(_ m: Message, acts: [MsgAction], album: [Message], choices: [String], size: CGSize) -> AnyView {
        let mine = m.senderId == model.myId
        let reserved: CGFloat = choices.isEmpty ? 44 : 96
        let available: CGFloat = max(1, size.height - reserved)
        let single = CGFloat(acts.count)*46 + 150 < available
        let rows: Int = single ? acts.count : (acts.count + 1) / 2
        let gridHeight: CGFloat = 60 + CGFloat(rows) * 48
        let actionHeight: CGFloat = min(max(1, available - 60), gridHeight)
        let previewHeight: CGFloat = max(1, available - actionHeight)
        let alignment: HorizontalAlignment = mine ? .trailing : .leading
        let edge: Alignment = mine ? .bottomTrailing : .bottomLeading
        let preview = AnyView(menuMessagePreview(m, album: album))
        let card = AnyView(menuActionCard(m, acts: acts, single: single))
        return AnyView(ZStack {
            Rectangle().fill(.regularMaterial).ignoresSafeArea().onTapGesture { closeMenu() }
            VStack(alignment: alignment, spacing: 10) {
                if !choices.isEmpty {
                    menuReactionStrip(m, choices: choices, width: size.width)
                }
                boundedMenuSection(preview, height: previewHeight)
                boundedMenuSection(card, height: actionHeight)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge)
        })
    }

    private func boundedMenuSection(_ content: AnyView, height: CGFloat) -> some View {
        ViewThatFits(in: .vertical) {
            content.fixedSize(horizontal: false, vertical: true)
            ScrollView(showsIndicators: true) {
                content.fixedSize(horizontal: false, vertical: true)
            }.frame(height: height)
        }.frame(maxHeight: height).fixedSize(horizontal: false, vertical: true)
    }

    private func menuReactionStrip(_ m: Message, choices: [String], width: CGFloat) -> some View {
        let stripWidth: CGFloat = min(max(1, width - 20), CGFloat(choices.count) * 38 + 12)
        let cell: CGFloat = max(31, min(38, (stripWidth - 12) / CGFloat(max(1, choices.count))))
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(choices, id: \.self) { emoji in
                    Button {
                        closeMenu()
                        Task { await model.react(m, emoji) }
                    } label: {
                        AnimatedEmoji(emoji: emoji, size: 21, tappable: false, small: true)
                            .frame(width: cell, height: 42).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 6)
        }
        .frame(width: stripWidth, height: 46)
        .background(.thinMaterial, in: Capsule())
    }

    private func menuMessagePreview(_ m: Message, album: [Message]) -> some View {
        MessageRow(m: m, chat: chat, first: true, last: true, album: album,
                   onReply: { _ in }, onEdit: { _ in }, onForward: { _ in },
                   onImage: { _ in }, onVideo: { _ in }, onReport: { _ in }, swipeEnabled: false)
            .allowsHitTesting(false)
    }

    private func menuActionCard(_ m: Message, acts: [MsgAction], single: Bool) -> some View {
        VStack(spacing: 0) {
            if !single { menuHeader(m); Divider().overlay(Theme.line) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: single ? 1 : 2), spacing: 2) {
            ForEach(Array(acts.enumerated()), id: \.offset) { _, a in
                Button {
                    closeMenu()
                    a.run()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: a.icon).font(.system(size: 16)).frame(width: 21)
                        Text(a.title).font(.system(size: 14, weight: .medium)).lineLimit(2).minimumScaleFactor(0.8)
                        Spacer()
                    }
                    .foregroundColor(a.destructive ? Theme.danger : Theme.text)
                     .padding(.horizontal, 8).frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowButtonStyle())
            }
            }
        }
        .padding(5)
        .frame(maxWidth: single ? 228 : 380)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(.thinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 26).fill(LinearGradient(colors: [Theme.a2.opacity(0.10), Theme.a1.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        )
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white.opacity(0.25), lineWidth: 0.8))
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .shadow(color: .black.opacity(0.2), radius: 18, y: 6)
    }

    // MARK: - лента

    private var messagesList: AnyView {
        let rows = feed
        return AnyView(ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    Color.clear.frame(height: 6).contentShape(Rectangle()).onTapGesture { if peek { onPeekExpand() } }.id("bottom")
                        .background(GeometryReader { g in Color.clear.preference(key: ChatRowFrames.self, value: [Int.min: g.frame(in: .named("chatViewport"))]) })
                        .onAppear { atBottom = true; newBelow = 0 }
                        .onDisappear { atBottom = false }
                    if rows.isEmpty, model.hasMore[chatId] != nil {
                        VStack(spacing: 14) {
                            if chat?.isPrivate == true {
                                EmptyChatMascotView(size: 104)
                                Text("Сообщений пока нет").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
                                Text("Отправьте сообщение или напишите первым").font(.system(size: 13.5)).foregroundColor(Theme.muted).multilineTextAlignment(.center)
                            } else {
                                Image(systemName: "hand.wave.fill").font(.system(size: 50)).foregroundColor(Theme.a1)
                                Text("Сообщений пока нет").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
                                Text("Напишите что-нибудь!").font(.system(size: 14)).foregroundColor(Theme.muted)
                            }
                        }
                        .padding(50)
                        .frame(maxWidth: .infinity)
                        .rotationEffect(.degrees(180))
                        .scaleEffect(x: -1, y: 1)
                    }
                    ForEach(rows) { f in
                        VStack(spacing: 2) {
                            if f.showDay { DayLabel(date: f.message.createdAt) }
                            MessageRow(m: f.message, chat: chat, first: f.first, last: f.last, album: f.album,
                                       onReply: { reply = $0; editing = nil },
                                       onEdit: { editing = $0; reply = nil; text = $0.body ?? "" },
                                       onForward: { forwarding = ForwardBatch(messages: [$0]) },
                                       onImage: { url in
                                           let source = f.album.first { $0.mediaURL == url.absoluteString } ?? f.message
                                           imageSource = source
                                           imageURL = IdentifiedURL(url:url, sourceID: source.id)
                                       },
                                       onVideo: { url in
                                           let source = f.album.first { $0.mediaURL == url.absoluteString } ?? f.message
                                           videoURL = IdentifiedURL(url: url, sourceID: source.parts.isEmpty ? source.id : nil)
                                       },
                                       onReport: { m in reporting = ReportTarget(user: m.senderId, chat: chatId, message: m.id) },
                                       onMenu: { m in NotificationCenter.default.post(name: .lumoMenuOpen, object: nil); withAnimation(.spring(response: 0.16, dampingFraction: 0.85)) { menuMsg = m } },
                                       selecting: selecting, isSelected: selected.contains(f.id), onToggle: { toggle($0) },
                                       onComments: { commentsFor = $0 },
                                       onJump: { id in
                                           if (model.messages[chatId] ?? []).contains(where: { $0.id == id }) { highlight = id }
                                           else { model.say("Сообщение не найдено в загруженной истории") }
                                       })
                                .environment(\.chatSearchTerm, showSearch ? searchQuery : "")
                                .background(RoundedRectangle(cornerRadius: 12).fill(highlight == f.id ? Theme.a1.opacity(0.25) : Color.clear))
                        }
                        .rotationEffect(.degrees(180))
                        .scaleEffect(x: -1, y: 1)
                        .modifier(MessageEdgeMotion(reduced: reducedMotion))
                        .id(f.id)
                        .background(GeometryReader { g in Color.clear.preference(key: ChatRowFrames.self, value: [f.id: g.frame(in: .named("chatViewport"))]) })
                        .onAppear { scrollInfo.appear(f.id, f.message.createdAt) }
                        .onDisappear { scrollInfo.disappear(f.id) }
                        // новое сообщение «выезжает» снизу, удалённое быстро сжимается
                        .transition(.asymmetric(insertion: reducedMotion ? .opacity : .scale(scale: 0.38, anchor: f.message.senderId == model.myId ? .topTrailing : .topLeading).combined(with: .opacity),
                                                removal: .opacity.combined(with: .scale(scale: 0.85))))
                    }
                    if model.hasMore[chatId] == true {
                        ProgressView()
                            .padding(12)
                            .onAppear { loadOlder() }
                            .onChange(of: initialHistoryReady) { ready in if ready { loadOlder() } }
                    }
                }
                .padding(.horizontal, 8)
                .background { if peek { Color.clear.contentShape(Rectangle()).onTapGesture { onPeekExpand() } } }
            }
            .background { if peek { Color.clear.contentShape(Rectangle()).onTapGesture { onPeekExpand() } } }
            .simultaneousGesture(TapGesture().onEnded { if peek && !peekExpanding { onPeekExpand() } }, including: peek ? .all : .none)
            .coordinateSpace(name: "chatViewport")
            .background(GeometryReader { g in Color.clear.preference(key: ChatViewportSize.self, value: g.size) })
            .onPreferenceChange(ChatViewportSize.self) { scrollInfo.viewport = $0 }
            .onPreferenceChange(ChatRowFrames.self) { frames in if !peek || !peekExpanding { scrollInfo.capture(frames) } }
            .rotationEffect(.degrees(180))
            .scaleEffect(x: -1, y: 1)
            .clipped()
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                refreshMentions()
                restoreSpot = peek ? nil : ChatScrollMemory.recent(model.myId, chatId)
                reopeningHistory = restoreSpot != nil
                if model.pendingJump != nil { restoreSpot = nil }
                tryRestore(proxy)
            }
            .onChange(of: model.messages[chatId]?.count ?? 0) { _ in tryRestore(proxy) }
            .onChange(of: model.messages[chatId]?.last?.id) { _ in
                refreshMentions()
                // The inverted list starts at the latest message already. Initial cache/server
                // hydration is not a new outgoing message and must not animate a second scroll.
                if !initialHistoryReady || showSearch || restoreSpot != nil || restoringScroll { return }
                if model.messages[chatId]?.last?.senderId == model.myId && !reopeningHistory {
                    withAnimation(Motion.snappy) { proxy.scrollTo("bottom", anchor: .top) }
                } else if !atBottom {
                    newBelow += 1
                }
            }
            // плавающая дата сверху — видна, пока листаешь
            .overlay(alignment: .top) {
                if chatHeightClass != .compact {
                    FloatingDayPill(info: scrollInfo).padding(.top, 6).allowsHitTesting(false)
                }
            }
            // пролистали вверх — кнопка «вниз», к последним сообщениям; над ней — «к упоминанию»
            .overlay(alignment: .bottomTrailing) {
                MentionJumpButton(info: scrollInfo) { id in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    highlight = id
                }
                .padding(.trailing, 12).padding(.bottom, atBottom ? 10 : 64)
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: atBottom)
            }
            .overlay(alignment: .bottomTrailing) {
                if !atBottom {
                    Button {
                        withAnimation(Motion.snappy) { proxy.scrollTo("bottom", anchor: .top) }
                        newBelow = 0
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Theme.text)
                            .frame(width: 46, height: 46)
                            .lumoGlass(Circle(), interactive: true)
                            .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
                            .overlay(alignment: .top) {
                                if newBelow > 0 {
                                    Text(newBelow > 99 ? "99+" : String(newBelow))
                                        .font(.system(size: 11, weight: .bold)).foregroundColor(.white)
                                        .padding(.horizontal, 6).frame(minWidth: 20, minHeight: 20)
                                        .background(Capsule().fill(Theme.accent))
                                        .offset(y: -10)
                                }
                            }
                    }
                    .buttonStyle(BouncyButtonStyle(drop: true))
                    .padding(.trailing, 12).padding(.bottom, 10)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .onChange(of: highlight) { id in
                guard let id = id else { return }
                restoreSpot = nil
                withAnimation(Motion.snappy) { proxy.scrollTo(id, anchor: .center) }
                Task { try? await Task.sleep(nanoseconds: 1_600_000_000); if highlight == id && !showSearch { highlight = nil } }
            }
        })
    }

    @State private var restoreSpot: ChatScrollSpot?
    @State private var restoringScroll = false
    private func tryRestore(_ proxy: ScrollViewProxy) {
        guard let spot = restoreSpot else { return }
        guard let id = spot.id else { restoreSpot = nil; return }
        let list = model.messages[chatId] ?? []
        guard feed.contains(where: { $0.id == id }) else { return }
        restoreSpot = nil
        restoringScroll = true
        DispatchQueue.main.async {
            guard model.pendingJump == nil, highlight == nil else { restoringScroll = false; return }
            var tx = Transaction(); tx.disablesAnimations = true
            withTransaction(tx) { proxy.scrollTo(id, anchor: UnitPoint(x: 0.5, y: spot.anchor)) }
            let fresh = list.filter { $0.id > id && $0.senderId != model.myId }.count
            if fresh > 0 { newBelow = fresh }
            restoringScroll = false
        }
    }

    /// непрочитанные сообщения, где упомянули меня (@юзернейм)
    @State private var mentionsSince: Date?
    private func refreshMentions() {
        guard let me = model.myId, let u = model.me?.username, !u.isEmpty else { return }
        if mentionsSince == nil { mentionsSince = chat?.lastReadAt ?? Date() }
        let since = mentionsSince ?? Date()
        let tag = "@" + u.lowercased()
        let ids = (model.messages[chatId] ?? [])
            .filter { $0.senderId != me && !$0.deleted && $0.createdAt > since && ($0.body ?? "").lowercased().contains(tag) }
            .map { $0.id }
        scrollInfo.setMentions(ids)
    }

    private func joinGroupCall(video: Bool) {
        guard !gcBusy else { return }
        gcBusy = true
        Task {
            await GroupCalls.shared.start(chatId, video: video)
            gcBusy = false
        }
    }

    private func pinnedBar(_ pid: Int) -> some View {
        let pm = model.findMessage(pid, in: chatId)
        return HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(Theme.accent).frame(width: 3, height: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text("Закреплённое сообщение").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.a2)
                Text(pm?.preview ?? "Сообщение").font(.system(size: 13.5)).foregroundColor(Theme.text).lineLimit(1)
            }
            Spacer()
            if chat?.isPrivate == true || chat?.isAdmin == true {
                Button { Task { await model.pin(nil, in: chatId) } } label: {
                    Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundColor(Theme.muted).frame(width: 30, height: 30)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(Theme.panel)
        .onTapGesture {
            if (model.messages[chatId] ?? []).contains(where: { $0.id == pid }) { highlight = pid }
            else { model.say(pm?.preview ?? "Сообщение") }
        }
    }

    private func loadOlder() {
        guard initialHistoryReady, !loadingOlder, !jumpingSearch else { return }
        loadingOlder = true
        Task {
            await model.loadMessages(chatId, older: true)
            loadingOlder = false
        }
    }

    // MARK: - шапка и меню

    // MARK: верхняя панель «жидкое стекло», как в Telegram: «назад» с числом непрочитанных, имя по центру, аватар справа
    private var otherUnread: Int { model.chats.filter { !$0.muted && $0.id != chatId }.reduce(0) { $0 + $1.unread } }

    private func openInlineSearch() {
        guard !showSearch else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(reducedMotion ? nil : .easeInOut(duration: 0.22)) { showSearch = true }
    }
    private var inlineSearchHeader: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundColor(Theme.muted)
                TextField("Поиск в чате", text: $searchQuery)
                    .focused($searchFocus).submitLabel(.search).foregroundColor(Theme.text)
                if !searchQuery.isEmpty {
                    Button { searchQuery = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(Theme.muted).frame(width: 32, height: 36).contentShape(Rectangle()) }
                        .accessibilityLabel("Очистить поиск")
                }
            }.padding(.horizontal, 14).frame(height: 46).lumoGlass(Capsule())
            Button { withAnimation(.easeInOut(duration: 0.2)) { showSearch = false } } label: {
                Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                    .frame(width: 46,height: 46).lumoGlass(Circle(), interactive: true)
            }.buttonStyle(BouncyButtonStyle(glass: false)).accessibilityLabel("Закрыть поиск")
        }.padding(.horizontal, 12).padding(.vertical, 5)
    }
    private var inlineSearchBar: some View {
        HStack(spacing: 12) {
            if searchingHistory || jumpingSearch { ProgressView() }
            Text(searchingHistory ? "Поиск…" : searchQuery.isEmpty ? "Введите слово или фразу" : searchHits.isEmpty ? "Ничего не найдено" : "\(searchIndex + 1) из \(searchHits.count)")
                .font(.subheadline).foregroundColor(Theme.muted).lineLimit(1)
            Spacer()
            ForEach([-1, 1], id: \.self) { step in
                Button { searchIndex += step; jumpToSearchHit() } label: {
                    Image(systemName: step < 0 ? "chevron.up" : "chevron.down").font(.system(size: 16, weight: .semibold))
                        .frame(width: 42,height: 42).lumoGlass(Circle(), interactive: true)
                }.disabled(searchingHistory || jumpingSearch || searchIndex + step < 0 || searchIndex + step >= searchHits.count)
            }
        }.padding(.horizontal, 14).padding(.vertical, 5).background(Theme.panel)
    }
    @MainActor private func runInlineSearch() async {
        searchJumpTask?.cancel(); jumpingSearch = false
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        searchHits = []; searchIndex = 0; highlight = nil
        guard showSearch, !q.isEmpty else { searchingHistory = false; return }
        searchingHistory = true
        do { try await Task.sleep(nanoseconds: 300_000_000) } catch { return }
        let hits = await model.searchMessages(chatId, q)
        guard !Task.isCancelled, showSearch, q == searchQuery.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        searchHits = hits; searchingHistory = false
        jumpToSearchHit()
    }
    private func jumpToSearchHit() {
        guard searchHits.indices.contains(searchIndex) else { return }
        let id = searchHits[searchIndex].id
        searchJumpTask?.cancel()
        searchJumpTask = Task { @MainActor in
            jumpingSearch = true
            defer { if !Task.isCancelled { jumpingSearch = false } }
            while showSearch && !Task.isCancelled && !(model.messages[chatId] ?? []).contains(where: { $0.id == id }) {
                guard model.hasMore[chatId] == true else { break }
                let before = model.messages[chatId]?.count ?? 0
                await model.loadMessages(chatId, older: true)
                if model.messages[chatId]?.count == before { break }
            }
            guard !Task.isCancelled, showSearch else { return }
            if (model.messages[chatId] ?? []).contains(where: { $0.id == id }) { highlight = id }
            else { model.say("Сообщение не удалось загрузить") }
        }
    }

    private var glassHeader: some View {
        let saved = chat?.isPrivate == true && chat?.peerId == model.myId
        return ZStack {
            HStack(spacing: 8) {
                if selecting {
                    Button { endSelecting() } label: { Image(systemName: "xmark").font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.text).frame(width: 46, height: 46).lumoGlass(Circle(), interactive: true) }.accessibilityLabel("Отменить выбор")
                } else if pushed {
                    Button { if peek { onPeekClose() } else { dismissChat() } } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold))
                            let n = otherUnread
                            if n > 0 {
                                Text(n > 99999 ? "99999+" : "\(n)").font(.system(size: 15, weight: .semibold)).monospacedDigit()
                                    .foregroundColor(Theme.bg)
                                    .padding(.horizontal, 8).frame(minWidth: 26, minHeight: 26)
                                    .background(Capsule().fill(Theme.text))
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .foregroundColor(Theme.text)
                        .padding(.leading, 12).padding(.trailing, otherUnread > 0 ? 8 : 14).frame(height: 46)
                        .contentShape(Capsule())
                        .lumoGlass(Capsule(), interactive: true)
                    }
                    .buttonStyle(BouncyButtonStyle(glass: false))
                }
                Spacer(minLength: 0)
                centerPill.layoutPriority(1)
                Spacer(minLength: 0)
                if !selecting {
                    if let c = chat, c.type == "group" {
                        Menu {
                            Button { joinGroupCall(video: false) } label: { Label("Групповой звонок", systemImage: "phone") }
                            Button { joinGroupCall(video: true) } label: { Label("Групповой видеозвонок", systemImage: "video") }
                        } label: {
                            Image(systemName: gcBusy ? "hourglass" : "phone.fill").font(.system(size: 17, weight: .semibold))
                                .foregroundColor(Theme.text).frame(width: 46, height: 46)
                                .lumoGlass(Circle(), interactive: true)
                        }
                    }
                    // звонок и видео — в одной стеклянной капсуле, на прежнем месте
                    if !isBotChat, let c = chat, c.isPrivate, c.peerId != model.myId, model.peerBlockText(c.peerId) == nil {
                        HStack(spacing: 0) {
                            Button { calls.startCall(chat: c, video: false) } label: {
                                Image(systemName: "phone.fill").font(.system(size: 17, weight: .semibold))
                                    .frame(width: 38, height: 46).contentShape(Rectangle())
                            }
                            Button { calls.startCall(chat: c, video: true) } label: {
                                Image(systemName: "video.fill").font(.system(size: 17, weight: .semibold))
                                    .frame(width: 38, height: 46).contentShape(Rectangle())
                            }
                        }
                        .buttonStyle(BouncyButtonStyle())
                        .foregroundColor(Theme.text)
                        .padding(.horizontal, 4)
                        .lumoGlass(Capsule(), interactive: true)
                    }
                }
            }
        }
        .padding(.horizontal, 12).padding(.top, 2).padding(.bottom, 6)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: otherUnread)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: selecting)
    }

    /// фото, имя и статус — отдельная стеклянная «пилюля» по центру
    private var centerPill: some View {
        let saved = chat?.isPrivate == true && chat?.peerId == model.myId
        return Group {
        if selecting {
            Text(selected.isEmpty ? "Выберите сообщения" : "Выбрано: \(selected.count)")
                .font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text).lineLimit(1)
                .padding(.horizontal, 22).frame(height: 46)
                .background(Theme.panel, in: Capsule())
        } else {
            HStack(spacing: 9) {
                    if chat?.isSystemLumo == true { LumoSystemAvatar(size: 34) } else { AvatarView(name: chat?.displayName ?? "", url: chat?.displayAvatar, color: chat?.displayColor ?? 0, size: 34,
                               online: chat?.isPrivate == true && !saved && model.isOnline(chat?.peerId),
                               icon: chat?.isSystemLumo == true ? "shield.checkered" : (saved ? "bookmark.fill" : nil),
                               storyUid: chat?.isPrivate == true && !saved ? chat?.peerId : nil) }
                    titleLines
                }
                    .padding(.leading, 6).padding(.trailing, 14).frame(minHeight: 46)
                    .contentShape(Capsule())
                    .lumoGlass(Capsule(), interactive: true)
            .profileSource(profileSpace)
            .onTapGesture { if peek { onPeekExpand() } else { showInfo = true } }
            .onLongPressGesture(minimumDuration: 0.38) { openInlineSearch() }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: Text("Открыть профиль")) { if peek { onPeekExpand() } else { showInfo = true } }
            .accessibilityAction(named: Text("Поиск по чату")) { openInlineSearch() }
        }
    }
    }

    private var titleLines: some View {
        let saved = chat?.isPrivate == true && chat?.peerId == model.myId
        return VStack(alignment: .center, spacing: 0) {
                HStack(spacing: 4) {
                    Text(saved ? "Избранное" : (chat?.displayName ?? "")).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text).lineLimit(1)
                    if chat?.isPrivate == true { NameBadges(bot: chat?.peerBot == true || (chat?.peerId.flatMap { model.profiles[$0]?.isBot } ?? false), premium: chat?.peerPremium == true || (chat?.peerId.flatMap { model.profiles[$0]?.premium } ?? false), emoji: chat?.peerId.flatMap { model.profiles[$0]?.emojiStatus }, verified: chat?.peerVerified == true || (chat?.peerId.flatMap { model.profiles[$0]?.verified } ?? false)) }
                    else if chat?.isSystemLumo == true { Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.a1).font(.caption) }
                    else if chat?.isPrivate == false, chat?.peerVerified == true { NameBadges(bot: false, premium: false, verified: true, kind: chat?.isChannel == true ? "канал" : "группа") }
                    if chat?.isPrivate == true && !saved && chat?.peerBot != true { StreakHeaderButton(chatId: chatId) { streakOpen = true } }
                }
                if let n = model.netStatus {
                    HStack(spacing: 5) {
                        ProgressView().scaleEffect(0.6).frame(width: 12, height: 12)
                        Text(n).font(.system(size: 12.5)).foregroundColor(Theme.muted).lineLimit(1)
                    }
                } else if let t = model.typingText(chatId) {
                    Text(t).font(.system(size: 12.5, weight: .semibold)).foregroundColor(Theme.a2).lineLimit(1)
                        .id(t).transition(.statusSwap)
                } else if chat?.isPrivate == true, let pd = dnd.peer(chat?.peerId) {
                    // собеседник в режиме «Не беспокоить»
                    HStack(spacing: 4) {
                        Image(systemName: DNDStore.icon(pd.text)).font(.system(size: 11, weight: .semibold))
                        Text(DNDStore.peerLine(pd)).font(.system(size: 12.5, weight: .semibold)).lineLimit(1)
                    }.foregroundColor(Color(hex: 0x8c6cff))
                } else {
                    Text(status).font(.system(size: 12.5)).foregroundColor(model.isOnline(chat?.peerId) && chat?.isPrivate == true ? Theme.a2 : Theme.muted).lineLimit(1)
                        .transition(.statusSwap)
                }
            }
            .animation(.easeInOut(duration: 0.28), value: model.typingText(chatId))
    }

    private var header: some View {
        HStack(spacing: 9) {
            let saved = chat?.isPrivate == true && chat?.peerId == model.myId
            AvatarView(name: chat?.displayName ?? "", url: chat?.displayAvatar, color: chat?.displayColor ?? 0, size: 40,
                       online: chat?.isPrivate == true && !saved && model.isOnline(chat?.peerId),
                       icon: chat?.isSystemLumo == true ? "shield.checkered" : (saved ? "bookmark.fill" : nil),
                       storyUid: chat?.isPrivate == true && !saved ? chat?.peerId : nil)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text(saved ? "Избранное" : (chat?.displayName ?? "")).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text).lineLimit(1)
                    if chat?.isPrivate == true { NameBadges(bot: chat?.peerBot == true || (chat?.peerId.flatMap { model.profiles[$0]?.isBot } ?? false), premium: chat?.peerPremium == true || (chat?.peerId.flatMap { model.profiles[$0]?.premium } ?? false), emoji: chat?.peerId.flatMap { model.profiles[$0]?.emojiStatus }, verified: chat?.peerVerified == true || (chat?.peerId.flatMap { model.profiles[$0]?.verified } ?? false)) }
                    else if chat?.isSystemLumo == true { Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.a1).font(.caption) }
                    else if chat?.isPrivate == false, chat?.peerVerified == true { NameBadges(bot: false, premium: false, verified: true, kind: chat?.isChannel == true ? "канал" : "группа") }
                    if chat?.isPrivate == true && !saved && chat?.peerBot != true { StreakHeaderButton(chatId: chatId) { streakOpen = true } }
                }
                if let n = model.netStatus {
                    HStack(spacing: 5) {
                        ProgressView().scaleEffect(0.6).frame(width: 12, height: 12)
                        Text(n).font(.system(size: 12.5)).foregroundColor(Theme.muted).lineLimit(1)
                    }
                } else if let t = model.typingText(chatId) {
                    Text(t).font(.system(size: 12.5, weight: .semibold)).foregroundColor(Theme.a2).lineLimit(1)
                        .id(t).transition(.statusSwap)
                } else if chat?.isPrivate == true, let pd = dnd.peer(chat?.peerId) {
                    // собеседник в режиме «Не беспокоить»
                    HStack(spacing: 4) {
                        Image(systemName: DNDStore.icon(pd.text)).font(.system(size: 11, weight: .semibold))
                        Text(DNDStore.peerLine(pd)).font(.system(size: 12.5, weight: .semibold)).lineLimit(1)
                    }.foregroundColor(Color(hex: 0x8c6cff))
                } else {
                    Text(status).font(.system(size: 12.5)).foregroundColor(model.isOnline(chat?.peerId) && chat?.isPrivate == true ? Theme.a2 : Theme.muted).lineLimit(1)
                        .transition(.statusSwap)
                }
            }
            .animation(.easeInOut(duration: 0.28), value: model.typingText(chatId))
            Spacer(minLength: 0)
        }
        .frame(maxWidth: 230, alignment: .leading)
    }

    private var status: String {
        guard let c = chat else { return "" }
        if c.isSystemLumo { return "Системное уведомление" }
        if c.isPrivate {
            if c.peerId == model.myId { return "заметки и сохранённое" }
            if let b = model.peerBlockText(c.peerId), model.profiles[c.peerId ?? ""]?.banned == true { return b.lowercased() }
            return c.peerBot ? "бот" : model.lastSeenText(c.peerId, fallback: c.peerLastSeen)
        }
        let n = c.membersCount
        return c.isChannel ? "\(n) " + plural(n, "подписчик", "подписчика", "подписчиков") : "\(n) " + plural(n, "участник", "участника", "участников")
    }

    private var menu: some View {
        Menu {
            Button { openInlineSearch() } label: { Label("Поиск по чату", systemImage: "magnifyingglass") }
            if let c = chat {
                Button { Task { await model.setMuted(c.id, !c.muted) } } label: {
                    Label(c.muted ? "Включить уведомления" : "Без звука", systemImage: c.muted ? "bell" : "bell.slash")
                }
                Button { Task { await model.setPinned(c.id, !c.pinned) } } label: {
                    Label(c.pinned ? "Открепить чат" : "Закрепить чат", systemImage: c.pinned ? "pin.slash" : "pin")
                }
                if model.isPremium && !c.isSystemLumo { Button { model.premium { showBubSheet = true } } label: { Label("Цвет сообщений", systemImage: "paintpalette") } }
                if model.isPremium && !c.isChannel && !c.isSystemLumo {
                    Button { model.premium { showWall = true } } label: { Label("Изменить обои ★", systemImage: "photo.artframe") }
                }
                if model.isPremium, !c.isChannel, c.isPrivate || c.isAdmin {
                    let on = prot.map[c.id] == true
                    Button {
                        if on { Task { await prot.set(c.id, false) } } else { model.premium { Task { await prot.set(c.id, true) } } }
                    } label: { Label(on ? "Разрешить пересылку и скриншоты" : "Запретить пересылку и скриншоты ★", systemImage: "shield.lefthalf.filled") }
                }
                if !c.isSystemLumo { Button { confirmClear = true } label: { Label("Очистить историю", systemImage: "eraser") } }
                if c.isPrivate, let p = c.peerId, p != model.myId {
                    let blocked = model.blockedByMe.contains(p)
                    if model.isBotUser(p) {
                        Button(role: blocked ? nil : .destructive) { Task { await model.setBotStopped(p, chatId: c.id, !blocked) } } label: {
                            Label(blocked ? "Перезапустить бота" : "Остановить бота", systemImage: blocked ? "play.fill" : "stop.fill")
                        }
                    } else {
                        Button(role: blocked ? nil : .destructive) { Task { await model.setBlocked(p, !blocked) } } label: {
                            Label(blocked ? "Разблокировать" : "Заблокировать", systemImage: blocked ? "lock.open" : "hand.raised")
                        }
                    }
                    Button { reporting = ReportTarget(user: p, chat: c.id, message: nil) } label: {
                        Label("Пожаловаться", systemImage: "exclamationmark.bubble")
                    }
                }
                if !c.isPrivate {
                    Button { reporting = ReportTarget(user: nil, chat: c.id, message: nil) } label: {
                        Label("Пожаловаться", systemImage: "exclamationmark.bubble")
                    }
                }
                if !c.isSystemLumo { Button(role: .destructive) { deleting = c } label: { Label(c.deleteTitle, systemImage: c.deleteIcon) } }
            }
        } label: { Image(systemName: "ellipsis.circle") }
    }

    private var blockedText: String? {
        guard let c = chat else { return nil }
        if c.isPrivate { return model.peerBlockText(c.peerId) }
        return nil
    }
}

func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
    let n10 = n % 10, n100 = n % 100
    if n100 >= 11 && n100 <= 14 { return many }
    if n10 == 1 { return one }
    if n10 >= 2 && n10 <= 4 { return few }
    return many
}

// MARK: - поле ввода

struct ComposerView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.lumoPeekMode) private var peekMode
    let chatId: String
    @Binding var text: String
    @Binding var reply: Message?
    @Binding var editing: Message?
    let blockedText: String?

    @StateObject private var rec = VoiceRecorder()
    @State private var picks: [PhotosPickerItem] = []
    @State private var showPhotos = false
    @State private var showAttach = false
    @State private var sendLumensTo: LumenTarget?
    @State private var flowGiftTarget: GiftTarget?
    @State private var urgentOn = false
    @State private var showCapsule = false
    @State private var showGames = false
    @ObservedObject private var dndStore = DNDStore.shared
    /// собеседник в «Не беспокоить» и разрешает мне срочные
    private var canUrgent: Bool {
        guard let c = model.chat(chatId), c.isPrivate, let p = dndStore.peer(c.peerId) else { return false }
        return p.urgentOK
    }

    /// Собеседник, которому можно отправить люмены (личный чат с человеком, не с ботом и не «Избранное»)
    private var lumensPeer: String? {
        guard let c = model.chat(chatId), c.isPrivate, let pid = c.peerId, pid != model.myId,
              !(c.peerBot || (model.profiles[pid]?.isBot ?? false)) else { return nil }
        return pid
    }
    @State private var showFiles = false
    @State private var showCamera = false
    @State private var showStickers = false
    @State private var showSchedule = false
    @State private var showScheduled = false
    @State private var scheduleText = ""
    var onSendMenu: () -> Void = {}

    /// остановленный мной бот — вместо поля ввода кнопка «Перезапустить»
    private var stoppedBot: String? {
        guard let c = model.chat(chatId), c.isPrivate, let pid = c.peerId, model.isBotUser(pid), model.blockedByMe.contains(pid) else { return nil }
        return pid
    }

    private var needStart: Bool {
        guard let c = model.chat(chatId), c.isPrivate else { return false }
        let bot = c.peerBot || (c.peerId.flatMap { model.profiles[$0]?.isBot } ?? false)
        return bot && !(model.messages[chatId] ?? []).contains { $0.senderId == model.myId }
    }
    @State private var videoMode = false
    private var recordingModeKey: String { "lm.recordMode.\(model.myId ?? "").\(chatId)" }
    @State private var dragX: CGFloat = 0
    @GestureState private var fingerDown = false
    @State private var pendingRecording: Task<Void, Never>?
    @State private var didHold = false
    @State private var holding = false
    private func resetHold() {
        pendingRecording?.cancel()
        pendingRecording = nil
        holding = false
        dragX = 0
        dragY = 0
    }

    private func interruptHold() {
        guard holding else { return }
        resetHold()
        if rec.recording && !voiceLocked { rec.cancel() }
        let video = NoteRec.shared
        if video.active && !video.locked { video.cancel() }
    }
    @State private var voiceLocked = false
    @State private var dragY: CGFloat = 0
    @State private var levels: [CGFloat] = []
    @State private var bigEdit = false
    @State private var focused = false
    @State private var kbRestore = false

    var body: some View {
        VStack(spacing: 0) {
            if model.chat(chatId)?.isSystemLumo == true {
                LumoSystemCodePanel().id(chatId)
            } else if let c = model.chat(chatId), c.isChannel, !c.canPost {
                Button { Task { await model.setMuted(c.id, !c.muted) } } label: {
                    HStack(spacing: 8) {
                        Image(systemName: c.muted ? "bell.fill" : "bell.slash.fill")
                        Text(c.muted ? "Включить звук" : "Убрать звук")
                    }
                    .font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.a1)
                    .frame(maxWidth: .infinity).frame(height: 50).contentShape(Rectangle())
                }
                .buttonStyle(BouncyButtonStyle())
                .background(Theme.panel)
            } else if let pid = stoppedBot {
                Button { Task { await model.setBotStopped(pid, chatId: chatId, false) } } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                        Text("ПЕРЕЗАПУСТИТЬ БОТА")
                    }
                    .font(.system(size: 16, weight: .heavy)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 48).background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(10)
            } else if let b = blockedText {
                Text(b).font(.subheadline.weight(.semibold)).foregroundColor(Theme.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(14)
                    .background(Theme.panel)
            } else if needStart {
                Button { Task { _ = await model.send(chatId: chatId, kind: "text", body: "/start") } } label: {
                    Text("НАЧАТЬ").font(.system(size: 16, weight: .heavy)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 48).background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(10)
            } else {
                if let r = reply ?? editing { context(r) }
                HStack(alignment: .bottom, spacing: 6) {
                    if rec.recording {
                        if voiceLocked {
                            Button { rec.cancel(); voiceLocked = false } label: {
                                Image(systemName: "trash").font(.system(size: 19, weight: .semibold))
                                    .foregroundColor(Theme.danger).frame(width: 40, height: 44)
                            }
                        }
                        recordingBar
                    } else {
                        miniAppLauncher
                        Button { focused = false; showAttach = true } label: {
                            Image(systemName: "paperclip").font(.system(size: 20, weight: .semibold))
                                .foregroundColor(Theme.text).frame(width: 44, height: 44)
                                .lumoGlass(Circle(), interactive: true)
                        }
                        .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                        .sheet(item: $sendLumensTo) { t in SendLumensSheet(userId: t.id).environmentObject(model) }
                        .sheet(item: $flowGiftTarget) { t in GiftShopSheet(user: t.id).environmentObject(model) }
                        .sheet(isPresented: $showAttach) {
                            AttachSheet(canLumens: lumensPeer != nil, chatId:chatId,
                                        onSend: { parts, cap in
                                            let r = reply?.id
                                            reply = nil
                                            model.sendAlbum(chatId: chatId, parts: parts, caption: cap, replyTo: r)
                                        },
                                        onFile: { sendFile($0) },
                                        onPost: { kind, body, media, meta in
                                            let r = reply?.id
                                            reply = nil
                                            Task { _ = await model.send(chatId: chatId, kind: kind, body: body, media: media, meta: meta, replyTo: r) }
                                        },
                                        onData: { d, ext, name in
                                            model.sendMedia(chatId: chatId, kind: "file", data: d, ext: ext, contentType: "application/pdf",
                                                            meta: ["name": name, "size": d.count])
                                        },
                                        onAction: { a in
                                            switch a {
                                            case "camera": showCamera = true
                                            case "note": startNote(locked: true)
                                            case "lumens": if let p = lumensPeer { sendLumensTo = LumenTarget(id: p) }
                                            case "gifts": if let p = lumensPeer { flowGiftTarget = GiftTarget(id: p) }
                                            case "capsule": showCapsule = true
                                            case "games":
                                                if model.chat(chatId)?.type == "channel" { model.say("Игры доступны в личных чатах и группах") } else { showGames = true }
                                            default: break
                                            }
                                        })
                            .environmentObject(model)
                        }
                        HStack(alignment: .bottom, spacing: 4) {
                            ComposerField(text: $text, focused: $focused, placeholder: Lang.tr("Сообщение"),
                                          textColor: UIColor(Theme.text), tint: UIColor(Theme.a1), placeholderColor: UIColor(Theme.muted))
                                .padding(.leading, 16)
                                .onChange(of: text) { t in if !peekMode && !t.isEmpty { model.userTyping(chatId) } }
                            if text.count > 160 || text.filter({ $0 == "\n" }).count >= 3 {
                                // длинный текст — открыть на весь экран
                                Button { bigEdit = true } label: {
                                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                                        .font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.muted)
                                        .frame(width: 30, height: 44)
                                }
                                .transition(.scale.combined(with: .opacity))
                                .sheet(isPresented: $bigEdit) { BigComposer(text: $text) }
                            }
                            if canUrgent && editing == nil {
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { urgentOn.toggle() }
                                    if urgentOn { model.say("Срочное сообщение придёт со звуком, даже в «Не беспокоить». Можно одно в сутки") }
                                } label: {
                                    Image(systemName: urgentOn ? "bolt.fill" : "bolt")
                                        .font(.system(size: 19, weight: .semibold))
                                        .foregroundColor(urgentOn ? Color(hex: 0xff8a1a) : Theme.muted)
                                        .scaleEffect(urgentOn ? 1.15 : 1)
                                        .frame(width: 34, height: 44)
                                }
                            }
                            Button { showStickers.toggle(); if showStickers { focused = false } } label: {
                                Image(systemName: showStickers ? "keyboard" : "face.smiling")
                                    .font(.system(size: 20)).foregroundColor(Theme.muted)
                                    .frame(width: 40, height: 44)
                            }
                        }
                        .buttonStyle(BouncyButtonStyle(drop: true))
                        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !rec.recording {
                        Image(systemName: editing != nil ? "checkmark" : (urgentOn && canUrgent ? "bolt.fill" : "arrow.up"))
                            .font(.system(size: 17, weight: .heavy)).foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(urgentOn && canUrgent && editing == nil
                                ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xffb020), Color(hex: 0xff4d3d)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(Theme.accent)))
                            .modifier(SendDrop(send: { sendText() }, menu: {
                                if editing == nil { UIImpactFeedbackGenerator(style: .medium).impactOccurred(); onSendMenu() }
                            }))
                            .accessibilityLabel(editing != nil ? "Сохранить" : "Отправить")
                    } else if rec.recording && voiceLocked {
                        Button { finishVoice() } label: {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 17, weight: .heavy)).foregroundColor(.white)
                                .frame(width: 44, height: 44).background(Circle().fill(Theme.accent))
                        }
                        .buttonStyle(BouncyButtonStyle(drop: true, glass: true))
                    } else {
                        recordButton
                    }
                }
                .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 8)
                if showStickers && !rec.recording {
                    StickerPanel(onEmoji: { text += $0 }, onSticker: { s in
                        let r = reply?.id
                        reply = nil
                        Task { await model.send(chatId: chatId, kind: "sticker", body: s, replyTo: r) }
                    }, onAnim: { e in
                        model.premium {
                            let r = reply?.id
                            reply = nil
                            Task { await model.send(chatId: chatId, kind: "sticker", body: e, meta: ["anim": true], replyTo: r) }
                        }
                    })
                    .frame(height: 260)
                }
            }
        }
        .lumoBarBackground()
        .onChange(of: focused) { f in if f { showStickers = false } }
        // ответ (свайпом или из меню) или редактирование — сразу открываем клавиатуру
        .onChange(of: reply?.id) { id in if id != nil { focused = true } }
        .onChange(of: editing?.id) { id in if id != nil { focused = true } }
        // меню сообщения: клавиатура прячется, а после закрытия меню возвращается, если была открыта
        .onReceive(NotificationCenter.default.publisher(for: .lumoMenuOpen)) { _ in
            kbRestore = focused
            if focused { focused = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: .lumoMenuClose)) { _ in
            if kbRestore { kbRestore = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { focused = true } }
        }
        .sheet(isPresented: $showSchedule) {
            ScheduleSheet(chatId: chatId, text: scheduleText, replyTo: reply?.id) { text = ""; reply = nil }.environmentObject(model)
        }
        .sheet(isPresented: $showScheduled) { ScheduledListSheet(chatId: chatId).environmentObject(model) }
        .sheet(isPresented: $showCapsule) { CapsuleComposeSheet(chatId: chatId, replyTo: reply?.id).environmentObject(model) }
        .sheet(isPresented: $showGames) { GamesSheet(chatId: chatId).environmentObject(model) }
        // «записывает голосовое/видео…» у собеседника
        .onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in reportActivity() }
        .onChange(of: rec.recording) { _ in reportActivity() }
        .onChange(of: fingerDown) { down in
            if !down { interruptHold() }
        }
        .onDisappear {
            interruptHold()
            if rec.recording { rec.cancel(); voiceLocked = false }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { img, video in
                if let i = img, let res = Media.jpeg(i) {
                    model.sendMedia(chatId: chatId, kind: "image", data: res.0, ext: "jpg", contentType: "image/jpeg", meta: ["w": res.1, "h": res.2])
                } else if let v = video, let d = try? Data(contentsOf: v) {
                    model.sendMedia(chatId: chatId, kind: "video", data: d, ext: v.pathExtension.isEmpty ? "mov" : v.pathExtension.lowercased(),
                                    contentType: "video/quicktime", meta: ["name": v.lastPathComponent, "size": d.count])
                }
            }
            .ignoresSafeArea()
        }
    }

    private var miniAppLauncher: AnyView {
        AnyView(Group {
        if let peer = model.chat(chatId)?.peerId,
           let menu = model.botMenus[peer], menu.count == 2 {
            Button {
                focused = false
                model.miniApp = MiniAppReq(botId: peer, url: nil)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "app")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Открыть").font(.system(size: 14, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 10).frame(height: 36)
                .background(Color(hex: 0x008BEE), in: Capsule())
                .padding(3).frame(height: 44)
                .lumoGlass(Capsule(), interactive: true)
            }
            .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
            .accessibilityLabel("Открыть мини-приложение " + menu[0])
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
        })
    }

    private func context(_ m: Message) -> some View {
        HStack(spacing: 10) {
            Image(systemName: editing != nil ? "pencil" : "arrowshape.turn.up.left.fill").foregroundColor(Theme.a2)
            VStack(alignment: .leading, spacing: 1) {
                Text(editing != nil ? "Редактирование" : "Ответ: " + model.displayName(m.senderId))
                    .font(.caption.weight(.bold)).foregroundColor(Theme.a2)
                Text(m.preview).font(.caption).foregroundColor(Theme.muted).lineLimit(1)
            }
            Spacer()
            Button {
                if editing != nil { text = "" }
                reply = nil
                editing = nil
            } label: { Image(systemName: "xmark").foregroundColor(Theme.muted).frame(width: 30, height: 30) }
        }
        .padding(.horizontal, 14).padding(.top, 8)
    }

    @State private var actSent = ""
    private func reportActivity() {
        guard !peekMode else { return }
        let act = rec.recording ? "voice" : (NoteRec.shared.active ? "video" : "")
        if !act.isEmpty { model.userTyping(chatId, act: act); actSent = act }
        else if !actSent.isEmpty { model.userTyping(chatId, act: "stop"); actSent = "" }
    }

    private var recordingBar: some View {
        VStack(spacing: 3) {
            HStack(spacing: 8) {
                Circle().fill(Theme.danger).frame(width: 8,height: 8).opacity(Int(rec.elapsed * 2) % 2 == 0 ? 1 : 0.3)
                Text(Fmt.duration(rec.elapsed)).font(.body.monospacedDigit()).fixedSize()
                GeometryReader { g in
                    let count = max(1, min(28,Int(g.size.width / 4.5)))
                    let visible = Array(levels.suffix(count))
                    HStack(spacing: 2) {
                        ForEach(Array(visible.enumerated()),id: \.offset) { _, l in
                            Capsule().fill(Theme.a1.opacity(0.85)).frame(width: 2.5,height: max(3,22*l))
                        }
                    }.frame(maxWidth: .infinity,maxHeight: .infinity,alignment: .trailing).clipped()
                }.frame(height: 24).layoutPriority(1)
            }
            HStack(spacing: 5) {
                if voiceLocked { Image(systemName: "lock.fill") }
                Text(voiceLocked ? "Запись без удержания" : dragX < -60 ? "Отпустите для отмены" : "‹ Влево — отмена")
                    .lineLimit(1).minimumScaleFactor(0.75)
            }.font(.caption).foregroundColor(dragX < -60 && !voiceLocked ? Theme.danger : Theme.muted)
                .frame(maxWidth: .infinity,minHeight: 16)
        }
        .padding(.horizontal, 12).padding(.vertical, 5)
        .frame(minHeight: 48)
        .background(Theme.panel,in: RoundedRectangle(cornerRadius: 22,style: .continuous))
        .onChange(of: rec.level) { l in
            levels.append(min(1,max(0.05,CGFloat(l)*1.6)))
            if levels.count > 60 { levels.removeFirst(levels.count-60) }
        }.onAppear { levels = [] }
    }

    /// Нажатие — переключить голосовое/кружок; удержание — сразу запись (вверх — без удержания, влево — отмена)
    private var recordButton: some View {
        Image(systemName: videoMode ? "video.fill" : "mic.fill")
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 44, height: 44)
            .lumoGlass(Circle(), interactive: true, tint: rec.recording ? Theme.danger : Theme.a1)
            .modifier(RecordingDrop(held: holding && !voiceLocked,
                                    level: rec.recording ? CGFloat(rec.level) : 0,
                                    dx: dragX, dy: dragY))
            .overlay(alignment: .top) {
                // замок над кнопкой: вести палец вверх — запись без удержания
                if rec.recording && !voiceLocked {
                    VStack(spacing: 4) {
                        Image(systemName: dragY < -50 ? "lock.fill" : "lock.open.fill").font(.system(size: 15, weight: .semibold))
                        Image(systemName: "chevron.up").font(.system(size: 11, weight: .bold)).opacity(0.6)
                    }
                    .foregroundColor(dragY < -50 ? Theme.a1 : Theme.text)
                    .frame(width: 40, height: 66)
                    .background(Theme.panel, in: Capsule())
                    .offset(y: -86 + max(-30, min(0, dragY * 0.35)))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .allowsHitTesting(false)
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: rec.recording)
            .onAppear { videoMode = UserDefaults.standard.bool(forKey: recordingModeKey) }
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($fingerDown) { _, down, _ in down = true }
                    .onChanged { v in
                        dragX = v.translation.width
                        dragY = v.translation.height
                        let note = NoteRec.shared
                        if note.active && !note.locked {
                            note.dragX = v.translation.width
                            note.dragY = v.translation.height
                            if v.translation.height < -120 { note.lock() }
                        }
                        if rec.recording && !voiceLocked && v.translation.height < -120 {
                            voiceLocked = true
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                        guard !holding else { return }
                        holding = true
                        didHold = false
                        pendingRecording = Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 145_000_000)
                            guard holding, !Task.isCancelled else { return }
                            didHold = true
                            if videoMode { startNote(locked: false); return }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            voiceLocked = false
                            let ok = await rec.start()
                            guard !Task.isCancelled else { return }
                            if !ok { model.say("Нет доступа к микрофону — разрешите его в Настройках iPhone") }
                            if holding && dragY < -120 && !voiceLocked { voiceLocked = true; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                            if !holding && !voiceLocked { rec.cancel() }
                        }
                    }
                    .onEnded { v in
                        guard holding else { return }
                        resetHold()
                        let cancel = v.translation.width < -60
                        let note = NoteRec.shared
                        if note.active {
                            if note.locked { return }
                            note.cancel()
                            return
                        }
                        if !rec.recording {
                            if !didHold && abs(v.translation.width) < 10 && abs(v.translation.height) < 10 {
                                withAnimation(Motion.snappy) { videoMode.toggle() }
                                UserDefaults.standard.set(videoMode, forKey: recordingModeKey)
                                model.say(videoMode ? "Удерживайте, чтобы записать кружок" : "Удерживайте, чтобы записать голосовое")
                            }
                            return
                        }
                        if voiceLocked { return }
                        if cancel { rec.cancel(); return }
                        finishVoice()
                    }
            )
    }

    private func startNote(locked: Bool) {
        videoMode = true
        UserDefaults.standard.set(true,forKey: recordingModeKey)
        focused = false
        showStickers = false
        let r = reply?.id
        reply = nil
        Task { guard locked || holding else { return }; await NoteRec.shared.begin(chatId: chatId, replyTo: r, locked: locked || dragY < -120, initialDragY: dragY) }
    }

    private func finishVoice() {
        voiceLocked = false
        guard let res = rec.stop() else { return }
        if res.1 < 0.7 { return }
        UserDefaults.standard.set(false,forKey: recordingModeKey)
        sendVoice(res.0, res.1, res.2)
    }

    private func sendText(silent: Bool = false) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.7)
        text = ""
        if let e = editing {
            editing = nil
            if t != e.body { Task { await model.edit(e, text: t) } }
            return
        }
        let r = reply?.id
        reply = nil
        var meta: JSON = silent ? ["silent": true] : [:]
        if urgentOn && canUrgent { meta["urgent"] = true }
        urgentOn = false
        Task {
            await model.send(chatId: chatId, kind: "text", body: t, meta: meta, replyTo: r)
            if meta["urgent"] != nil, let p = model.chat(chatId)?.peerId { await dndStore.loadPeers([p]) }
        }
    }

    private func sendVoice(_ url: URL, _ dur: Double, _ wave: [Int]) {
        guard let data = try? Data(contentsOf: url) else { return }
        let r = reply?.id
        reply = nil
        model.sendMedia(chatId: chatId, kind: "voice", data: data, ext: "m4a", contentType: "audio/mp4",
                        meta: ["dur": max(1, Int(dur.rounded())), "wave": wave], replyTo: r, local: url)
    }

    private func sendFile(_ url: URL) {
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }
        guard let d = try? Data(contentsOf: url) else { model.say("Не удалось открыть файл"); return }
        if d.count > BigFile.limit(premium: model.isPremium) { model.say("Можно отправить файл до " + BigFile.limitText(premium: model.isPremium)); return }
        let ext = url.pathExtension.isEmpty ? "bin" : url.pathExtension.lowercased()
        let mime = UTType(filenameExtension: ext)?.preferredMIMEType ?? "application/octet-stream"
        model.sendMedia(chatId: chatId, kind: "file", data: d, ext: ext, contentType: mime,
                        meta: ["name": url.lastPathComponent, "size": d.count])
    }

    private func sendPicked(_ items: [PhotosPickerItem]) async {
        let caption = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var captionUsed = false
        for item in items {
            let isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) }
            guard let data = try? await item.loadTransferable(type: Data.self) else {
                model.say("Не удалось открыть файл")
                continue
            }
            if data.count > BigFile.limit(premium: model.isPremium) { model.say("Можно отправить файл до " + BigFile.limitText(premium: model.isPremium)); continue }
            let body: String? = (!captionUsed && !caption.isEmpty) ? caption : nil
            if body != nil { captionUsed = true; text = "" }
            let r = reply?.id
            reply = nil
            if isVideo {
                let type = item.supportedContentTypes.first { $0.conforms(to: .movie) }
                let ext = type?.preferredFilenameExtension ?? "mov"
                let mime = type?.preferredMIMEType ?? "video/quicktime"
                model.sendMedia(chatId: chatId, kind: "video", data: data, ext: ext, contentType: mime,
                                meta: ["name": "video." + ext, "size": data.count], body: body, replyTo: r)
            } else if let img = UIImage(data: data), let res = Media.jpeg(img) {
                model.sendMedia(chatId: chatId, kind: "image", data: res.0, ext: "jpg", contentType: "image/jpeg",
                                meta: ["w": res.1, "h": res.2], body: body, replyTo: r)
            }
        }
    }
}

/// Эмодзи (вставляются в текст) и стикеры (большие эмодзи отдельным сообщением), как на сайте
struct StickerPanel: View {
    let onEmoji: (String) -> Void
    let onSticker: (String) -> Void
    var onAnim: (String) -> Void = { _ in }
    @State private var tab = 0

    static let animated = ["😂", "🤣", "😍", "🥰", "😎", "🤩", "😜", "🥳", "😱", "😭", "😡", "🤯", "🔥", "❤️", "💖", "💯", "🎉", "✨", "⭐️", "👋", "👍", "👏", "🙏", "💪"]

    static let emoji = Array("😀😃😄😁😆😅😂🤣😊😇🙂😉😍🥰😘😋😛😜🤪🤗🤔🤨😐😏😒🙄😬😌😔😴😷🤒🤧🥵🥶😎🤓🧐😕😟😮😲😳🥺😢😭😱😖😣😞😓😩😫🥱😤😡😠🤬😈💀💩🤡👻👽🤖😺😹😻🙈🙉🙊💋💌💘💝💖💗💓💞💕❣️💔❤️🧡💛💚💙💜🤎🖤🤍💯💥💫💦💨🕳💬👋🤚🖐✋🖖👌🤌🤏✌️🤞🤟🤘🤙👈👉👆👇☝️👍👎✊👊🤛🤜👏🙌👐🤲🤝🙏💪🎉🎊🎁🔥⭐️🌟✨⚡️☀️🌙🌈❄️🍀🌹🌸🍕🍔🍟🍩🍰🎂☕️🍺🍷⚽️🏀🎮🎧🎵🚀✈️🚗🏠💡📱💻📷⏰✅❌❓❗️").map(String.init)

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                tabButton("Эмодзи", 0)
                tabButton("Стикеры", 1)
                tabButton("Анимации ★", 2)
            }
            .padding(6)
            ScrollView {
                if tab == 0 {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 6) {
                        ForEach(Array(Self.emoji.enumerated()), id: \.offset) { _, e in
                            Button { onEmoji(e) } label: { Text(e).font(.system(size: 28)) }
                        }
                    }
                    .padding(8)
                } else if tab == 2 {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                        ForEach(Self.animated, id: \.self) { e in
                            Button { onAnim(e) } label: { AnimatedEmoji(emoji: e, size: 46, tappable: false) }.buttonStyle(BouncyButtonStyle(drop: true))
                        }
                    }
                    .padding(10)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                        ForEach(stickerIds, id: \.self) { id in
                            Button { onSticker(stickerArtPrefix + id) } label: { StickerArtView(id: id, size: 54) }
                        }
                    }
                    .padding(10)
                    // наборы стикеров с сервера
                    ForEach(RemoteConfig.shared.packs) { p in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(p.name).font(.system(size: 13, weight: .bold)).foregroundColor(Theme.muted).padding(.horizontal, 14)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                                ForEach(p.items) { s in
                                    Button { onSticker(stickerImgPrefix + s.url.absoluteString) } label: { RemoteStickerView(url: s.url, size: 58) }
                                }
                            }
                            .padding(.horizontal, 10)
                        }
                        .padding(.bottom, 10)
                    }
                }
            }
        }
        .background(Theme.panel)
    }

    private func tabButton(_ t: String, _ i: Int) -> some View {
        Button { tab = i } label: {
            Text(t).font(.system(size: 14, weight: .bold))
                .padding(.horizontal, 16).padding(.vertical, 7)
                .foregroundColor(tab == i ? .white : Theme.muted)
                .background(Capsule().fill(tab == i ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.panel2)))
        }
        .buttonStyle(BouncyButtonStyle())
    }
}

/// Системная камера: снять фото или видео
struct CameraPicker: UIViewControllerRepresentable {
    let done: (UIImage?, URL?) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        if UIImagePickerController.isSourceTypeAvailable(.camera) { p.sourceType = .camera }
        p.mediaTypes = ["public.image", "public.movie"]
        p.videoMaximumDuration = 300
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ p: CameraPicker) { parent = p }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let img = info[.originalImage] as? UIImage
            let url = info[.mediaURL] as? URL
            parent.done(img, url)
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

/// Пункт меню сообщения
struct MsgAction {
    let title: String
    let icon: String
    var destructive = false
    var separated = false
    let run: () -> Void
}

/// Сообщения для пересылки (одно или несколько)
struct ForwardBatch: Identifiable {
    let id = UUID()
    let messages: [Message]
}


/// Платные сообщения: цена для меня и кнопка «отключить для этого пользователя» у получателя
struct PaidBar: View {
    @EnvironmentObject var model: AppModel
    let chat: ChatItem?
    let chatId: String
    @State private var price = 0
    var body: some View {
        Group {
            if let peer = chat?.peerId, chat?.isPrivate == true, peer != model.myId {
                let paidIn = (model.messages[chatId] ?? []).filter { $0.senderId == peer && (($0.meta.int("paid")) ?? 0) > 0 }
                let show = !model.isContact(peer) && !paidIn.isEmpty
                VStack(spacing: 0) {
                    if price > 0 && !show {
                        HStack(spacing: 8) {
                            LumenGem(size: 18)
                            Text("Каждое сообщение этому пользователю стоит \(price) \(lumenWord(price))").font(.system(size: 13)).foregroundColor(Theme.text)
                            Spacer()
                        }
                        .padding(.horizontal, 14).padding(.vertical, 8).background(Theme.a1.opacity(0.12))
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    if show {
                        let total = paidIn.reduce(0) { $0 + (($1.meta.int("paid")) ?? 0) }
                        VStack(spacing: 8) {
                            Text("\(model.displayName(peer)) заплатил(а) за сообщения: \(total) \(lumenWord(total))")
                                .font(.system(size: 14)).foregroundColor(Theme.text).multilineTextAlignment(.center)
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                Task {
                                    do { _ = try await API.shared.rpc("lm_paid_trust", ["p_user": peer]); await model.loadContacts(); model.say("Платные сообщения отключены для этого пользователя") }
                                    catch { model.say(error.localizedDescription) }
                                }
                            } label: {
                                Text("Отключить платные сообщения для этого пользователя").font(.system(size: 13.5, weight: .bold)).foregroundColor(Theme.a1)
                                    .multilineTextAlignment(.center).padding(.horizontal, 18).padding(.vertical, 10)
                                    .background(Theme.a1.opacity(0.16), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }.buttonStyle(BouncyButtonStyle())
                            Text("Он будет добавлен в контакты.").font(.system(size: 12)).foregroundColor(Theme.muted)
                        }
                        .frame(maxWidth: .infinity).padding(14).background(Theme.panel.opacity(0.96))
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: show)
                .task(id: peer + String(model.contacts.count)) {
                    let r = try? await API.shared.rpc("lm_paid_info", ["p_peer": peer])
                    price = (r as? Int) ?? (r as? NSNumber)?.intValue ?? 0
                }
            }
        }
    }
}

extension Notification.Name {
    static let lumoMenuOpen = Notification.Name("lumoMenuOpen")
    static let lumoMenuClose = Notification.Name("lumoMenuClose")
}


/// Длинный текст сообщения — на весь экран
struct BigComposer: View {
    @Binding var text: String
    @Environment(\.dismiss) private var dismiss
    @FocusState private var f: Bool
    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .focused($f)
                .font(.system(size: 17))
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 12)
                .background(Theme.bg.ignoresSafeArea())
                .navigationTitle("Сообщение").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { dismiss() } } }
                .onAppear { f = true }
        }
    }
}


/// Что сейчас видно в ленте: самая старая видимая дата (для плавающей плашки) и непросмотренные упоминания
/// Где остановился в чате: вернулся в течение 2 минут — на то же место, позже — в конец
struct ChatScrollSpot {
    let id: Int?
    let anchor: CGFloat
}
private struct ChatRowFrames: PreferenceKey {
    static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) { value.merge(nextValue(), uniquingKeysWith: { _, b in b }) }
}
private struct ChatViewportSize: PreferenceKey {
    static var defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) { let n = nextValue(); if n.height > 0 { value = n } }
}
enum ChatScrollMemory {
    private static var spots: [String: (spot: ChatScrollSpot, at: Date)] = [:]
    static let keep: TimeInterval = 120
    static func save(_ owner: String, _ chat: String, _ spot: ChatScrollSpot) {
        let now = Date()
        spots = spots.filter { now.timeIntervalSince($0.value.at) <= keep }
        spots[owner + ":" + chat] = (spot, now)
    }
    static func recent(_ owner: String?, _ chat: String) -> ChatScrollSpot? {
        guard let owner = owner, let s = spots[owner + ":" + chat], Date().timeIntervalSince(s.at) <= keep else { return nil }
        return s.spot
    }
}

final class ChatScrollInfo: ObservableObject {
    @Published var day: String?
    @Published var showDay = false
    @Published var mentions: [Int] = []
    private var visible: [Int: Date] = [:]
    var viewport: CGSize = .zero
    private(set) var snapshot: ChatScrollSpot?
    private var lastCapture: TimeInterval = 0
    private var captureTask: DispatchWorkItem?
    private var latestFrames: [Int: CGRect] = [:]

    func capture(_ frames: [Int: CGRect]) {
        latestFrames = frames
        let now = ProcessInfo.processInfo.systemUptime
        if now - lastCapture >= 0.075 {
            captureTask?.cancel(); captureTask = nil
            captureLatest()
        } else if captureTask == nil {
            let item = DispatchWorkItem { [weak self] in
                self?.captureTask = nil
                self?.captureLatest()
            }
            captureTask = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.075, execute: item)
        }
    }

    private func captureLatest() {
        lastCapture = ProcessInfo.processInfo.systemUptime
        let frames = latestFrames
        let h = viewport.height
        guard h > 0, !frames.isEmpty else { return }
        if let b = frames[Int.min], b.maxY > 0, b.minY < h { snapshot = ChatScrollSpot(id: nil, anchor: 0); return }
        var first: (key: Int, value: CGRect)?
        var fullyVisible: (key: Int, value: CGRect)?
        for row in frames where row.key > 0 && row.value.maxY > 0 && row.value.minY < h && row.value.height > 0 {
            if first == nil || row.value.minY < first!.value.minY { first = row }
            if row.value.minY >= 0 && row.value.maxY <= h && (fullyVisible == nil || row.value.minY < fullyVisible!.value.minY) { fullyVisible = row }
        }
        guard let row = fullyVisible ?? first else { return }
        let denom = h - row.value.height
        let anchor = denom > 1 ? max(0, min(1, row.value.minY / denom)) : CGFloat(0.5)
        snapshot = ChatScrollSpot(id: row.key, anchor: anchor)
    }
    private var seen = Set<Int>()
    private var hide: DispatchWorkItem?
    private var lastDayUpdate: TimeInterval = 0
    private let born = Date()

    func appear(_ id: Int, _ d: Date) {
        visible[id] = d
        if mentions.contains(id) { seen.insert(id); mentions.removeAll { $0 == id } }
        update()
    }
    func disappear(_ id: Int) { visible[id] = nil }
    /// самое нижнее (новое) видимое сообщение — по нему возвращаемся на то же место
    var anchorId: Int? { visible.keys.max() }

    func setMentions(_ ids: [Int]) {
        let n = ids.filter { !seen.contains($0) && visible[$0] == nil }.sorted()
        if n != mentions { mentions = n }
    }

    private func update() {
        // первые мгновения после открытия чата — без плашки
        guard Date().timeIntervalSince(born) > 1, let d = visible.values.min() else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if now - lastDayUpdate < 0.06 { return }
        lastDayUpdate = now
        let t = Fmt.day(d)
        if t != day { day = t }
        if !showDay { showDay = true }
        hide?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.showDay = false }
        hide = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3, execute: w)
    }
}

struct FloatingDayPill: View {
    @ObservedObject var info: ChatScrollInfo
    var body: some View {
        ZStack {
            if info.showDay, let d = info.day {
                Group {
                    if Vice.on {
                        VicePlaque(text: d).padding(.vertical, 4)
                    } else {
                        Text(d)
                            .font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.text)
                            .padding(.horizontal, 12).frame(height: 28)
                            .background(Theme.panel, in: Capsule())
                    }
                }
                    .id(d)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: info.showDay)
        .animation(.easeInOut(duration: 0.18), value: info.day)
        .allowsHitTesting(false)
    }
}

struct MentionJumpButton: View {
    @ObservedObject var info: ChatScrollInfo
    let jump: (Int) -> Void
    var body: some View {
        ZStack {
            if let first = info.mentions.first {
                Button { jump(first) } label: {
                    Text("@").font(.system(size: 20, weight: .bold)).foregroundColor(Theme.a1)
                        .frame(width: 46, height: 46)
                        .lumoGlass(Circle(), interactive: true)
                        .overlay(alignment: .top) {
                            Text("\(info.mentions.count)")
                                .font(.system(size: 11, weight: .bold)).foregroundColor(.white)
                                .padding(.horizontal, 6).frame(minWidth: 20, minHeight: 20)
                                .background(Capsule().fill(Theme.accent)).offset(y: -10)
                        }
                }
                .buttonStyle(BouncyButtonStyle(drop: true))
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: info.mentions.count)
    }
}

private extension View {
    @ViewBuilder func profileSource(_ space: Namespace.ID) -> some View {
        if #available(iOS 18, *) { matchedTransitionSource(id: "chatProfile", in: space) }
        else { self }
    }

    @ViewBuilder func profileDestination(_ space: Namespace.ID) -> some View {
        if #available(iOS 18, *) { navigationTransition(.zoom(sourceID: "chatProfile", in: space)) }
        else { self }
    }
}


/// A short-lived code is fetched on demand and never inserted into the local message cache.
struct LumoSystemAvatar: View {
    var size: CGFloat
    var body: some View {
        Image("LaunchLogo").resizable().scaledToFill().frame(width: size, height: size)
            .clipShape(Circle()).accessibilityLabel("Lumo")
    }
}
private struct LumoSystemCodePanel: View {
    @Environment(\.scenePhase) private var phase
    @State private var displayed: String?
    @State private var note: String?
    @State private var busy = false
    @State private var revealTask: Task<Void, Never>?
    private func clear() {
        revealTask?.cancel(); revealTask = nil; displayed = nil; note = nil; busy = false
    }
    var body: some View {
        VStack(spacing: 8) {
            if let displayed {
                Text(displayed).font(.system(size: 30, weight: .semibold, design: .monospaced))
                    .textSelection(.disabled).foregroundColor(Theme.text)
                Text("Никому не сообщайте код").font(.caption).foregroundColor(Theme.muted)
                Button("Скрыть код") { clear() }.font(.subheadline.weight(.semibold))
            } else {
                Button {
                    guard !busy, phase == .active else { return }
                    clear(); busy = true
                    revealTask = Task { @MainActor in
                        defer { if !Task.isCancelled { busy = false } }
                        do {
                            let j = try await PhoneStore.shared.call("reveal", [:], auth: true)
                            guard !Task.isCancelled, phase == .active else { return }
                            if let code = j.str("code"), let expiry = j.date("expires_at"), expiry > Date() {
                                displayed = code; busy = false
                                let delay = min(15.0, max(0.0, expiry.timeIntervalSinceNow))
                                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                                if !Task.isCancelled { displayed = nil }
                            } else { note = "Нет активного кода на этом устройстве." }
                        } catch { if !Task.isCancelled { note = "Не удалось получить код. Попробуйте ещё раз." } }
                    }
                } label: {
                    if busy { ProgressView() } else { Label("Показать код входа", systemImage: "key.fill").font(.subheadline.weight(.semibold)) }
                }.disabled(busy)
            }
            if let note { Text(note).font(.caption).foregroundColor(Theme.muted) }
            Label("Официальный системный чат Lumo", systemImage: "lock.shield.fill")
                .font(.caption).foregroundColor(Theme.muted)
        }.frame(maxWidth: .infinity).padding(14).background(Theme.panel)
            .onDisappear { clear() }
            .onChange(of: phase) { value in if value != .active { clear() } }
    }
}

// Use the visible portion in points, so even very tall messages reach full opacity.
// Geometry stays in the rendering pass and does not invalidate the feed while scrolling.
private struct MessageEdgeMotion: ViewModifier {
    let reduced: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 17.0, *), !reduced {
            content.visualEffect { effect, proxy in
                let h = proxy.size.height
                let viewport = proxy.bounds(of: .scrollView(axis: .vertical)) ?? CGRect(origin: .zero, size: proxy.size)
                let depth = min(viewport.maxY, h - viewport.minY)
                let t = min(CGFloat(1), max(CGFloat(0), depth / min(46, max(1, h))))
                let ease = t * t * (3 - 2 * t)
                return effect.opacity(Double(ease))
                    .scaleEffect(0.975 + 0.025 * ease)
            }
        } else {
            content
        }
    }
}
