import SwiftUI
import PhotosUI

struct ReportTarget: Identifiable {
    let id = UUID()
    let user: String?
    let chat: String?
    let message: Int?
}

/// Карточка чата: профиль собеседника или группа/канал с участниками
struct ChatInfoView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var calls: CallManager
    @Environment(\.dismiss) private var dismiss
    let chatId: String
    var onSearch: () -> Void = {}
    var directProfile = false
    private var person:Bool {chat?.isPrivate == true && !saved && chat?.peerBot != true}

    @State private var members: [Member] = []
    /// жест «потянуть ещё» уже сработал (сброс — когда отпустили)
    @State private var pullFullDone = false
    @State private var peerPhone: String?
    @State private var aliasEdit = false
    @State private var lumenTarget: LumenTarget?
    @State private var giftTarget: GiftTarget?
    @State private var alias = ""
    @State private var report: ReportTarget?
    @State private var addMembers = false
    @State private var showRequests = false
    @State private var inviteLink: String?
    @State private var editChat = false
    @State private var showGcSettings = false
    @State private var confirmLeave = false
    @State private var confirmClear = false
    @State private var deleting: ChatItem?
    @State private var avatarPick: PhotosPickerItem?
    @State private var pickPhoto = false
    @State private var photoMenu = false
    @State private var avatarFull: IdentifiedURL?
    @State private var showQR = false
    @State private var showBub = false
    @State private var showWall = false
    @State private var heroExpanded = false
    @State private var portraitPull = PortraitPull()
    @State private var chatStyle: ChatStyle?
    @State private var descExpanded = false
    @State private var showChatStyle = false
    @ObservedObject private var prot = ProtStore.shared
    @EnvironmentObject var look: Appearance

    private var chat: ChatItem? { model.chat(chatId) }
    private var peer: Profile? { chat?.peerId.flatMap { model.profiles[$0] } }
    private var saved: Bool { chat?.isPrivate == true && chat?.peerId == model.myId }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                GeometryReader { g in Color.clear.preference(key: ProfileScrollKey.self, value: g.frame(in: .named("pscroll")).minY) }.frame(height: 0)
                if chat?.isPrivate == true, !saved { peerHero }
                else if chat?.isSystemLumo == true {
                    VStack(spacing: 12) { LumoSystemAvatar(size: 104); HStack(spacing: 5) { Text("Lumo").font(.title.bold()); Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.a1) }; Text("Системное уведомление").foregroundColor(Theme.muted) }.padding(24)
                } else if chat?.isPrivate == false { chatHero }
                else { hero; actions }
                if let c = chat {
                    if c.isSystemLumo { TGHint(text: "Официальный системный чат. Только Lumo может отправлять уведомления.") } else if c.isPrivate { privateSections(c) } else { groupSections(c) }
                    if model.isPremium && !c.isSystemLumo { PremiumChatRows(chat: c) }
                    // публикации и подарки собеседника + медиа, файлы, голосовые и ссылки — одной строкой вкладок
                    if !c.isSystemLumo { SharedMediaSection(chatId: c.id,
                                       profileUser: (c.isPrivate && !saved && !(c.peerBot || (model.profiles[c.peerId ?? ""]?.isBot ?? false))) ? c.peerId : nil) }
                }
                Color.clear.frame(height: 20)
            }
            .padding(.top, 4)
        }
        .islandPortraitOverlay()
        .safeAreaInset(edge: .top, spacing: 0) { profileNavigation }
        .coordinateSpace(name: "pscroll")
        .onPull { y in
            portraitPull.update(y)
            guard !saved, chat?.displayAvatar != nil else { return }
            if y > 90, !heroExpanded { heroExpanded = true }
            // тянем дальше (уже раскрыто) — аватар на весь экран
            else if chat?.isPrivate == true, y > 200, heroExpanded, !pullFullDone, let u = chat?.displayAvatar.flatMap(URL.init(string:)) {
                pullFullDone = true
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                avatarFull = IdentifiedURL(url: u)
            }
            else if y < 12 { pullFullDone = false }
            if y < -40, heroExpanded { heroExpanded = false }
        }
        .background(Theme.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .background(SwipeBackInstaller().frame(width: 0, height: 0))
        .task {
            if model.demo == "qr" { try? await Task.sleep(nanoseconds: 800_000_000); showQR = true }
            if model.demo == "contact" { try? await Task.sleep(nanoseconds: 1_200_000_000); aliasEdit = true }
            if model.demo != nil { return }
            if let c = chat, !c.isPrivate, !c.isSystemLumo { chatStyle = await model.chatStyle(c.id); members = await model.members(c.id) }
            if let p = chat?.peerId { await model.refreshProfile(p) }
        }
        .sheet(isPresented: $aliasEdit) {
            if let pid = chat?.peerId { ContactEditView(peerId: pid).environmentObject(model) }
        }
        .sheet(item: $report) { t in ReportView(target: t).environmentObject(model) }
        .sheet(isPresented: $showBub) { BubbleColorSheet(chatId: chatId) }
        .sheet(isPresented: $showChatStyle, onDismiss: { Task { chatStyle = await model.chatStyle(chatId) } }) {
            NavigationStack { ProfileStyleView(chatId: chatId) }.environmentObject(model)
        }
        .sheet(isPresented: $showWall) {
            ChatWallSheet(chatId: chatId, peerName: chat?.peerName, isPrivate: chat?.isPrivate == true).environmentObject(model).environmentObject(look)
        }
        .sheet(item: $lumenTarget) { t in SendLumensSheet(userId: t.id).environmentObject(model) }
        .sheet(item: $giftTarget) { t in GiftShopSheet(user: t.id).environmentObject(model) }
        .task(id: chat?.peerId) { await loadPeerPhone(chat?.peerId) }
        .sheet(isPresented: $showRequests) { JoinRequestsSheet(chatId: chatId).environmentObject(model) }
        .sheet(isPresented: $addMembers) {
            PeoplePicker(title: "Добавить участников", exclude: Set(members.map { $0.userId })) { ids in
                Task { await model.addMembers(chatId, ids); members = await model.members(chatId) }
            }
            .environmentObject(model)
        }
        .fullScreenCover(isPresented: $editChat) { EditChatView(chatId: chatId).environmentObject(model) }
        .sheet(isPresented: $showGcSettings) { GroupCallSettingsSheet(chatId: chatId).environmentObject(model) }
        .fullScreenCover(item: $avatarFull) { ImageScreen(url: $0.url) }
        .fullScreenCover(isPresented: $showQR) {
            if let c = chat {
                UserQRSheet(name: c.displayName, username: (c.isPrivate ? c.peerUsername : c.username) ?? "", avatar: c.displayAvatar, color: c.displayColor)
                    .environmentObject(model)
            }
        }
        .chatDeletion($deleting, onDone: { dismiss() })
        .confirmationDialog("Очистить историю? Сообщения пропадут только у вас.", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Очистить", role: .destructive) { Task { await model.clearChat(chatId) } }
        }
        .onChange(of: avatarPick) { item in
            guard let item = item else { return }
            avatarPick = nil
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) { await model.setChatAvatar(chatId, img) }
            }
        }
    }

    private var profileNavigation: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 19, weight: .semibold))
                    .foregroundColor(Theme.text).frame(width: 46, height: 46).lumoGlass(Circle(), interactive: true)
            }.buttonStyle(BouncyButtonStyle(glass: false)).accessibilityLabel("Назад")
            Spacer()
            if let c=chat, person {
                HStack(spacing:14){
                    if c.peerUsername?.isEmpty == false {
                        Button {showQR=true} label:{Image(systemName:"qrcode").frame(width:38,height:44)}.accessibilityLabel("QR-код")
                    }
                    Menu{
                        if canEdit(c){Button {aliasEdit=true}label:{Label("Изменить контакт",systemImage:"pencil")}}
                        moreMenu(c)
                    }label:{Image(systemName:"ellipsis").frame(width:38,height:44)}.accessibilityLabel("Ещё")
                }.font(.system(size:20,weight:.semibold)).foregroundColor(Theme.text).padding(.horizontal,6).lumoGlass(Capsule(),interactive:true)
            } else if let c = chat, canEdit(c) {
                Button { if c.isPrivate { aliasEdit = true } else { editChat = true } } label: {
                    Image(systemName: "pencil").font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Theme.text).frame(width: 46, height: 46).lumoGlass(Circle(), interactive: true)
                }.buttonStyle(BouncyButtonStyle(glass: false)).accessibilityLabel("Изменить")
            }
        }.padding(.horizontal, 14).padding(.vertical, 4)
    }

    private func canEdit(_ c: ChatItem) -> Bool {
        c.isPrivate ? (c.peerId != nil && !saved && !(c.peerBot || (c.peerId.flatMap { model.profiles[$0]?.isBot } ?? false))) : c.isAdmin
    }

    // MARK: шапка: большая аватарка (нажатие — на весь экран), имя, статус

    private var hero: some View {
        let c = chat
        let avatar = c?.displayAvatar.flatMap(URL.init(string:))
        return VStack(spacing: 8) {
            Button {
                if let u = avatar { avatarFull = IdentifiedURL(url: u) }
            } label: {
                AvatarView(name: c?.displayName ?? "", url: c?.displayAvatar, color: c?.displayColor ?? 0, size: 120,
                           icon: saved ? "bookmark.fill" : nil, storyUid: (c?.isPrivate == true && !saved) ? c?.peerId : nil)
            }
            .buttonStyle(BouncyButtonStyle())
            .padding(.bottom, 6)
            HStack(spacing: 6) {
                Text(saved ? "Избранное" : (c?.displayName ?? ""))
                    .font(.system(size: 28, weight: .bold)).foregroundColor(styled ? .white : Theme.text)
                    .multilineTextAlignment(.center)
                if peer?.verified == true || c?.peerVerified == true {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 22)).foregroundColor(Theme.a2)
                        .contentShape(Rectangle().inset(by: -8))
                        .onTapGesture { Plaque.shared.verified(c?.isChannel == true ? "канал" : c?.isPrivate == false ? "группа" : (c?.peerBot == true ? "бот" : "профиль")) }
                }
                // эмодзи-статус / значок Premium рядом с именем
                if c?.isPrivate == true, !saved, let p = peer, p.premium || c?.peerPremium == true, !(c?.peerBot ?? false) {
                    if let e = p.emojiStatus, !e.isEmpty { StatusEmojiView(s: e, size: 26) }
                    else { Image(systemName: "star.fill").font(.system(size: 22)).foregroundColor(Color(hex: 0xffb020)) }
                }
            }
            if let c = c {
                if c.isSystemLumo {
                    Text("Системное уведомление").font(.system(size: 16)).foregroundColor(Theme.muted)
                } else if c.isPrivate, !saved {
                    let online = model.isOnline(c.peerId)
                    if let t = model.typingText(c.id) {
                        Text(t).font(.system(size: 16)).foregroundColor(Theme.a2)
                    } else {
                        Text(c.peerBot ? "бот" : model.lastSeenText(c.peerId, fallback: c.peerLastSeen))
                            .font(.system(size: 16)).foregroundColor(styled ? .white.opacity(0.85) : (online ? Theme.a2 : Theme.muted))
                    }
                    if peer?.banned == true {
                        Text(model.peerBlockText(c.peerId) ?? "").font(.subheadline.weight(.bold)).foregroundColor(Theme.danger)
                            .multilineTextAlignment(.center).padding(.horizontal, 20)
                    }
                } else if !c.isPrivate {
                    Text((c.isChannel ? "канал · " : "группа · ") + "\(c.membersCount) " + (c.isChannel ? plural(c.membersCount, "подписчик", "подписчика", "подписчиков") : plural(c.membersCount, "участник", "участника", "участников")))
                        .font(.system(size: 16)).foregroundColor(Theme.muted)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.bottom, styled ? 16 : 0)
        .background {
            if c?.isPrivate == true, !saved {
                ProfileStyleBackground(bg: peer?.profileBg, pattern: peer?.profilePattern, avatarCenterY: 260)
                    .padding(.top, -200).padding(.horizontal, -40)
            }
        }
    }

    /// личный профиль как в Telegram: цветная шапка, узор из эмодзи-статуса, оттягивание раскрывает фото
    private var peerHero: some View {
        let c = chat
        let p = peer
        let prem = (p?.premium == true || c?.peerPremium == true) && !(c?.peerBot ?? false)
        var sub = c?.peerBot == true ? "бот" : model.lastSeenText(c?.peerId, fallback: c?.peerLastSeen)
        if let id = c?.id, let t = model.typingText(id) { sub = t }
        return ProfileTopHero(name: c?.displayName ?? "", avatarURL: c?.displayAvatar, color: c?.displayColor ?? 0,
                              status: prem ? p?.emojiStatus : nil, premiumStar: prem, verified: p?.verified == true || c?.peerVerified == true,
                              verifiedKind: c?.peerBot == true ? "бот" : "профиль",
                              subtitle: sub, subtitleAccent: model.isOnline(c?.peerId),
                              bg: p?.profileBg, pattern: p?.profilePattern, storyUid: c?.peerId,
                              expanded: $heroExpanded, pull: portraitPull,
                              onAvatar: {
                                  if heroExpanded, let u = c?.displayAvatar.flatMap(URL.init(string:)) { avatarFull = IdentifiedURL(url: u) }
                                  else if c?.displayAvatar != nil { heroExpanded = true }
                              },
                              top: { EmptyView() },
                              bottom: {
                                  if p?.banned == true {
                                      Text(model.peerBlockText(c?.peerId) ?? "").font(.subheadline.weight(.bold)).foregroundColor(Theme.danger)
                                          .multilineTextAlignment(.center).padding(.horizontal, 20)
                                  }
                                  VStack(spacing: 10) {
                                      if !heroExpanded { actions }
                                      if let u = p?.musicURL {
                                          ProfileMusicRow(url: u, title: p?.musicTitle ?? "", artist: p?.musicArtist ?? "", light: styled, compact: heroExpanded)
                                              .padding(.horizontal, 14)
                                      }
                                      if heroExpanded { actions }
                                  }
                                  .padding(.top, 8)
                              })
    }

    /// у собеседника выбран цвет профиля — текст в шапке белый
    private var styled: Bool {
        !heroExpanded && ((chat?.isPrivate == true && !saved && peer?.profileBg != nil) || (chat?.isPrivate == false && chatStyle?.bg != nil))
    }

    /// канал или группа: цветная шапка с узором (настраивает администратор), как в Telegram
    private var chatHero: some View {
        let c = chat
        let n = c?.membersCount ?? 0
        let sub = (c?.isChannel == true) ? "\(n) " + plural(n, "подписчик", "подписчика", "подписчиков") : "\(n) " + plural(n, "участник", "участника", "участников")
        return ProfileTopHero(name: c?.displayName ?? "", avatarURL: c?.displayAvatar, color: c?.displayColor ?? 0,
                              status: chatStyle?.status, premiumStar: false, verified: chatStyle?.verified == true,
                              verifiedKind: c?.isChannel == true ? "канал" : "группа",
                              subtitle: c?.isSystemLumo == true ? "Системное уведомление" : (model.typingText(chatId) ?? sub),
                              bg: chatStyle?.bg, pattern: chatStyle?.pattern, storyUid: nil,
                              expanded: $heroExpanded, pull: portraitPull,
                              onAvatar: {
                                  if heroExpanded, let u = c?.displayAvatar.flatMap(URL.init(string:)) { avatarFull = IdentifiedURL(url: u) }
                                  else if c?.displayAvatar != nil { heroExpanded = true }
                              },
                              top: { EmptyView() },
                              bottom: { if c?.isSystemLumo != true { chatActions.padding(.top, 8) } })
    }

    /// трансляция/звонок, звук, чат (обсуждение) или поиск, ещё
    private var chatActions: some View {
        HStack(spacing: 8) {
            if let c = chat {
                if c.isChannel ? c.isAdmin : true {
                    actionButton(c.isChannel ? "waveform" : "phone.fill", c.isChannel ? "трансляция" : "звонок") {
                        Task { await GroupCalls.shared.start(c.id, video: false) }
                    }
                }
                actionButton(c.muted ? "bell.slash.fill" : "bell.fill", c.muted ? "без звука" : "звук") {
                    Task { await model.setMuted(c.id, !c.muted) }
                }
                if let lid = chatStyle?.linked, model.chat(lid) != nil {
                    actionButton("bubble.left.fill", "чат") { dismiss(); model.open(lid) }
                } else {
                    actionButton("magnifyingglass", "поиск") { dismiss(); onSearch() }
                }
                moreAction(c)
            }
        }
        .padding(.horizontal, 14)
    }

    // MARK: кнопки: звонок, видео, звук, поиск, ещё

    private var actions: some View {
        HStack(spacing: 8) {
            if let c = chat {
                if c.isPrivate && !saved {
                    actionButton("bubble.left", "Написать") { dismiss();if directProfile {model.open(c.id)} }
                }
                if c.isPrivate, !saved, !(c.peerBot || (c.peerId.flatMap { model.profiles[$0]?.isBot } ?? false)), model.peerBlockText(c.peerId) == nil {
                    actionButton("phone", "Звонок") { calls.startCall(chat: c, video: false) }
                    actionButton("video", "Видео") { calls.startCall(chat: c, video: true) }
                }
                if c.isPrivate, !saved, let pid = c.peerId, pid != model.myId,
                   !(c.peerBot || (model.profiles[pid]?.isBot ?? false)), model.peerBlockText(pid) == nil {
                    actionButton("gift", "Подарок") { giftTarget = GiftTarget(id: pid) }
                }
                if saved { actionButton("magnifyingglass", "поиск") { dismiss(); onSearch() } }
                if !person {moreAction(c)}
            }
        }
        .padding(.horizontal, 14)
    }

    @ViewBuilder private func moreMenu(_ c: ChatItem) -> some View {
        Button { dismiss(); onSearch() } label: { Label(c.isChannel ? "Поиск по каналу" : "Поиск по переписке", systemImage: "magnifyingglass") }
        if !saved {
            Button { Task { await model.setMuted(c.id, !c.muted) } } label: {
                Label(c.muted ? "Включить уведомления" : "Без звука", systemImage: c.muted ? "bell" : "bell.slash")
            }
        }
        if c.isPrivate, let p = c.peerId, p != model.myId, !model.isBotUser(p) {
            Menu {
                Button { Task { if model.isContact(p) { await model.removeContact(p) } else { await model.addContact(p) } } } label: {
                    Label(model.isContact(p) ? "Удалить из контактов" : "Добавить в контакты", systemImage: model.isContact(p) ? "person.badge.minus" : "person.badge.plus")
                }
            } label: { Label("Контакт", systemImage: "person.crop.circle") }
            if !saved && !c.peerBot {
                Menu {
                    Button { lumenTarget = LumenTarget(id: p) } label: { Label("Отправить люмены", systemImage: "sparkle") }
                    Button { giftTarget = GiftTarget(id: p) } label: { Label("Подарить подарок", systemImage: "gift") }
                } label: { Label("Люмены и подарки", systemImage: "gift") }
            }
        }
        if model.isPremium {
            Menu {
                Button { model.premium { showBub = true } } label: { Label("Цвет сообщений", systemImage: "paintpalette") }
                if !c.isChannel {
                    Button { model.premium { showWall = true } } label: { Label("Обои чата", systemImage: "photo.artframe") }
                }
            } label: { Label("Оформление", systemImage: "paintpalette") }
        }
        Menu {
            Button { Task { await model.setPinned(c.id, !c.pinned) } } label: {
                Label(c.pinned ? "Открепить чат" : "Закрепить чат", systemImage: c.pinned ? "pin.slash" : "pin")
            }
            if model.isPremium, !c.isChannel, !c.peerBot, !(c.peerId.flatMap { model.profiles[$0]?.isBot } ?? false), c.isPrivate || c.isAdmin {
                let on = prot.map[c.id] == true
                Button {
                    if on { Task { await prot.set(c.id, false) } } else { model.premium { Task { await prot.set(c.id, true) } } }
                } label: { Label(on ? "Разрешить копирование" : "Защита от копирования", systemImage: "shield.lefthalf.filled") }
            }
            Button { confirmClear = true } label: { Label("Очистить историю", systemImage: "eraser") }
            Section {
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
                    Button(role: .destructive) { report = ReportTarget(user: p, chat: c.id, message: nil) } label: {
                        Label("Пожаловаться", systemImage: "exclamationmark.bubble")
                    }
                }
                if !c.isPrivate {
                    Button(role: .destructive) { report = ReportTarget(user: nil, chat: c.id, message: nil) } label: { Label("Пожаловаться", systemImage: "exclamationmark.bubble") }
                }
                Button(role: .destructive) { deleting = c } label: { Label(c.deleteTitle, systemImage: c.deleteIcon) }
            }
        } label: { Label("Управление чатом", systemImage: "shield") }
    }

    // Keep Menu's native label free of glass. Otherwise iOS may add a
    // second effect around the full stack, including the caption.
    private func moreAction(_ chat: ChatItem) -> some View {
        actionLabel("ellipsis", "ещё")
            .accessibilityHidden(true)
            .overlay {
                Menu { moreMenu(chat) } label: {
                    Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
                }
                .menuIndicator(.hidden)
                .buttonStyle(.plain)
                .accessibilityLabel("Ещё")
            }
    }

    private func actionLabel(_ icon: String, _ title: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 21, weight: .semibold))
                .frame(width: 50, height: 50)
                .lumoGlass(RoundedRectangle(cornerRadius: 19, style: .continuous), interactive: true, tint: styled ? Color.white.opacity(0.16) : nil)
                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(Color.white.opacity(styled ? 0.28 : 0.12), lineWidth: 0.7).allowsHitTesting(false))
            Text(title).font(.system(size: 12.5, weight: .medium))
                .lineLimit(1).minimumScaleFactor(0.76)
        }
        .foregroundColor(heroExpanded ? Theme.text : (styled ? .white : Theme.a1))
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private func actionButton(_ icon: String, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action:action){
            if person {
                let primary=icon=="bubble.left"
                let shape=RoundedRectangle(cornerRadius:22,style:.continuous)
                VStack(spacing:6){
                    Image(systemName:icon).font(.system(size:23,weight:.medium))
                    Text(title).font(.system(size:13,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                }.frame(maxWidth:.infinity).frame(height:72)
                    .foregroundColor(primary || (styled && !heroExpanded) ? .white:Theme.text)
                    .background { if primary {shape.fill(Theme.accent)} }
                    .lumoGlass(shape,interactive:true,tint:primary ? Theme.a1.opacity(0.35):Color.white.opacity(0.12))
                    .overlay(shape.stroke(Color.white.opacity(0.42),lineWidth:0.8).allowsHitTesting(false))
                    .contentShape(shape)
            } else {actionLabel(icon,title)}
        }.buttonStyle(BouncyButtonStyle(drop:true,glass:false))
    }

    private func infoRow(_ title: String, _ value: String, accent: Bool = false, trailing: String? = nil, tap: (() -> Void)? = nil) -> some View {
        Button { tap?() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 13)).foregroundColor(Theme.muted)
                    Text(value).font(.system(size: 17)).foregroundColor(accent ? Theme.a1 : Theme.text)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                if let t = trailing { Image(systemName: t).font(.system(size: 22)).foregroundColor(Theme.a1) }
            }
            .padding(.vertical, 10).padding(.horizontal, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(BouncyButtonStyle())
        .disabled(tap == nil)
    }

    @ViewBuilder private func privateSections(_ c: ChatItem) -> some View {
        if !saved {
            SettingsGroup {
                if let bio=peer?.bio,!bio.isEmpty {infoRow("О себе",bio)}
                if let u = c.peerUsername, !u.isEmpty {
                    if peer?.bio.isEmpty == false {Divider().overlay(Theme.line)}
                    HStack(spacing: 0) {
                        infoRow("Имя пользователя", "@" + u, accent: true) {
                            UIPasteboard.general.string = "@" + u
                            model.say("Юзернейм скопирован")
                        }
                        Button { UIPasteboard.general.string="@"+u;model.say("Имя скопировано") } label: {
                            Image(systemName: "doc.on.doc").font(.system(size: 20, weight: .medium)).foregroundColor(Theme.a1)
                                .frame(width: 48, height: 48).contentShape(Rectangle())
                        }
                        .buttonStyle(BouncyButtonStyle())
                    }
                }
                if let ph = peerPhone, let number = dialablePhone(ph) {
                    if peer?.bio.isEmpty == false || c.peerUsername?.isEmpty == false {Divider().overlay(Theme.line)}
                    Menu {
                        Button {
                            if let url = URL(string: "tel:" + number) {
                                UIApplication.shared.open(url, options: [:]) { opened in
                                    if !opened { Task { @MainActor in model.say("Звонки по телефону недоступны на этом устройстве") } }
                                }
                            }
                        } label: { Label("Позвонить по телефону", systemImage: "phone") }
                        Button {
                            UIPasteboard.general.string = number
                            model.say("Номер скопирован")
                        } label: { Label("Копировать номер", systemImage: "doc.on.doc") }
                        if let id = c.peerId {
                            Button {
                                Task {
                                    let ok = await model.savePhonebook(id)
                                    model.say(ok ? "Контакт и ссылка на профиль сохранены" : "Не удалось обновить контакт")
                                }
                            } label: { Label("Сохранить контакт и ссылку Люмо",systemImage:"person.crop.circle.badge.plus") }
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Телефон").font(.system(size: 14)).foregroundColor(Theme.text)
                                Text(number.hasPrefix("+7") && number.count == 12 ? PhoneStore.pretty(String(number.dropFirst())) : number)
                                    .font(.system(size: 17)).foregroundColor(Theme.a1)
                            }
                            Spacer();Image(systemName:"phone").foregroundColor(Theme.text)
                        }
                        .padding(.vertical, 10).padding(.horizontal, 4)
                        .contentShape(Rectangle())
                    }
                }
                if let b = Birthday.text(peer?.birthday, age: true) {
                    Divider().overlay(Theme.line)
                    infoRow("день рождения", b)
                }
            }
            if person {
                Toggle(isOn:Binding(get:{!c.muted},set:{enabled in Task{await model.setMuted(c.id,!enabled)}})){
                    Label("Уведомления",systemImage:"bell").font(.system(size:17,weight:.medium))
                }.tint(Theme.a1).foregroundColor(Theme.text).padding(16)
                 .lumoGlass(RoundedRectangle(cornerRadius:20),interactive:false).padding(.horizontal,14)
            }
            if let p = peer, p.premium, !p.isBot { ProfileLinksView(userId: p.id) }
            if let p = peer { ProfileChannelCard(p: p) }
        }
    }

    private func dialablePhone(_ raw: String) -> String? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let allowed = CharacterSet(charactersIn: "+0123456789 ()-")
        guard cleaned.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        let digits = cleaned.filter { "0123456789".contains($0) }
        guard (7...15).contains(digits.count) else { return nil }
        return "+" + digits
    }

    private func loadPeerPhone(_ id: String?) async {
        peerPhone = nil
        guard let id = id, id != model.myId else { return }
        let number = (try? await API.shared.rpc("lm_phone_of", ["p_user": id])) as? String
        guard !Task.isCancelled, chat?.peerId == id else { return }
        peerPhone = number
    }

    @ViewBuilder private func groupSections(_ c: ChatItem) -> some View {
        // ссылка и описание — одной карточкой, как в Telegram
        let d = c.description ?? ""
        let u = c.username ?? ""
        if !d.isEmpty || !u.isEmpty {
            SettingsGroup {
                if !u.isEmpty {
                    HStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = "https://lumomess.ru/#@" + u
                            model.say("Ссылка скопирована")
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("ссылка").font(.system(size: 14)).foregroundColor(Theme.text)
                                Text("https://lumomess.ru/#@" + u).font(.system(size: 17)).foregroundColor(Theme.a2).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(BouncyButtonStyle())
                        Button { showQR = true } label: {
                            Image(systemName: "qrcode").font(.system(size: 24)).foregroundColor(Theme.a2)
                        }
                    }
                    .padding(.vertical, 10).padding(.horizontal, 4)
                }
                if !u.isEmpty && !d.isEmpty { Divider().overlay(Theme.line) }
                if !d.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("описание").font(.system(size: 14)).foregroundColor(Theme.text)
                        Text(d).font(.system(size: 17)).foregroundColor(Theme.text)
                            .lineLimit(descExpanded ? nil : 3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if !descExpanded && (d.count > 110 || d.split(separator: "\n").count > 3) {
                            HStack { Spacer(); Button("ещё") { withAnimation { descExpanded = true } }.font(.system(size: 17)).foregroundColor(Theme.a2) }
                        }
                    }
                    .padding(.vertical, 10).padding(.horizontal, 4)
                    .textSelection(.enabled)
                }
            }
        }
        // администраторы, подписчики, оформление, настройки
        let admins = members.filter { $0.role == "owner" || $0.role == "admin" }
        SettingsGroup {
            NavigationLink {
                MembersPage(title: "Администраторы") { membersList(c, only: admins) }
            } label: { countRow("checkmark.shield.fill", Color(hex: 0x34c759), "Администраторы", admins.count) }
            .buttonStyle(RowButtonStyle())
            if c.isChannel {
                Divider().overlay(Theme.line).padding(.leading, 52)
                NavigationLink {
                    MembersPage(title: "Подписчики") { membersList(c, only: nil) }
                } label: { countRow("person.2.fill", Color(hex: 0x3a8bff), "Подписчики", max(c.membersCount, members.count)) }
                .buttonStyle(RowButtonStyle())
            }
            if c.isAdmin {
                Divider().overlay(Theme.line).padding(.leading, 52)
                Button { showChatStyle = true } label: { countRow("paintpalette.fill", Color(hex: 0xb06bff), "Оформление", nil) }
                    .buttonStyle(RowButtonStyle())
                Divider().overlay(Theme.line).padding(.leading, 52)
                Button { editChat = true } label: { countRow("slider.horizontal.3", Color(hex: 0xffa43a), c.isChannel ? "Настройки канала" : "Настройки группы", nil) }
                    .buttonStyle(RowButtonStyle())
                Divider().overlay(Theme.line).padding(.leading, 52)
                Button {
                    Task {
                        if let code = await model.inviteCode(c.id) {
                            UIPasteboard.general.string = "https://lumomess.ru/#+" + code
                            model.say("Ссылка-приглашение скопирована")
                        }
                    }
                } label: { countRow("link.badge.plus", Color(hex: 0x3a7bff), "Ссылка-приглашение", nil) }
                .buttonStyle(RowButtonStyle())
                Divider().overlay(Theme.line).padding(.leading, 52)
                Button { showRequests = true } label: { countRow("person.crop.circle.badge.questionmark", Color(hex: 0xff8a3d), "Заявки на вступление", nil) }
                    .buttonStyle(RowButtonStyle())
                if !c.isChannel {
                    Divider().overlay(Theme.line).padding(.leading, 52)
                    Button { showGcSettings = true } label: { countRow("phone.fill", Color(hex: 0x2bd67b), "Групповые звонки", nil) }
                        .buttonStyle(RowButtonStyle())
                }
            }
        }
        // обсуждение канала
        if let lid = chatStyle?.linked, let lc = model.chat(lid) {
            SettingsGroup {
                Button { dismiss(); model.open(lid) } label: {
                    HStack(spacing: 12) {
                        AvatarView(name: lc.displayName, url: lc.displayAvatar, color: lc.displayColor, size: 58)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(lc.displayName).font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text).lineLimit(1)
                                Text("ОБСУЖДЕНИЕ").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.muted)
                                    .padding(.horizontal, 6).padding(.vertical, 2).background(Theme.panel2, in: RoundedRectangle(cornerRadius: 6))
                                Spacer(minLength: 0)
                            }
                            Text(lc.lastSenderName ?? "").font(.system(size: 15)).foregroundColor(Theme.text).lineLimit(1)
                            Text(lc.preview(myId: model.myId)).font(.system(size: 15)).foregroundColor(Theme.muted).lineLimit(1)
                        }
                    }
                    .padding(.vertical, 6).contentShape(Rectangle())
                }
                .buttonStyle(RowButtonStyle())
            }
        }
        if !c.isChannel {
            SectionTitle(text: "Участники · \(members.count)")
            membersList(c, only: nil)
            if c.isAdmin {
                SettingsGroup {
                    Button { addMembers = true } label: { SettingsRow(icon: "person.badge.plus", color: Color(hex: 0x2bd67b), title: "Добавить участников") }
                }
            }
        }
        SettingsGroup {
            Button { report = ReportTarget(user: nil, chat: c.id, message: nil) } label: {
                SettingsRow(icon: "exclamationmark.bubble.fill", color: Color(hex: 0xff8a3d), title: "Пожаловаться", chevron: false)
            }
            Divider().overlay(Theme.line)
            Button { confirmClear = true } label: {
                SettingsRow(icon: "eraser", color: Color(hex: 0x8e8ea8), title: "Очистить историю", chevron: false)
            }
            Divider().overlay(Theme.line)
            Button { deleting = c } label: {
                SettingsRow(icon: c.deleteIcon, color: Theme.danger,
                            title: c.deleteTitle, titleColor: Theme.danger, chevron: false)
            }
        }
    }

    private func countRow(_ icon: String, _ color: Color, _ title: String, _ n: Int?) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(color))
            Text(title).font(.system(size: 17)).foregroundColor(Theme.text)
            Spacer()
            if let n { Text("\(n)").font(.system(size: 17)).foregroundColor(Theme.muted) }
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.muted.opacity(0.6))
        }
        .padding(.vertical, 8).contentShape(Rectangle())
    }

    @ViewBuilder private func membersList(_ c: ChatItem, only: [Member]?) -> some View {
            SettingsGroup {
            ForEach(only ?? members) { m in
                HStack(spacing: 12) {
                    AvatarView(name: model.displayName(m.userId), url: model.profiles[m.userId]?.avatarURL,
                               color: model.profiles[m.userId]?.color ?? 0, size: 42, online: model.isOnline(m.userId))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(m.userId == model.myId ? "Вы" : model.displayName(m.userId)).font(.system(size: 15.5, weight: .bold))
                        Text(model.lastSeenText(m.userId)).font(.caption).foregroundColor(model.isOnline(m.userId) ? Theme.a2 : Theme.muted)
                    }
                    Spacer()
                    if m.role == "owner" || m.role == "admin" {
                        Text(m.role == "owner" ? "владелец" : "админ").font(.caption.weight(.bold)).foregroundColor(Theme.a1)
                    }
                }
                .padding(.vertical, 6)
                .lumoPerson(m.userId)
                .contextMenu {
                    if m.userId != model.myId {
                        Button { dismiss(); Task { await model.openDM(m.userId) } } label: { Label("Написать", systemImage: "bubble.left") }
                        if c.role == "owner" && m.role != "owner" {
                            Button { Task { await model.setRole(c.id, m.userId, m.role == "admin" ? "member" : "admin"); members = await model.members(c.id) } } label: {
                                Label(m.role == "admin" ? "Снять админа" : "Сделать админом", systemImage: "star")
                            }
                        }
                        if c.isAdmin && m.role != "owner" {
                            Button(role: .destructive) { Task { await model.removeMember(c.id, m.userId); members = await model.members(c.id) } } label: {
                                Label("Исключить", systemImage: "person.badge.minus")
                            }
                        }
                    }
                }
            }
        }

    }
}

struct EditChatView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let chatId: String

    private enum Page { case main, type, admins, members, reactions, discussion }
    @State private var page: Page = .main
    @State private var title = ""
    @State private var about = ""
    @State private var isPublic = false
    @State private var uname = ""
    @State private var members: [Member] = []
    @State private var avatarPick: PhotosPickerItem?
    @State private var pickPhoto = false
    @State private var photoMenu = false
    @State private var busy = false
    @State private var error: String?
    @ObservedObject private var lumens = Lumens.shared
    @State private var rxOn = true
    @State private var rxSet = Set(allReactions)
    @State private var rxTouched = false

    private var chat: ChatItem? { model.chat(chatId) }
    private var isChannel: Bool { chat?.isChannel == true }
    private var kind: String { isChannel ? "канала" : "группы" }
    private var owner: Bool { chat?.role == "owner" }
    private var link: String { "https://lumomess.ru/#@" + uname }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { back() } label: {
                    Image(systemName: page == .main ? "xmark" : "chevron.left").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
                        .frame(width: 44, height: 44).background(.ultraThinMaterial, in: Circle())
                }
                Spacer()
                if page != .main {
                    Text(pageTitle).font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
                }
                Spacer()
                Button { save() } label: {
                    Group {
                        if busy { ProgressView().tint(.white) } else { Image(systemName: "checkmark").font(.system(size: 18, weight: .bold)).foregroundColor(.white) }
                    }
                    .frame(width: 44, height: 44).background(Circle().fill(Theme.accent))
                }
            }
            .padding(.horizontal, 14).padding(.top, 8)
            ScrollView {
                VStack(spacing: 0) {
                    switch page {
                    case .main: main
                    case .type: typePage
                    case .reactions: reactionsPage
                    case .discussion: discussionPage
                    case .admins: list(admins: true)
                    case .members: list(admins: false)
                    }
                }
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            title = chat?.title ?? ""; about = chat?.description ?? ""
            uname = chat?.username ?? ""; isPublic = !(chat?.username ?? "").isEmpty
            Task { members = await model.members(chatId) }
            let r = lumens.cfg[chatId]?.reactions
            rxOn = r?.isEmpty != true; rxSet = Set(r ?? allReactions)
        }
        .onChange(of: avatarPick) { item in
            guard let item = item else { return }
            avatarPick = nil
            Task { if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) { await model.setChatAvatar(chatId, img) } }
        }
    }

    private var pageTitle: String {
        switch page { case .type: return "Тип " + kind; case .admins: return "Администраторы"; case .reactions: return "Реакции"; case .discussion: return "Обсуждение"; default: return isChannel ? "Подписчики" : "Участники" }
    }

    private func back() { if page != .main { page = .main; error = nil } else { dismiss() } }

    private func save() {
        guard !busy else { return }
        let u = uname.trimmingCharacters(in: .whitespaces).lowercased().replacingOccurrences(of: "@", with: "")
        if title.trimmingCharacters(in: .whitespaces).isEmpty { error = "Введите название"; return }
        if isPublic, u.range(of: "^[a-z0-9_]{5,32}$", options: .regularExpression) == nil { page = .type; error = "Адрес: 5–32 символа, латиница, цифры и _"; return }
        busy = true; error = nil
        Task {
            if isChannel && rxTouched {
                let list: [String]? = !rxOn ? [] : (rxSet.isSuperset(of: allReactions) ? nil : allReactions.filter { rxSet.contains($0) })
                if let e = await lumens.setReactions(chatId, list) { model.say(e) }
            }
            let ok = await model.saveChatFull(chatId, title: title.trimmingCharacters(in: .whitespaces), description: about.trimmingCharacters(in: .whitespaces),
                                              isPublic: isPublic, username: isPublic ? u : nil)
            busy = false
            if ok { dismiss() } else { page = .type; error = "Этот адрес уже занят или недоступен" }
        }
    }

    @ViewBuilder private var main: some View {
        VStack(spacing: 10) {
            AvatarView(name: chat?.displayName ?? "", url: chat?.displayAvatar, color: chat?.displayColor ?? 0, size: 110)
            Button { if (chat?.avatarURL ?? "").isEmpty { pickPhoto = true } else { photoMenu = true } } label: {
                Text((chat?.avatarURL ?? "").isEmpty ? "Выбрать фотографию" : "Изменить фотографию").font(.system(size: 18)).foregroundColor(Theme.a1)
            }
            .photosPicker(isPresented: $pickPhoto, selection: $avatarPick, matching: .images)
            .confirmationDialog("Фото " + kind, isPresented: $photoMenu, titleVisibility: .visible) {
                Button("Выбрать новое фото") { pickPhoto = true }
                Button("Удалить фото", role: .destructive) { Task { await model.removeChatAvatar(chatId) } }
                Button("Отмена", role: .cancel) {}
            }
        }
        .padding(.vertical, 12)
        TGCard {
            TextField("Название", text: $title).font(.system(size: 17)).padding(.horizontal, 20).frame(height: 56)
            Divider().overlay(Theme.line).padding(.leading, 20)
            TextField("Описание", text: $about, axis: .vertical).lineLimit(2...8).font(.system(size: 17)).padding(.horizontal, 20).padding(.vertical, 16)
        }
        TGHint(text: "Любые подробности о \(isChannel ? "канале" : "группе"): чем он занимается, ссылки, правила.")
        if let e = error { Text(e).font(.subheadline).foregroundColor(Theme.danger).padding(.horizontal, 30).padding(.bottom, 8) }
        TGCard {
            Button { page = .type } label: { TGIconRow(icon: isChannel ? "megaphone.fill" : "person.3.fill", color: Color(hex: 0x2b8cff), title: "Тип " + kind, value: isPublic ? "Публичный" : "Частный") }
                .buttonStyle(RowButtonStyle())
            if isPublic && !uname.isEmpty {
                Divider().overlay(Theme.line).padding(.leading, 68)
                Button { page = .type } label: { TGIconRow(icon: "link", color: Color(hex: 0xffa33a), title: "Ссылка", value: "@" + uname) }.buttonStyle(RowButtonStyle())
            }
        }
        if isChannel {
            TGCard {
                Button { page = .discussion } label: {
                    TGIconRow(icon: "bubble.left.and.bubble.right.fill", color: Color(hex: 0x5b6cff), title: "Обсуждение",
                              value: lumens.linked(chatId).flatMap { model.chat($0)?.title } ?? (lumens.linked(chatId) != nil ? "Группа" : "Добавить"))
                }.buttonStyle(RowButtonStyle())
                Divider().overlay(Theme.line).padding(.leading, 68)
                Button { page = .reactions } label: {
                    TGIconRow(icon: "heart.fill", color: Color(hex: 0xff4d6a), title: "Реакции", value: !rxOn ? "Выключены" : (rxSet.isSuperset(of: allReactions) ? "Все" : "\(rxSet.count)"))
                }.buttonStyle(RowButtonStyle())
            }
            .padding(.top, 14)
        }
        TGCard {
            Button { page = .admins } label: { TGIconRow(icon: "checkmark.shield.fill", color: Color(hex: 0x2bd67b), title: "Администраторы", value: "\(members.filter { $0.role != "member" }.count)") }
                .buttonStyle(RowButtonStyle())
            Divider().overlay(Theme.line).padding(.leading, 68)
            Button { page = .members } label: { TGIconRow(icon: "person.2.fill", color: Color(hex: 0x2b8cff), title: isChannel ? "Подписчики" : "Участники", value: "\(members.count)") }
                .buttonStyle(RowButtonStyle())
        }
        .padding(.top, 14)
        if !isChannel {
            GroupCallModeSection(chatId: chatId, showLoading: true).padding(.top, 18).padding(.horizontal, 2)
        }
    }

    @ViewBuilder private var typePage: some View {
        TGCard {
            Button { isPublic = false } label: { typeRow("Частный", "Попасть можно только по приглашению", !isPublic) }.buttonStyle(RowButtonStyle())
            Divider().overlay(Theme.line).padding(.leading, 20)
            Button { isPublic = true } label: { typeRow("Публичный", "Можно найти через поиск по адресу", isPublic) }.buttonStyle(RowButtonStyle())
        }
        .padding(.top, 8)
        if isPublic {
            Text("АДРЕС").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.top, 16).padding(.bottom, 6)
            TGCard {
                TextField("username", text: Binding(get: { uname }, set: { v in
                    uname = String(v.lowercased().filter { $0.isLetter || $0.isNumber || $0 == "_" }.prefix(32)); error = nil
                })).textInputAutocapitalization(.never).autocorrectionDisabled().font(.system(size: 17)).padding(.horizontal, 20).frame(height: 56)
            }
            TGHint(text: "Можно использовать a–z, 0–9 и _. Минимум 5 символов. Ссылка: " + (uname.isEmpty ? "..." : link))
            if uname.count >= 5 {
                Button("Скопировать ссылку") { UIPasteboard.general.string = link; model.say("Ссылка скопирована") }
                    .font(.system(size: 15, weight: .semibold)).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32)
            }
        }
        if let e = error { Text(e).font(.subheadline).foregroundColor(Theme.danger).padding(.horizontal, 30).padding(.top, 10) }
    }

    private func typeRow(_ t: String, _ s: String, _ on: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.system(size: 17)).foregroundColor(Theme.text)
                Text(s).font(.system(size: 13)).foregroundColor(Theme.muted)
            }
            Spacer()
            if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.a1) }
        }
        .padding(.horizontal, 20).frame(minHeight: 60).contentShape(Rectangle())
    }

    @ViewBuilder private var reactionsPage: some View {
        TGCard {
            Toggle("Реакции на посты", isOn: Binding(get: { rxOn }, set: { rxOn = $0; rxTouched = true }))
                .font(.system(size: 17)).padding(.horizontal, 20).frame(minHeight: 56)
        }
        .padding(.top, 8)
        if rxOn {
            Text("РАЗРЕШЁННЫЕ РЕАКЦИИ").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.top, 16).padding(.bottom, 6)
            TGCard {
                ForEach(Array(allReactions.enumerated()), id: \.element) { i, e in
                    if i > 0 { Divider().overlay(Theme.line).padding(.leading, 20) }
                    Button {
                        if rxSet.contains(e) { rxSet.remove(e) } else { rxSet.insert(e) }
                        rxTouched = true
                    } label: {
                        HStack {
                            Text(e).font(.system(size: 26))
                            Spacer()
                            Image(systemName: rxSet.contains(e) ? "checkmark.circle.fill" : "circle").font(.system(size: 22))
                                .foregroundColor(rxSet.contains(e) ? Theme.a1 : Theme.muted)
                        }
                        .padding(.horizontal, 20).padding(.vertical, 8).contentShape(Rectangle())
                    }.buttonStyle(BouncyButtonStyle())
                }
            }
            TGHint(text: "Подписчики смогут ставить только отмеченные реакции. Если не отмечено ничего, реакции будут выключены.")
        } else {
            TGHint(text: "Подписчики не смогут ставить реакции на посты.")
        }
    }

    @ViewBuilder private var discussionPage: some View {
        let lid = lumens.linked(chatId)
        if let lid {
            TGCard {
                TGIconRow(icon: "person.3.fill", color: Color(hex: 0x5b6cff), title: model.chat(lid)?.title ?? "Группа", value: "Привязана", chevron: false)
                Divider().overlay(Theme.line).padding(.leading, 68)
                Button { Task { if let e = await lumens.link(chatId, nil) { model.say(e) } else { model.say("Группа отвязана") } } } label: {
                    Text("Отвязать группу").font(.system(size: 17)).foregroundColor(Theme.danger).frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20).frame(height: 56).contentShape(Rectangle())
                }.buttonStyle(RowButtonStyle())
            }
            .padding(.top, 8)
            TGHint(text: "Под каждым постом канала появится кнопка «Комментарии». Комментарии хранятся в этой группе.")
        } else {
            let used = Set(lumens.cfg.values.compactMap { $0.linked })
            let cand = model.chats.filter { $0.type == "group" && $0.role == "owner" && !used.contains($0.id) }
            TGCard {
                Button {
                    Task {
                        if let gid = await lumens.createDiscussion(title: "Обсуждение: " + (title.isEmpty ? (chat?.displayName ?? "") : title)) {
                            await model.loadChats()
                            if let e = await lumens.link(chatId, gid) { model.say(e) } else { model.say("Обсуждение подключено") }
                        }
                    }
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "plus").foregroundColor(Theme.a1)
                        Text("Создать новую группу").font(.system(size: 17)).foregroundColor(Theme.a1)
                        Spacer()
                    }.padding(.horizontal, 20).frame(height: 56).contentShape(Rectangle())
                }.buttonStyle(RowButtonStyle())
                ForEach(cand) { g in
                    Divider().overlay(Theme.line).padding(.leading, 20)
                    Button {
                        Task { if let e = await lumens.link(chatId, g.id) { model.say(e) } else { model.say("Обсуждение подключено") } }
                    } label: {
                        HStack(spacing: 12) {
                            AvatarView(name: g.displayName, url: g.displayAvatar, color: g.displayColor, size: 38)
                            Text(g.displayName).font(.system(size: 17)).foregroundColor(Theme.text)
                            Spacer()
                        }.padding(.horizontal, 20).padding(.vertical, 10).contentShape(Rectangle())
                    }.buttonStyle(BouncyButtonStyle())
                }
            }
            .padding(.top, 8)
            TGHint(text: "Чтобы включить комментарии, создайте группу и привяжите её к каналу, либо выберите свою группу. Привязать можно только группу, где вы владелец.")
        }
    }

    @ViewBuilder private func list(admins: Bool) -> some View {
        let rows = admins ? members.filter { $0.role != "member" } : members
        TGCard {
            ForEach(Array(rows.enumerated()), id: \.element.userId) { i, m in
                if i > 0 { Divider().overlay(Theme.line).padding(.leading, 70) }
                Menu {
                    if m.userId != model.myId {
                        if owner && m.role != "owner" {
                            Button(m.role == "admin" ? "Снять админа" : "Сделать админом") {
                                Task { await model.setRole(chatId, m.userId, m.role == "admin" ? "member" : "admin"); members = await model.members(chatId) }
                            }
                        }
                        if m.role != "owner" && (owner || m.role != "admin") {
                            Button("Исключить", role: .destructive) { Task { await model.removeMember(chatId, m.userId); members = await model.members(chatId) } }
                        }
                    }
                } label: {
                    HStack(spacing: 12) {
                        AvatarView(name: model.displayName(m.userId), url: model.profiles[m.userId]?.avatarURL, color: model.profiles[m.userId]?.color ?? 0, size: 42)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(model.displayName(m.userId)).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                            Text(model.lastSeenText(m.userId)).font(.system(size: 13)).foregroundColor(Theme.muted)
                        }
                        Spacer()
                        if m.role != "member" { Text(m.role == "owner" ? "владелец" : "админ").font(.system(size: 13)).foregroundColor(Theme.a1) }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10).contentShape(Rectangle())
                }
            }
        }
        .padding(.top, 8)
        if admins { TGHint(text: owner ? "Нажмите на участника на вкладке «\(isChannel ? "Подписчики" : "Участники")», чтобы сделать его админом." : "Назначать администраторов может только владелец.") }
    }
}

/// Жалоба: причина и комментарий (её увидит только администрация Lumo)
struct ReportView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let target: ReportTarget
    @State private var reason: ReportReason = .spam
    @State private var comment = ""
    @State private var alsoBlock = false
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Причина", selection: $reason) {
                        ForEach(ReportReason.allCases) { r in Text(r.title).tag(r) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: { Text("Жалобу увидит только администрация Lumo. Укажите причину:") }
                Section("Комментарий (необязательно)") {
                    TextField("Что случилось?", text: $comment, axis: .vertical).lineLimit(2...5)
                }
                if let u = target.user, !model.blockedByMe.contains(u) {
                    Toggle("Также заблокировать пользователя", isOn: $alsoBlock)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle(target.message != nil ? "Жалоба на сообщение" : "Пожаловаться")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Отменить") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Отправить") {
                        busy = true
                        Task {
                            let ok = await model.report(user: target.user, chat: target.chat, message: target.message, reason: reason, comment: comment)
                            if ok, alsoBlock, let u = target.user { await model.setBlocked(u, true) }
                            busy = false
                            if ok { dismiss() }
                        }
                    }
                    .disabled(busy)
                }
            }
        }
    }
}

/// Выбор чата для пересылки
struct ForwardView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let messages: [Message]
    var link: URL? = nil
    @State private var q = ""
    /// можно выбрать сразу несколько чатов
    @State private var picked: [String] = []
    @State private var hideAuthor = false

    private var list: [ChatItem] {
        model.chats.filter { $0.canPost && (q.isEmpty || $0.displayName.lowercased().contains(q.lowercased())) }
    }

    @State private var note = ""
    @State private var sentParts: [String:Int] = [:]
    @State private var albumIDs: [String:String] = [:]
    @State private var onlySelected = false
    @EnvironmentObject private var appearance: Appearance
    @Environment(\.colorScheme) private var scheme
    @State private var repost: StoryPostDraft?
    @State private var showingStory = false
    @State private var busy = false
    @State private var failure = ""
    private func postItems(_ m: Message) -> [Message] {
        guard let key = m.meta["album"] as? String, !key.isEmpty,
              let rows = model.messages[m.chatId], let pos = rows.firstIndex(where: { $0.id == m.id }) else { return [m] }
        let same: (Message) -> Bool = {
            ($0.meta["album"] as? String) == key && $0.senderId == m.senderId && ["image","video"].contains($0.kind)
        }
        var lo = pos, hi = pos
        while lo > 0 && same(rows[lo-1]) { lo -= 1 }
        while hi+1 < rows.count && same(rows[hi+1]) { hi += 1 }
        return rows[lo...hi].filter { !$0.deleted && $0.id > 0 }
    }
    private var postURL: URL? {
        guard let m = messages.first, let c = model.chat(m.chatId) else { return nil }
        if c.isPublic, let name = c.username, !name.isEmpty {
            return URL(string:"https://lumomess.ru/#@" + name + "/" + String(m.id))
        }
        return URL(string:"https://lumomess.ru/#c=" + c.id + "/" + String(m.id))
    }
    private var recipients: [ChatItem] {
        let own = model.myId
        let counts = model.messages.mapValues { $0.suffix(100).filter { $0.senderId == own && !$0.deleted }.count }
        return list.filter { !onlySelected || picked.contains($0.id) }.sorted {
            let a = $0.isPrivate && $0.peerId == own ? 101 : counts[$0.id,default:0]
            let b = $1.isPrivate && $1.peerId == own ? 101 : counts[$1.id,default:0]
            return a > b
        }
    }

    @MainActor private func prepareStory(_ m: Message) async {
        busy = true
        defer { busy = false }
        guard let c=model.chat(m.chatId), c.isPublic, c.isChannel, !m.deleted else {return}
        let items=postItems(m)
        let media=items.filter { ["video_note","image","video"].contains($0.kind) }
        var pictures:[UIImage]=[]
        for row in media.prefix(4) {
            guard let url=row.mediaURL.flatMap(URL.init(string:)) else {continue}
            let picture:UIImage?
            if row.kind == "image" { picture=await ImageCache.shared.load(url) }
            else { picture=await Media.thumbnail(url.px) }
            guard let picture else { failure="Не удалось загрузить медиа. Попробуйте ещё раз";return }
            pictures.append(picture)
        }
        var avatar:UIImage?
        if let u=c.displayAvatar.flatMap(URL.init(string:)){avatar=await ImageCache.shared.load(u)}
        let custom=model.chatWalls[m.chatId]
        var background:UIImage?
        if let u=custom?.url.flatMap(URL.init(string:)),let wall=custom {
            if let im=await ImageCache.shared.load(u) {
                let bg=Image(uiImage:im).resizable().scaledToFill().frame(width:360,height:640).clipped().blur(radius:wall.blur ? 14:0).overlay(Color.black.opacity(Double(wall.dim)/100))
                let wr=ImageRenderer(content:bg);wr.scale=3;background=wr.uiImage
            }
        } else {
            let wr=ImageRenderer(content:ChatWallpaper(index:appearance.wall,custom:custom).frame(width:360,height:640).environment(\.colorScheme,scheme))
            wr.scale=3;background=wr.uiImage
        }
        let text=items.compactMap{$0.body}.filter{!$0.isEmpty}.joined(separator:"\n")
        let card=StoryPostCard(title:c.displayName,avatar:avatar,pictures:pictures,rows:media,bodyText:text,time:Fmt.clock(m.createdAt)).environment(\.colorScheme,scheme)
        let cr=ImageRenderer(content:card);cr.scale=3
        guard let im=cr.uiImage,let background else {failure="Не удалось создать предпросмотр";return}
        let scale=min(1,490/im.size.height)
        let w=im.size.width*scale,h=im.size.height*scale
        let fmt=UIGraphicsImageRendererFormat();fmt.scale=3
        let layer=UIGraphicsImageRenderer(size:CGSize(width:360,height:640),format:fmt).image{ _ in
            im.draw(in:CGRect(x:(360-w)/2,y:(640-h)/2,width:w,height:h))
        }
        repost=StoryPostDraft(layer:layer,wall:background,chat:c.id,message:m.id,width:w/360,height:h/640)
        showingStory=true
    }
    private func cell(_ c: ChatItem) -> some View {
        let chosen = picked.contains(c.id)
        return Button {
            withAnimation(Motion.snappy) {
                if chosen { picked.removeAll { $0 == c.id } } else { picked.append(c.id) }
                if picked.isEmpty { onlySelected = false }
            }
        } label: {
            VStack(spacing:5) {
                AvatarView(name:c.displayName,url:c.displayAvatar,color:c.displayColor,size:52)
                    .padding(3).overlay(Circle().stroke(Color.blue,lineWidth:chosen ? 2 : 0))
                    .overlay(alignment:.bottomTrailing) { if chosen { Image(systemName:"checkmark.circle.fill").foregroundColor(.blue).background(.white,in:Circle()) } }
                Text(c.isPrivate && c.peerId == model.myId ? "Избранное" : c.displayName)
                    .font(.system(size:11,weight:.medium)).lineLimit(2).frame(height:29,alignment:.top)
                    .foregroundColor(chosen ? Theme.a1 : .primary)

            }.frame(maxWidth:.infinity)
        }.buttonStyle(.plain)
    }
    private func postSheet(_ m: Message, _ url: URL) -> some View {
        VStack(spacing:12) {
            HStack {
                Button { dismiss() } label: { Image(systemName:"xmark").frame(width:42,height:42).background(.thinMaterial,in:Circle()) }
                VStack {
                    Text("Поделиться").bold()
                    Text(picked.isEmpty ? "Выберите чаты" : picked.compactMap { model.chat($0)?.displayName }.joined(separator:", "))
                        .font(.caption).foregroundColor(.secondary).lineLimit(1)
                }.frame(maxWidth:.infinity)
                ShareLink(item:url,subject:Text("Публикация в Люмо"),message:Text((model.chat(m.chatId)?.displayName ?? "Канал")+" · Люмо"),preview:SharePreview(Text((model.chat(m.chatId)?.displayName ?? "Канал")+" · Люмо"),image:Image(systemName:"bubble.left.fill"))) { Image(systemName:"square.and.arrow.up").frame(width:42,height:42).background(.thinMaterial,in:Circle()) }
            }
            HStack {
                Image(systemName:"magnifyingglass")
                TextField("Поиск",text:$q)
                Button { onlySelected.toggle() } label: { Image(systemName:onlySelected ? "person.2.fill" : "person.2.badge.plus").frame(width:44,height:44) }.disabled(picked.isEmpty)
            }.padding(.horizontal,12).background(.thinMaterial,in:Capsule())
            ScrollView {
                LazyVGrid(columns:[GridItem(.adaptive(minimum:61),spacing:5)],spacing:10) {
                    if q.isEmpty && !onlySelected && model.chat(m.chatId)?.isPublic == true {
                        Button { Task { await prepareStory(m) } } label: {
                            VStack(spacing:5) {
                                Image(systemName:"arrow.triangle.2.circlepath").font(.title2).foregroundColor(.white).frame(width:54,height:54).background(Theme.accent,in:Circle())
                                Text("Репост в истории").font(.system(size:11)).frame(height:29)
                            }
                        }
                    }
                    if q.isEmpty && !onlySelected && !model.chats.contains(where: { $0.isPrivate && $0.peerId == model.myId }) {
                        Button { Task { await pickSaved() } } label: {
                            VStack(spacing:5) {
                                Image(systemName:"bookmark.fill").foregroundColor(.white).frame(width:54,height:54).background(Color.blue,in:Circle())
                                Text("Избранное").font(.system(size:11)).frame(height:29)
                            }
                        }
                    }
                    ForEach(recipients) { c in cell(c) }
                }
            }.scrollDismissesKeyboard(.interactively)
            if !failure.isEmpty { Text(failure).font(.caption).foregroundColor(.red) }
            if !picked.isEmpty { TextField("Подпись…",text:$note,axis:.vertical).lineLimit(1...3).padding(12).background(.thinMaterial,in:Capsule()) }
            Button {
                if picked.isEmpty { UIPasteboard.general.url = url; dismiss(); model.say("Ссылка скопирована") }
                else { Task { await sendPost(m) } }
            } label: {
                Label(picked.isEmpty ? "Скопировать ссылку" : "Отправить  \(picked.count)",systemImage:picked.isEmpty ? "link":"paperplane.fill").font(.headline).foregroundColor(.white)
                    .frame(maxWidth:.infinity).padding(.vertical,14).background(Theme.accent,in:Capsule()).overlay(Capsule().stroke(.white.opacity(0.28)))
            }
        }.disabled(busy).overlay { if busy { ProgressView() } }.padding(14).interactiveDismissDisabled(busy)
        .presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
        .fullScreenCover(isPresented:$showingStory) { AddStoryView(repost:repost).environmentObject(model) }
    }
    @MainActor private func pickSaved() async {
        guard let uid = model.myId, !busy else { return }
        busy = true
        defer { busy = false }
        let result = try? await API.shared.rpc("lm_open_dm", ["p_other":uid])
        await model.loadChats()
        if let id = result as? String, model.chat(id) != nil { picked.append(id) }
        else { failure = "Не удалось открыть Избранное" }
    }
    @MainActor private func sendPost(_ m: Message) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        await ProtStore.shared.load(m.chatId)
        guard ProtStore.shared.map[m.chatId] == false else { failure = "Пересылка недоступна"; return }
        let caption = note.trimmingCharacters(in:.whitespacesAndNewlines)
        var lostNote = false
        let items = postItems(m)
        guard !items.isEmpty else { failure = "Пост недоступен"; return }
        for id in picked {
            let album = albumIDs[id] ?? UUID().uuidString
            albumIDs[id] = album
            for var part in items.dropFirst(sentParts[id] ?? 0) {
                if items.count > 1 { part.meta["album"] = album }
                guard await model.forward(part,to:id,quiet:true) else { break }
                sentParts[id,default:0] += 1
            }
            if sentParts[id] == items.count {
                picked.removeAll { $0 == id }
                if !caption.isEmpty {
                    let ok = await model.send(chatId:id,kind:"text",body:caption)
                    if !ok { lostNote = true }
                }
            }
        }
        if picked.isEmpty { dismiss(); model.say(lostNote ? "Не все подписи отправлены" : "Пост отправлен") }
        else { failure = "Не удалось отправить в оставшиеся чаты" }
    }
    @ViewBuilder var body: some View {
        if messages.count == 1, let m = messages.first, model.chat(m.chatId)?.isChannel == true, let url = postURL {
            postSheet(m,url)
        } else { ordinarySheet }
    }
    private var ordinarySheet: some View {
        NavigationStack {
            VStack(spacing: 8) {
                VStack(spacing:4) {
                    if !picked.isEmpty {
                        ScrollViewReader { reader in
                            ScrollView(.horizontal,showsIndicators:false) {
                                HStack(spacing:6) {
                                    ForEach(picked,id:\.self) { id in
                                        if let c = model.chat(id) {
                                            Button {
                                                withAnimation(Motion.snappy) { picked.removeAll { $0 == id } }
                                            } label: {
                                                HStack(spacing:5) {
                                                    AvatarView(name:c.displayName,url:c.displayAvatar,color:c.displayColor,size:28)
                                                    Text(c.displayName).font(.footnote.weight(.medium)).lineLimit(1).frame(maxWidth:112)
                                                    Image(systemName:"xmark").font(.caption.bold())
                                                }.padding(5).padding(.trailing,6).background(Theme.a1.opacity(0.14),in:Capsule())
                                            }.buttonStyle(.plain).id(id).accessibilityLabel("Убрать " + c.displayName)
                                        }
                                    }
                                }.padding(.horizontal,7)
                            }.onChange(of:picked) { values in
                                if let last = values.last { withAnimation(Motion.snappy) { reader.scrollTo(last,anchor:.trailing) } }
                            }
                        }
                    }
                    SearchField(placeholder:"Кому переслать?",text:$q)
                }.padding(.top,picked.isEmpty ? 0 : 6).background(Theme.panel,in:RoundedRectangle(cornerRadius:23)).padding(.horizontal,14)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(list) { c in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    if let k = picked.firstIndex(of: c.id) { picked.remove(at: k) } else { picked.append(c.id); q = "" }
                                }
                            } label: {
                                HStack(spacing: 0) {
                                    ChatRow(chat: c)
                                    Image(systemName: picked.contains(c.id) ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 23)).foregroundColor(picked.contains(c.id) ? Theme.a1 : Theme.muted.opacity(0.5))
                                        .padding(.trailing, 12)
                                        .scaleEffect(picked.contains(c.id) ? 1.08 : 1)
                                }
                            }
                            .buttonStyle(RowButtonStyle())
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 110)
                }
            }
            .padding(.top, 8)
            .background(Theme.bg.ignoresSafeArea())
            .overlay(alignment: .bottom) {
                if !picked.isEmpty {
                    VStack(spacing: 10) {
                        if link == nil {
                        Toggle(isOn: $hideAuthor) {
                            Label("Скрыть автора", systemImage: "person.crop.circle.badge.xmark").font(.system(size: 15, weight: .medium))
                        }
                        .tint(Theme.a1)
                        }
                        Button { send() } label: {
                            Text(picked.count == 1 ? "Переслать" : "Переслать в \(picked.count) чата")
                                .font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).frame(height: 50)
                                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(BouncyButtonStyle())
                    }
                    .padding(14)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 10).padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: picked.isEmpty)
            .navigationTitle(picked.isEmpty ? "Переслать" : "Выбрано: \(picked.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Отменить") { dismiss() } } }
        }
    }

    private func send() {
        let targets = picked, msgs = messages, hide = hideAuthor
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss()
        Task {
            if let link {
                var sent = 0
                for target in targets {
                    if await model.send(chatId:target, kind:"text", body:link.absoluteString) { sent += 1 }
                }
                model.say(sent == targets.count ? "Ссылка отправлена" : "Отправлено в \(sent) из \(targets.count) чатов")
                return
            }
            for t in targets { for m in msgs { await model.forward(m, to: t, quiet: true, hideAuthor: hide) } }
            model.say(targets.count > 1 ? "Переслано в \(targets.count) чата" : (msgs.count > 1 ? "Сообщения пересланы" : "Сообщение переслано"))
        }
    }
}

/// Поиск по сообщениям чата
struct ChatSearchView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let chatId: String
    let jump: (Int) -> Void
    @State private var q = ""
    @State private var results: [Message] = []
    @State private var busy = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                SearchField(placeholder: "Поиск по сообщениям", text: $q).padding(.horizontal, 14)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if busy { ProgressView().frame(maxWidth: .infinity).padding(20) }
                        else if !q.isEmpty && results.isEmpty { Text("Ничего не найдено").foregroundColor(Theme.muted).frame(maxWidth: .infinity).padding(20) }
                        ForEach(results) { m in
                            Button {
                                dismiss()
                                jump(m.id)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(model.displayName(m.senderId)).font(.subheadline.weight(.bold)).foregroundColor(Theme.a2)
                                        Spacer()
                                        Text(Fmt.time(m.createdAt)).font(.caption).foregroundColor(Theme.muted)
                                    }
                                    Text(m.body ?? "").foregroundColor(Theme.text).lineLimit(3)
                                }
                                .padding(.horizontal, 14).padding(.vertical, 10)
                            }
                            .buttonStyle(RowButtonStyle())
                        }
                    }
                }
            }
            .padding(.top, 8)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Поиск по чату")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { dismiss() } } }
            .onChange(of: q) { t in
                let s = t.trimmingCharacters(in: .whitespaces)
                guard s.count >= 2 else { results = []; return }
                busy = true
                Task {
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    guard s == q.trimmingCharacters(in: .whitespaces) else { return }
                    results = await model.searchMessages(chatId, s)
                    busy = false
                }
            }
        }
    }
}

/// Выбор людей (контакты + глобальный поиск)
struct PeoplePicker: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let title: String
    var exclude: Set<String> = []
    var buttonTitle = "Добавить"
    var callsOnly = false
    let done: ([String]) -> Void

    @State private var q = ""
    @State private var picked: [String] = []
    @State private var found: [SearchResult] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                SearchField(placeholder: "Имя или @юзернейм", text: $q).padding(.horizontal, 14)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        let list = (q.isEmpty ? model.contacts : found.filter { $0.kind == "user" }.map { $0.id })
                            .filter { !exclude.contains($0) && $0 != model.myId && (!callsOnly || !model.isBotUser($0)) }
                        if list.isEmpty {
                            Text(q.isEmpty ? "Контактов пока нет — найдите людей через поиск" : "Никого не найдено")
                                .foregroundColor(Theme.muted).frame(maxWidth: .infinity).padding(24)
                        }
                        ForEach(list, id: \.self) { id in
                            Button {
                                if let i = picked.firstIndex(of: id) { picked.remove(at: i) } else { picked.append(id) }
                            } label: {
                                HStack(spacing: 12) {
                                    let r = found.first { $0.id == id }
                                    AvatarView(name: model.profiles[id]?.name ?? r?.name ?? "", url: model.profiles[id]?.avatarURL ?? r?.avatarURL,
                                               color: model.profiles[id]?.color ?? r?.color ?? 0, size: 44, online: model.isOnline(id))
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(model.profiles[id] != nil ? model.displayName(id) : (r?.name ?? "")).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                                        Text("@" + (model.profiles[id]?.username ?? r?.username ?? "")).font(.caption).foregroundColor(Theme.muted)
                                    }
                                    Spacer()
                                    Image(systemName: picked.contains(id) ? "checkmark.circle.fill" : "circle")
                                        .font(.title3).foregroundColor(picked.contains(id) ? Theme.a1 : Theme.muted)
                                }
                                .padding(.horizontal, 14).padding(.vertical, 8)
                            }
                            .buttonStyle(RowButtonStyle())
                        }
                    }
                }
            }
            .padding(.top, 8)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Отменить") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(buttonTitle + (picked.isEmpty ? "" : " (\(picked.count))")) { done(picked); dismiss() }.disabled(picked.isEmpty)
                }
            }
            .onChange(of: q) { t in
                let s = t.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "")
                guard !s.isEmpty else { found = []; return }
                Task {
                    try? await Task.sleep(nanoseconds: 300_000_000)
                    guard s == q.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "") else { return }
                    found = await model.search(s)
                }
            }
        }
    }
}

/// Single recipient for wallet and Premium; group selection stays unchanged.
struct WalletRecipientPicker: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    let premium: Bool
    let done: (String) -> Void
    @State private var query = ""
    @State private var selected: String?
    @State private var found: [SearchResult] = []
    @State private var remembered: [String: SearchResult] = [:]
    @State private var searching = false
    private var accent: Color { premium ? Color(hex: 0xC89A53) : Theme.a1 }
    private var term: String { query.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "@", with: "") }
    private func eligible(_ id: String) -> Bool { id != model.myId && model.profiles[id]?.isBot != true }
    private var contacts: [String] {
        var seen = Set<String>()
        return model.contacts.filter { eligible($0) && seen.insert($0).inserted }
    }
    private var frequent: [String] {
        var seen = Set<String>()
        let chats = model.chats.filter { $0.isPrivate && !$0.peerBot && $0.lastId != nil }.sorted {
            let ac = model.messages[$0.id]?.count ?? 0, bc = model.messages[$1.id]?.count ?? 0
            return ac != bc ? ac > bc : ($0.lastAt ?? .distantPast) > ($1.lastAt ?? .distantPast)
        }
        return Array(chats.compactMap { $0.peerId }.filter { eligible($0) && seen.insert($0).inserted }.prefix(8))
    }
    private func name(_ id: String) -> String { model.profiles[id] != nil ? model.displayName(id) : remembered[id]?.name ?? model.displayName(id) }
    private func username(_ id: String) -> String { model.profiles[id]?.username ?? remembered[id]?.username ?? "" }
    private func avatar(_ id: String, size: CGFloat) -> some View {
        AvatarView(name: name(id), url: model.profiles[id]?.avatarURL ?? remembered[id]?.avatarURL, color: model.profiles[id]?.color ?? remembered[id]?.color ?? 0, size: size)
    }
    private var results: [String] {
        if term.isEmpty { return contacts }
        let local = (contacts + frequent).filter { (name($0) + " " + username($0)).localizedCaseInsensitiveContains(term) }
        var seen = Set<String>()
        return (local + found.filter { $0.kind == "user" }.map { $0.id }).filter { eligible($0) && seen.insert($0).inserted }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    if premium {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Подарите Lumo Premium").font(.headline)
                                Text("Особый подарок для близкого человека").font(.caption).opacity(0.82)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "crown.fill").font(.system(size: 42, weight: .semibold)).foregroundColor(Color(hex: 0xFFE0A6))
                        }.foregroundColor(.white).padding(16)
                            .background(LinearGradient(colors: [Color(hex: 0x493269),Color(hex: 0x9E7656)],startPoint: .topLeading,endPoint: .bottomTrailing),in: RoundedRectangle(cornerRadius: 21))
                    }
                    SearchField(placeholder: "Поиск по имени или @username", text: $query)
                    if term.isEmpty && !frequent.isEmpty {
                        Text("Частые контакты").font(.subheadline.weight(.semibold)).foregroundColor(Theme.text)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(frequent,id: \.self) { id in
                                    Button { choose(id) } label: {
                                        VStack(spacing: 7) {
                                            avatar(id,size: 55).overlay(Circle().strokeBorder(selected == id ? accent : .clear,lineWidth: 2.5).padding(-3))
                                            Text(name(id)).font(.caption).foregroundColor(Theme.text).lineLimit(1)
                                        }.frame(width: 76)
                                    }.buttonStyle(BouncyButtonStyle(drop: true))
                                }
                            }.padding(4)
                        }
                    }
                    Text(term.isEmpty ? "Все контакты" : "Результаты поиска").font(.subheadline.weight(.semibold)).foregroundColor(Theme.text)
                    if results.isEmpty {
                        VStack(spacing: 9) {
                            if searching { ProgressView() }
                            Text(searching ? "Поиск…" : term.isEmpty ? "Найдите пользователя через поиск" : "Никого не найдено").font(.subheadline).foregroundColor(Theme.muted)
                        }.frame(maxWidth: .infinity).padding(25)
                    } else {
                        LazyVStack(spacing: 3) {
                            ForEach(results,id: \.self) { id in
                                Button { choose(id) } label: {
                                    HStack(spacing: 12) {
                                        avatar(id,size: 45)
                                        VStack(alignment: .leading,spacing: 3) {
                                            Text(name(id)).font(.system(size: 16,weight: .semibold)).foregroundColor(Theme.text).lineLimit(1)
                                            if !username(id).isEmpty { Text("@" + username(id)).font(.caption).foregroundColor(Theme.muted).lineLimit(1) }
                                        }
                                        Spacer(minLength: 4)
                                        Image(systemName: selected == id ? "checkmark.circle.fill" : "circle").font(.system(size: 23)).foregroundColor(selected == id ? accent : Theme.muted)
                                    }.padding(10).contentShape(Rectangle())
                                        .background(selected == id ? accent.opacity(0.12) : .clear,in: RoundedRectangle(cornerRadius: 16))
                                        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected == id ? accent.opacity(0.7) : .clear,lineWidth: 1))
                                }.buttonStyle(RowButtonStyle()).accessibilityAddTraits(selected == id ? .isSelected : [])
                            }
                        }.padding(4).background(Theme.panel,in: RoundedRectangle(cornerRadius: 20))
                    }
                }.padding(16)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 11) {
                    if let id = selected {
                        HStack(spacing: 10) {
                            avatar(id,size: 36)
                            VStack(alignment: .leading,spacing: 2) {
                                Text(name(id)).font(.subheadline.weight(.semibold)).foregroundColor(Theme.text).lineLimit(1)
                                Text("Получатель").font(.caption).foregroundColor(Theme.muted)
                            }
                            Spacer()
                            Button { selected = nil } label: { Image(systemName: "xmark").font(.system(size: 13,weight: .semibold)).frame(width: 34,height: 34).lumoGlass(Circle(),interactive: true) }.accessibilityLabel("Снять выбор")
                        }
                    } else { Text("Выберите одного получателя").font(.caption).foregroundColor(Theme.muted) }
                    Button {
                        guard let id = selected, eligible(id) else { return }
                        done(id); dismiss()
                    } label: {
                        Text(premium ? "Выбрать тариф" : "Продолжить").font(.headline).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity).frame(minHeight: 52).lumoGlass(Capsule(),interactive: true,tint: accent)
                    }.buttonStyle(BouncyButtonStyle(drop: true)).disabled(selected == nil)
                }.padding(16).background(Theme.bg.ignoresSafeArea(edges: .bottom))
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(premium ? "Кому подарить Premium" : "Кому отправить люмены")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark",label: "Закрыть") { dismiss() } } }
            .task(id: term) {
                let q = term
                found = []
                guard !q.isEmpty else { searching = false; return }
                searching = true
                do { try await Task.sleep(nanoseconds: 280_000_000) } catch { return }
                let matches = await model.search(q)
                guard !Task.isCancelled, q == term else { return }
                found = matches
                for item in matches where item.kind == "user" { remembered[item.id] = item }
                searching = false
            }
        }
    }
    private func choose(_ id: String) {
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(reduced ? nil : .spring(response: 0.3,dampingFraction: 0.85)) { selected = id }
    }
}

/// Новый чат: группа, канал или сообщение человеку. Канал и группа создаются мастером из нескольких экранов (как в Telegram)
struct NewChatView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    enum Step { case menu, intro, details, type, members }

    @State private var step: Step = .menu
    @State private var mode = "group"
    @State private var title = ""
    @State private var about = ""
    @State private var isPublic = false
    @State private var username = ""
    @State private var invite = NewChatView.makeCode()
    @State private var requests = false
    @State private var noCopy = false
    @State private var members: [String] = []
    @State private var pickMembers = false
    @State private var busy = false
    @State private var avatarPick: PhotosPickerItem?
    @State private var avatar: UIImage?
    @FocusState private var titleFocus: Bool

    static func makeCode() -> String { String((0..<16).map { _ in "abcdef0123456789".randomElement()! }) }

    private var isChannel: Bool { mode == "channel" }
    private var noun: String { isChannel ? "канал" : "группу" }
    private var nounOf: String { isChannel ? "канала" : "группы" }
    private var cleanName: String { username.replacingOccurrences(of: "@", with: "").trimmingCharacters(in: .whitespaces) }
    private var link: String { "https://lumomess.ru/#+" + invite }
    private var linkShown: String { "lumomess.ru/…#+" + invite }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            switch step {
            case .menu: menu.transition(.opacity)
            case .intro: intro.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            case .details: details.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            case .type: typeScreen.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            case .members: membersScreen.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.88), value: step)
        .sheet(isPresented: $pickMembers) {
            PeoplePicker(title: isChannel ? "Подписчики" : "Участники", buttonTitle: "Готово") { members = $0 }.environmentObject(model)
        }
        .onChange(of: avatarPick) { item in
            guard let item = item else { return }
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) { avatar = img }
                avatarPick = nil
            }
        }
    }

    // MARK: шапка мастера

    private func header(_ title: String, next: String? = nil, nextEnabled: Bool = true, back: @escaping () -> Void, onNext: @escaping () -> Void = {}) -> some View {
        ZStack {
            Text(title).font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
            HStack {
                Button(action: back) {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                        .frame(width: 46, height: 46).lumoGlass(Circle(), interactive: true)
                }
                Spacer()
                if let n = next {
                    Button(action: onNext) {
                        Text(n).font(.system(size: 17, weight: .semibold))
                            .foregroundColor(nextEnabled ? Theme.a1 : Theme.muted)
                            .padding(.horizontal, 18).frame(height: 46).lumoGlass(Capsule(), interactive: true)
                    }
                    .disabled(!nextEnabled)
                }
            }
        }
        .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 6)
    }

    // MARK: 0. выбор

    private var menu: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Новый чат").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
            }
            .frame(maxWidth: .infinity).overlay(alignment: .leading) {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.a1).frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true) }.accessibilityLabel("Закрыть")
            }
            .padding(.horizontal, 16).padding(.vertical, 16)
            ScrollView {
                VStack(spacing: 12) {
                    SettingsGroup {
                        Button { mode = "group"; step = .details } label: { SettingsRow(icon: "person.2.fill", color: Color(hex: 0x2bd67b), title: "Новая группа", subtitle: "Общение с несколькими людьми") }
                        Divider().overlay(Theme.line)
                        Button { mode = "channel"; step = .intro } label: { SettingsRow(icon: "megaphone.fill", color: Color(hex: 0xff8a3d), title: "Новый канал", subtitle: "Публикации для подписчиков") }
                        Divider().overlay(Theme.line)
                        Button { dismiss(); Task { await model.openBotFather() } } label: { SettingsRow(icon: "cpu", color: Color(hex: 0x7c5cff), title: "Создать бота", subtitle: "Конструктор ботов и мини-приложений") }
                        Divider().overlay(Theme.line)
                        Button { Task { await model.openSaved(); dismiss() } } label: { SettingsRow(icon: "bookmark.fill", color: Color(hex: 0x3a7bff), title: "Избранное", subtitle: "Заметки для себя") }
                    }
                    SectionTitle(text: "Контакты")
                    SettingsGroup {
                        if model.contacts.isEmpty {
                            Text("Контактов пока нет — найдите людей через поиск на вкладке «Чаты»")
                                .font(.subheadline).foregroundColor(Theme.muted).padding(12)
                        }
                        ForEach(model.contacts, id: \.self) { id in
                            Button { dismiss(); Task { await model.openDM(id) } } label: {
                                HStack(spacing: 12) {
                                    AvatarView(name: model.displayName(id), url: model.profiles[id]?.avatarURL, color: model.profiles[id]?.color ?? 0, size: 42, online: model.isOnline(id))
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(model.displayName(id)).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                                        Text(model.lastSeenText(id)).font(.caption).foregroundColor(Theme.muted)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    // MARK: 1. «Что такое канал?»

    private var intro: some View {
        VStack(spacing: 0) {
            HStack {
                Button { step = .menu } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                        .frame(width: 46, height: 46).lumoGlass(Circle(), interactive: true)
                }
                Spacer()
            }
            .padding(.horizontal, 14).padding(.top, 12)
            Spacer()
            ChannelIntroArt().frame(height: 250)
            Spacer()
            Text("Что такое канал?").font(.system(size: 28, weight: .bold)).foregroundColor(Theme.text)
            Text("Каналы — инструмент, который позволяет транслировать сообщения на большую аудиторию.")
                .font(.system(size: 19)).foregroundColor(Theme.text).multilineTextAlignment(.center)
                .padding(.horizontal, 30).padding(.top, 14)
            Spacer()
            GradientButton(title: "Создать канал") { step = .details }
                .padding(.horizontal, 18).padding(.bottom, 26)
        }
        .background(Theme.bg.ignoresSafeArea())
    }

    // MARK: 2. название, фото, описание

    private var details: some View {
        VStack(spacing: 0) {
            header("Создать " + noun, next: "Далее", nextEnabled: !title.trimmingCharacters(in: .whitespaces).isEmpty,
                   back: { step = isChannel ? .intro : .menu }, onNext: { titleFocus = false; step = .type })
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 16) {
                        PhotosPicker(selection: $avatarPick, matching: .images) {
                            ZStack {
                                Circle().fill(Theme.a1.opacity(0.12))
                                if let a = avatar {
                                    Image(uiImage: a).resizable().scaledToFill().clipShape(Circle())
                                } else {
                                    Image(systemName: "camera.fill").font(.system(size: 26)).foregroundColor(Theme.a1)
                                }
                            }
                            .frame(width: 76, height: 76)
                        }
                        TextField(isChannel ? "Название канала" : "Название группы", text: $title)
                            .font(.system(size: 20)).focused($titleFocus)
                    }
                    .padding(18)
                    .background(Theme.panel2, in: RoundedRectangle(cornerRadius: 28))

                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Описание", text: $about, axis: .vertical).lineLimit(1...5)
                            .font(.system(size: 19))
                            .padding(.horizontal, 18).padding(.vertical, 16)
                            .background(Theme.panel2, in: RoundedRectangle(cornerRadius: 26))
                        Text("Можете указать дополнительное описание " + nounOf + ".")
                            .font(.system(size: 15)).foregroundColor(Theme.muted).padding(.horizontal, 10)
                    }
                }
                .padding(.horizontal, 14).padding(.top, 12)
            }
        }
        .onAppear { titleFocus = true }
    }

    // MARK: 3. тип, ссылка, заявки, копирование

    private var typeScreen: some View {
        VStack(spacing: 0) {
            header("Тип " + nounOf, next: "Далее", nextEnabled: !isPublic || cleanName.count >= 5,
                   back: { step = .details }, onNext: { step = .members })
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    SectionTitle(text: "Ссылка")
                    card {
                        typeRow("Публичная", on: isPublic) { withAnimation(Motion.snappy) { isPublic = true } }
                        Divider().overlay(Theme.line).padding(.leading, 56)
                        typeRow("Частная", on: !isPublic) { withAnimation(Motion.snappy) { isPublic = false } }
                    }
                    footnote(isPublic ? "Публичные \(isChannel ? "каналы" : "группы") можно найти через поиск, вступить в них может любой пользователь."
                                      : "На частные \(isChannel ? "каналы" : "группы") можно вступить только по ссылке-приглашению.")

                    if isPublic {
                        HStack(spacing: 0) {
                            Text("@").font(.system(size: 19)).foregroundColor(Theme.text)
                            TextField("ссылка", text: $username)
                                .font(.system(size: 19))
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                        }
                        .padding(.horizontal, 18).frame(height: 56)
                        .background(Theme.panel2, in: RoundedRectangle(cornerRadius: 28))
                        .padding(.horizontal, 14).padding(.top, 14)
                        footnote("Если у \(nounOf) будет постоянная публичная ссылка, другие пользователи смогут найти \(isChannel ? "его" : "её") и вступить.")
                        footnote("Можно использовать латиницу (a-z), цифры (0-9) и подчёркивание. Минимальная длина — 5 символов.")
                    } else {
                        SectionTitle(text: "Ссылка-приглашение").padding(.top, 14)
                        card {
                            VStack(spacing: 10) {
                                HStack {
                                    Text(linkShown).font(.system(size: 18)).foregroundColor(Theme.text).lineLimit(1).truncationMode(.middle)
                                        .frame(maxWidth: .infinity)
                                    Menu {
                                        Button { UIPasteboard.general.string = link; model.say("Ссылка скопирована") } label: { Label("Копировать", systemImage: "doc.on.doc") }
                                        Button { invite = NewChatView.makeCode() } label: { Label("Создать новую", systemImage: "arrow.triangle.2.circlepath") }
                                    } label: {
                                        Image(systemName: "ellipsis").font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                                            .frame(width: 34, height: 34).background(Circle().fill(Theme.muted.opacity(0.7)))
                                    }
                                }
                                .padding(.horizontal, 14).frame(height: 52)
                                .background(Theme.bg, in: Capsule())
                                ShareLink(item: link) {
                                    Text("Поделиться").font(.headline).foregroundColor(.white)
                                        .frame(maxWidth: .infinity, minHeight: 52).background(Theme.accent, in: Capsule())
                                }
                            }
                            .padding(10)
                        }
                        footnote("По этой ссылке можно вступить в \(isChannel ? "канал" : "группу"). Вы можете сбросить её в любой момент.")
                        card {
                            Toggle("Заявки на вступление", isOn: $requests).tint(Theme.a1)
                                .font(.system(size: 18)).padding(.horizontal, 18).padding(.vertical, 12)
                        }
                        .padding(.top, 14)
                        footnote("Новые участники смогут вступить в \(isChannel ? "канал" : "группу") только после одобрения заявки администратором.")
                    }

                    SectionTitle(text: "Сохранение и копирование материалов").padding(.top, 14)
                    card {
                        Toggle("Запретить копирование", isOn: $noCopy).tint(Theme.a1)
                            .font(.system(size: 18)).padding(.horizontal, 18).padding(.vertical, 12)
                    }
                    footnote(isChannel ? "Подписчики смогут копировать, сохранять или пересылать материалы из канала." : "Участники смогут копировать, сохранять или пересылать материалы из группы.")
                    Color.clear.frame(height: 30)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(spacing: 0) { c() }
            .background(Theme.panel2, in: RoundedRectangle(cornerRadius: 26))
            .padding(.horizontal, 14)
    }

    private func footnote(_ t: String) -> some View {
        Text(t).font(.system(size: 14.5)).foregroundColor(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 28).padding(.top, 4)
    }

    private func typeRow(_ t: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: "checkmark").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.a1)
                    .opacity(on ? 1 : 0).frame(width: 28)
                Text(t).font(.system(size: 19)).foregroundColor(Theme.text)
                Spacer()
            }
            .padding(.horizontal, 18).frame(height: 58).contentShape(Rectangle())
        }
    }

    // MARK: 4. участники и создание

    private var membersScreen: some View {
        VStack(spacing: 0) {
            header(isChannel ? "Подписчики" : "Участники", back: { step = .type })
            VStack(spacing: 14) {
                Button { pickMembers = true } label: {
                    SettingsRow(icon: "person.badge.plus", color: Color(hex: 0x2bd67b),
                                title: members.isEmpty ? (isChannel ? "Добавить подписчиков" : "Добавить участников") : "Выбрано: \(members.count)")
                }
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Theme.panel2, in: RoundedRectangle(cornerRadius: 26))
                footnote("Это необязательно — людей можно позвать позже по ссылке или из списка контактов.")
                Spacer()
                GradientButton(title: isChannel ? "Создать канал" : "Создать группу", loading: busy) { create() }
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 14).padding(.top, 12)
        }
    }

    private func create() {
        busy = true
        Task {
            let id = await model.createChat(type: mode, title: title.trimmingCharacters(in: .whitespaces), description: about, members: members,
                                            username: isPublic ? cleanName : nil, protected: noCopy, requests: isPublic ? false : requests,
                                            invite: invite, avatar: avatar)
            busy = false
            if id != nil { dismiss() }
        }
    }
}

/// Иллюстрация «Что такое канал?»: телефон, шапка канала и просмотры
struct ChannelIntroArt: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30).fill(Color(hex: 0xb9d8f6)).frame(width: 150, height: 230)
                .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color(hex: 0x3b4a5c), lineWidth: 5))
                .overlay(alignment: .top) { Capsule().fill(Color(hex: 0x3b4a5c)).frame(width: 52, height: 9).padding(.top, 6) }
            Image(systemName: "megaphone.fill").font(.system(size: 64)).foregroundColor(Color(hex: 0x3b4a5c)).offset(y: 40)
            RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.9)).frame(width: 96, height: 34).offset(x: -4, y: -36)
            VStack(spacing: 2) {
                Text("Канал").font(.system(size: 18, weight: .bold)).foregroundColor(Color(hex: 0x1d2733))
                Text("57k подписчиков").font(.system(size: 11)).foregroundColor(Color(hex: 0x5b6b7d))
            }
            .frame(width: 98, height: 98).background(Circle().fill(Color(hex: 0xcfe4f8)).overlay(Circle().stroke(Color.white, lineWidth: 3)))
            .offset(x: -82, y: -78)
            VStack(spacing: 2) {
                Text("просмотры").font(.system(size: 12)).foregroundColor(Color(hex: 0x5b6b7d))
                HStack(spacing: 4) { Image(systemName: "eye.fill"); Text("1K").font(.system(size: 16)) }.foregroundColor(Color(hex: 0x5b6b7d))
            }
            .frame(width: 96, height: 96).background(Circle().fill(Color(hex: 0xcfe4f8)).overlay(Circle().stroke(Color.white, lineWidth: 3)))
            .offset(x: 82, y: 6)
        }
    }
}

// MARK: - Медиа, файлы, голосовые и ссылки чата (под профилем, как в Telegram)

struct SharedMediaSection: View {
    @EnvironmentObject var model: AppModel
    let chatId: String
    var profileUser: String? = nil

    enum Tab: String, CaseIterable { case media = "Медиа", files = "Файлы", links = "Ссылки", voice = "Голосовые", posts = "Публикации", gifts = "Подарки" }

    @State private var tab: Tab = .media
    @State private var posts: [ProfilePost] = []
    @State private var openPost: ProfilePost?
    @Environment(\.accessibilityReduceMotion) private var reduceDropMotion
    @Namespace private var tabNS
    @State private var media: [Message] = []
    @State private var files: [Message] = []
    @State private var voices: [Message] = []
    @State private var attachmentQuery = ""
    @State private var links: [(id: Int, url: URL, date: Date)] = []
    @State private var loaded = false
    @State private var image: IdentifiedURL?
    @State private var video: IdentifiedURL?
    @State private var document: DocumentPreviewItem?
    @State private var openingFile: Int?

    private var available: [Tab] {
        Tab.allCases.filter { t in
            switch t {
            case .posts, .gifts: return profileUser != nil
            case .media: return !media.isEmpty
            case .files: return !files.isEmpty
            case .voice: return !voices.isEmpty
            case .links: return !links.isEmpty
            }
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            if !loaded {
                ProgressView().padding(20)
            } else if available.isEmpty {
                Text("Здесь появятся фото, видео, файлы, голосовые и ссылки из этого чата")
                    .font(.footnote).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(20)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        ForEach(available, id: \.self) { t in
                            Button { withAnimation(reduceDropMotion ? nil : .interactiveSpring(response: 0.27, dampingFraction: 0.77)) { tab = t } } label: {
                                Text(t.rawValue).font(.system(size: 15, weight: .semibold)).lineLimit(1).fixedSize()
                                    .foregroundColor(cur == t ? Theme.text : Theme.muted)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background { if cur == t { DropPill(tint: Theme.panel2).matchedGeometryEffect(id: "smtab", in: tabNS) } }
                            }
                            .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                        }
                    }
                    .padding(3)
                    .lumoGlass(Capsule(),interactive:false)
                    .padding(.horizontal, 2)
                }
                content
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 22).fill(Theme.panel))
        .padding(.horizontal, 14)
        .task {
            if let u = profileUser {
                posts = await model.profilePosts(u)
                tab = .posts
            }
            await load()
        }
        .fullScreenCover(item: $openPost, onDismiss: { if let u = profileUser { Task { posts = await model.profilePosts(u) } } }) { p in
            PostViewer(post: p, mine: false).environmentObject(model)
        }
        .fullScreenCover(item: $image) { ImageScreen(url: $0.url) }
        .fullScreenCover(item: $video) { VideoScreen(url: $0.url) }
        .sheet(item: $document) { DocumentPreviewScreen(item: $0) }
    }

    private var cur: Tab { available.contains(tab) ? tab : (available.first ?? .media) }

    @ViewBuilder private var content: some View {
        switch cur {
        case .posts:
            if posts.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "square.grid.3x3").font(.system(size: 28)).foregroundColor(Theme.muted)
                    Text("Пока нет публикаций").font(.subheadline).foregroundColor(Theme.muted)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 22)
            } else {
                PostsGrid(items: posts) { openPost = $0 }.clipShape(RoundedRectangle(cornerRadius: 12))
            }
        case .gifts:
            if let u = profileUser { ProfileGiftsRow(userId: u) }
        case .media:
            let cols = Array(repeating: GridItem(.flexible(), spacing: 2), count: 3)
            LazyVGrid(columns: cols, spacing: 2) {
                ForEach(media, id: \.id) { m in
                    if let u = m.mediaURL.flatMap(URL.init(string:)) {
                        Button { if m.kind == "video" { video = IdentifiedURL(url: u) } else { image = IdentifiedURL(url: u) } } label: {
                            Color.clear.aspectRatio(1, contentMode: .fit)
                                .overlay {
                                    if m.kind == "video" {
                                        ZStack(alignment: .bottomLeading) {
                                            VideoThumb(url: u)
                                            Image(systemName: "play.fill").font(.caption).foregroundColor(.white).padding(6)
                                        }
                                    } else {
                                        CachedImage(url: u) { $0.resizable().scaledToFill() } placeholder: { Theme.panel2 }
                                    }
                                }
                                .clipped()
                        }
                        .buttonStyle(BouncyButtonStyle())
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
        case .files:
            VStack(spacing: 0) {
                SearchField(placeholder: "Поиск по имени файла", text: $attachmentQuery)
                    .padding(.vertical, 8).onDisappear { attachmentQuery = "" }
                let matches = files.filter { attachmentQuery.isEmpty || $0.fileName.localizedCaseInsensitiveContains(attachmentQuery) }
                if matches.isEmpty { Text("Ничего не найдено").foregroundColor(Theme.muted).padding() }
                ForEach(matches, id: \.id) { m in
                    Button {
                        guard openingFile == nil else { return }
                        openingFile = m.id
                        Task {
                            defer { openingFile = nil }
                            if let item = await DocumentPreview.prepare(m) { document = item }
                            else { model.say("Не удалось скачать файл") }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Theme.accent)
                                if openingFile == m.id { ProgressView().tint(.white) }
                                else { Image(systemName: "doc.fill").font(.system(size: 20)).foregroundColor(.white) }
                            }
                            .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.fileName).font(.system(size: 15.5, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1)
                                Text((m.fileSize.map { Fmt.size($0) + " · " } ?? "") + Fmt.day(m.createdAt))
                                    .font(.caption).foregroundColor(Theme.muted)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 7).contentShape(Rectangle())
                    }
                    .buttonStyle(BouncyButtonStyle())
                }
            }
        case .voice:
            VStack(alignment: .leading, spacing: 8) {
                ForEach(voices, id: \.id) { m in
                    HStack {
                        if m.kind == "video_note", let u = m.mediaURL.flatMap(URL.init(string:)) {
                            Button { MiniNotePlayer.shared.play(u) } label: {
                                HStack(spacing: 10) {
                                    VideoThumb(url: u).frame(width: 44, height: 44).clipShape(Circle())
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Видеосообщение").font(.system(size: 15, weight: .semibold)).foregroundColor(Theme.text)
                                        Text(model.displayName(m.senderId) + " · " + Fmt.day(m.createdAt)).font(.caption).foregroundColor(Theme.muted)
                                    }
                                }
                            }
                            .buttonStyle(BouncyButtonStyle())
                        } else {
                            VStack(alignment: .leading, spacing: 2) {
                                VoiceView(m: m, mine: false)
                                Text(model.displayName(m.senderId) + " · " + Fmt.day(m.createdAt)).font(.caption).foregroundColor(Theme.muted)
                            }
                        }
                        Spacer()
                    }
                }
            }
            .padding(.vertical, 4)
        case .links:
            VStack(spacing: 0) {
                SearchField(placeholder: "Поиск по ссылкам", text: $attachmentQuery)
                    .padding(.vertical, 8).onDisappear { attachmentQuery = "" }
                let matches = links.filter { attachmentQuery.isEmpty || $0.url.absoluteString.localizedCaseInsensitiveContains(attachmentQuery) }
                if matches.isEmpty { Text("Ничего не найдено").foregroundColor(Theme.muted).padding() }
                ForEach(matches, id: \.id) { l in
                    Button { UIApplication.shared.open(l.url) } label: {
                        HStack(spacing: 12) {
                            Text(String((l.url.host ?? "?").replacingOccurrences(of: "www.", with: "").prefix(1)).uppercased())
                                .font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                                .frame(width: 44, height: 44).background(RoundedRectangle(cornerRadius: 12).fill(Theme.accent))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.url.host ?? l.url.absoluteString).font(.system(size: 15.5, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1)
                                Text(l.url.absoluteString).font(.caption).foregroundColor(Theme.a1).lineLimit(1)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 7).contentShape(Rectangle())
                    }
                    .buttonStyle(BouncyButtonStyle())
                }
            }
        }
    }

    private func load() async {
        if model.demo != nil { loaded = true; return }
        func q(_ kinds: String) async -> [Message] {
            let rows = (try? await API.shared.select("lm_messages", [
                "select": "*", "chat_id": "eq." + chatId, "deleted": "eq.false",
                "kind": "in.(" + kinds + ")", "order": "id.desc", "limit": "90",
            ])) ?? []
            return rows.map { Message(json: $0) }.filter { $0.mediaURL != nil || ($0.kind == "file" && !$0.parts.isEmpty) }
        }
        async let m = q("image,video")
        async let f = q("file")
        async let v = q("voice,video_note")
        // личные чаты зашифрованы: ссылки ищем на устройстве среди последних сообщений
        let isPriv = model.chat(chatId)?.isPrivate == true
        if isPriv { await model.prep(chatId) }
        var tq = ["select": "*", "chat_id": "eq." + chatId, "deleted": "eq.false", "kind": "eq.text", "order": "id.desc", "limit": isPriv ? "300" : "60"]
        if !isPriv { tq["body"] = "ilike.*http*" }
        let texts = (try? await API.shared.select("lm_messages", tq)) ?? []
        var ls: [(id: Int, url: URL, date: Date)] = []
        let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        for j in texts {
            let msg = isPriv ? model.dec(Message(json: j)) : Message(json: j)
            let b = msg.body ?? ""
            for r in det?.matches(in: b, range: NSRange(b.startIndex..., in: b)) ?? [] {
                if let u = r.url, u.scheme?.hasPrefix("http") == true { ls.append((id: msg.id * 100 + ls.count % 100, url: u, date: msg.createdAt)) }
            }
        }
        media = await m
        files = await f
        voices = await v
        links = ls
        loaded = true
        if let first = available.first, !available.contains(tab) { tab = first }
    }
}


/// Заявки на вступление (для администраторов): принять или отклонить
struct JoinRequestsSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let chatId: String
    @State private var ids: [String] = []
    @State private var loaded = false
    @State private var joinOn = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    SettingsGroup {
                        Toggle("Заявки на вступление", isOn: Binding(get: { joinOn }, set: { v in
                            joinOn = v
                            Task { _ = try? await API.shared.rpc("lm_set_join_requests", ["p_chat": chatId, "p_on": v]) }
                        })).tint(Theme.a1).padding(.vertical, 8)
                    }
                    Text("Если включено, новые участники вступают только после вашего одобрения.")
                        .font(.footnote).foregroundColor(Theme.muted).padding(.horizontal, 24).frame(maxWidth: .infinity, alignment: .leading)
                    if loaded && ids.isEmpty {
                        Text("Заявок пока нет").foregroundColor(Theme.muted).padding(30)
                    }
                    ForEach(ids, id: \.self) { id in
                        HStack(spacing: 12) {
                            AvatarView(name: model.displayName(id), url: model.profiles[id]?.avatarURL, color: model.profiles[id]?.color ?? 0, size: 44)
                            Text(model.displayName(id)).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                            Spacer()
                            Button { decide(id, false) } label: { Image(systemName: "xmark").foregroundColor(Theme.danger).frame(width: 38, height: 38).background(Circle().fill(Theme.panel2)) }
                            Button { decide(id, true) } label: { Image(systemName: "checkmark").foregroundColor(.white).frame(width: 38, height: 38).background(Circle().fill(Theme.accent)) }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 6)
                    }
                }
                .padding(.top, 10)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Заявки").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { dismiss() } } }
            .task { await load() }
        }
    }

    private func load() async {
        let rows = (try? await API.shared.rpc("lm_requests_list", ["p_chat": chatId])) as? [JSON] ?? []
        ids = rows.compactMap { $0.str("user_id") }
        await model.loadProfiles(ids)
        if let c = (try? await API.shared.select("lm_chats", ["select": "join_requests", "id": "eq." + chatId]))?.first { joinOn = c.bool("join_requests") }
        loaded = true
    }

    private func decide(_ id: String, _ ok: Bool) {
        ids.removeAll { $0 == id }
        Task { _ = try? await API.shared.rpc("lm_request_decide", ["p_chat": chatId, "p_user": id, "p_ok": ok]) }
    }
}


/// Оформление канала/группы и связанный чат обсуждения
struct ChatStyle {
    var bg: Int?
    var pattern: String?
    var status: String?
    var linked: String?
    var verified: Bool
}

/// Отдельная страница со списком (администраторы, подписчики)
struct MembersPage<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView { VStack(spacing: 12) { content() }.padding(.vertical, 12) }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}

struct StoryPostDraft {
    let layer,wall:UIImage
    let chat:String
    let message:Int
    let width,height:CGFloat
}
private struct StoryPostCard:View {
    let title:String
    let avatar:UIImage?
    let pictures:[UIImage]
    let rows:[Message]
    let bodyText,time:String
    var body:some View {
        VStack(alignment:.leading,spacing:7){
            HStack(spacing:6){
                if let avatar {Image(uiImage:avatar).resizable().scaledToFill().frame(width:27,height:27).clipShape(Circle())}
                else {Text(String(title.prefix(1))).font(.headline).foregroundColor(.white).frame(width:27,height:27).background(Theme.accent,in:Circle())}
                Text(title).font(.system(size:14,weight:.bold)).foregroundColor(Theme.a1).lineLimit(1)
            }
            if !pictures.isEmpty {
                VStack(spacing:2){
                    ForEach(0..<((pictures.count+1)/2),id:\.self){ line in
                        HStack(spacing:2){
                            ForEach((line*2)..<min(pictures.count,line*2+2),id:\.self){i in photo(i)}
                        }
                    }
                }.clipShape(RoundedRectangle(cornerRadius:12))
            }
            if !bodyText.isEmpty {Text(bodyText).font(.system(size:15)).lineLimit(pictures.isEmpty ? 21:8).fixedSize(horizontal:false,vertical:true)}
            HStack{if rows.count>4 {Text("+\(rows.count-4) фото и видео")};Spacer();Text(time)}.font(.system(size:11)).foregroundColor(Theme.muted)
        }.padding(11).frame(width:278).foregroundColor(Theme.text).background(Theme.panel2,in:RoundedRectangle(cornerRadius:19))
    }
    private func photo(_ i:Int)->some View {
        let single=pictures.count==1
        let width:CGFloat=single || (pictures.count==3 && i==2) ? 256:127
        let height:CGFloat=single ? 256:127
        return ZStack{
            Image(uiImage:pictures[i]).resizable().scaledToFill().frame(width:width,height:height).clipped().clipShape(RoundedRectangle(cornerRadius:rows[i].kind=="video_note" ? height/2:8))
            if rows[i].kind != "image" {
                Image(systemName:"play.fill").foregroundColor(.white).padding(10).background(.black.opacity(0.4),in:Circle())
                Text(Fmt.duration(rows[i].duration)).font(.caption2).foregroundColor(.white).padding(4).background(.black.opacity(0.5),in:Capsule()).frame(width:width,height:height,alignment:.topLeading)
            }
        }
    }
}
