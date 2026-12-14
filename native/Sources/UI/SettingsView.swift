import SwiftUI
import AVKit
import PhotosUI
import UIKit

enum SettingsPage: Hashable {
    case premium, profile, profileEdit, calls, notifications, privacy, about, blocked, look, username, colors, devices, language
    case privacyKey(String)
    case msgPrivacy, phone, twofa, wallet, gifts, dnd, capsules, streaks, profileStyle, dataStorage
}

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Binding var path: [SettingsPage]
    @State private var avatarPick: PhotosPickerItem?
    @State private var videoPick: PhotosPickerItem?
    @State private var showVideoPick = false
    @State private var showAvatarPicker = false
    @State private var trimVideo: IdentifiedURL?
    @State private var confirmLogout = false
    @Namespace private var qrSpace
    @State private var showQR = false
    @State private var showScan = false
    @State private var showEmoji = false
    @State private var heroExpanded = false
    @State private var portraitPull = PortraitPull()
    @State private var headerBlend: CGFloat = 0
    @State private var share = false
    @State private var limitSheet = false
    @ObservedObject private var accounts = Accounts.shared
    @ObservedObject private var dashboardLumens = Lumens.shared
    @State private var settingsQuery = ""
    @State private var showAccounts = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 12) {
                    GeometryReader { g in Color.clear.preference(key: ProfileScrollKey.self, value: g.frame(in: .named("setscroll")).minY) }.frame(height: 0)
                    hero
                    SearchField(placeholder: "Поиск по настройкам", text: $settingsQuery).padding(.horizontal, 14)
                    if !settingsQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        dashboardSearch
                    } else {
                        if let r = model.staffRole {
                            SettingsGroup {
                                Button { if let u = URL(string: "https://lumomess.ru/") { UIApplication.shared.open(u) } } label: {
                                    SettingsRow(icon: "shield.fill", color: Color(hex: 0xff8a3d), title: "Админ-панель")
                                }
                            }
                        }
                        SectionTitle(text: "Основное")
                        SettingsGroup {
                            NavigationLink(value: SettingsPage.look) { SettingsRow(icon: "paintpalette.fill", color: Color(hex: 0x9276E5), title: "Оформление") }
                            divider
                            NavigationLink(value: SettingsPage.notifications) { SettingsRow(icon: "bell.fill", color: Color(hex: 0xE48B95), title: "Уведомления и звуки") }
                            divider
                            NavigationLink(value: SettingsPage.privacy) { SettingsRow(icon: "lock.fill", color: Color(hex: 0x649DE6), title: "Конфиденциальность и безопасность") }
                            divider
                            NavigationLink(value: SettingsPage.dataStorage) { SettingsRow(icon: "internaldrive.fill", color: Color(hex: 0x61BEA2), title: "Данные и память") }
                            divider
                            NavigationLink(value: SettingsPage.devices) { SettingsRow(icon: "laptopcomputer.and.iphone", color: Color(hex: 0xE9AD68), title: "Устройства") }
                            divider
                            NavigationLink(value: SettingsPage.language) { SettingsRow(icon: "globe", color: Color(hex: 0xA08BDE), title: "Язык") }
                        }
                        SectionTitle(text: "Возможности Lumo")
                        SettingsGroup {
                            Button { Task { await model.openSaved() } } label: { SettingsRow(icon: "bookmark.fill", color: Color(hex: 0x729BE5), title: "Избранное") }
                            if RemoteConfig.shared.on("gifts") {
                                divider
                                NavigationLink(value: SettingsPage.gifts) { SettingsRow(icon: "gift.fill", color: Color(hex: 0xB185EA), title: "Мои подарки") }
                            }
                            divider
                            NavigationLink(value: SettingsPage.streaks) { SettingsRow(icon: "flame.fill", color: Color(hex: 0xEE9D64), title: "Огоньки") }
                            divider
                            NavigationLink(value: SettingsPage.capsules) { SettingsRow(icon: "hourglass", color: Color(hex: 0x86B8C2), title: "Капсулы времени") }
                        }
                        HStack(spacing: 18) {
                            Button("Пригласить друзей") { share = true }
                            Text("·").foregroundColor(Theme.muted)
                            NavigationLink("О Lumo", value: SettingsPage.about)
                        }.font(.footnote.weight(.medium)).foregroundColor(Theme.a1).padding(.vertical, 8)
                    }
                    Text("Lumo · " + Config.versionLabel.lowercased()).font(.footnote).foregroundColor(Theme.muted).padding(.top, 4)
                    Color.clear.frame(height: 100)
                }
                .padding(.top, 8)
            }
            .overlay(alignment: .top) { pinnedHeader }
            .task { await dashboardLumens.load() }
            .coordinateSpace(name: "setscroll")
            .onPull { y in
                headerBlend = min(1, max(0, (-y - 70) / 70))
            }
            .background(Theme.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .background(SwipeBackInstaller().frame(width: 0, height: 0))
            .navigationDestination(for: SettingsPage.self) { p in
                switch p {
                case .premium: PremiumPageView()
                case .profile: MyProfileView()
                case .profileEdit: ProfileEditView()
                case .calls: CallsView()
                case .notifications: NotificationsView()
                case .privacy: PrivacyView()
                case .blocked: BlockedView()
                case .about: AboutView()
                case .look: AppearanceView()
                case .devices: DevicesView()
                case .language: LanguageView()
                case .username: UsernameEditView()
                case .colors: ColorsEditView()
                case .privacyKey(let k): PrivacyKeyView(key: k)
                case .msgPrivacy: MsgPrivacyView()
                case .phone: PhoneSettingsView()
                case .twofa: TwoFAView()
                case .wallet: WalletView()
                case .gifts: GiftsView()
                case .dnd: DNDSettingsView()
                case .capsules: CapsuleBoxView()
                case .streaks: StreakInfoView()
                case .profileStyle: ProfileStyleView()
                case .dataStorage: DataStorageView()
                }
            }
            .onChange(of: avatarPick) { item in
                guard let item = item else { return }
                avatarPick = nil
                Task {
                    guard let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) else { return }
                    do { try await model.setAvatar(img) } catch { model.say(error.localizedDescription) }
                }
            }
            .photosPicker(isPresented: $showVideoPick, selection: $videoPick, matching: .videos)
            .onChange(of: videoPick) { item in
                guard let item = item else { return }
                videoPick = nil
                Task {
                    if let m = try? await item.loadTransferable(type: PickedMovie.self) { trimVideo = IdentifiedURL(url: m.url) }
                    else { model.say("Не удалось открыть видео") }
                }
            }
            .sheet(item: $trimVideo) { v in VideoAvatarTrimSheet(source: v.url) { trimVideo = nil }.environmentObject(model) }
            .sheet(isPresented: $showAvatarPicker) { AvatarPickerSheet().environmentObject(model) }
            .confirmationDialog("Выйти из аккаунта на этом iPhone?", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("Выйти", role: .destructive) { Task { await model.logout() } }
            }
            .fullScreenCover(isPresented: $showQR) { MyQRView().environmentObject(model).qrZoomDestination(qrSpace) }
            .sheet(isPresented: $showEmoji) { EmojiStatusSheet().environmentObject(model) }
            .sheet(isPresented: $limitSheet) { AccountLimitSheet(onPremium: { path.append(.premium) }).environmentObject(model) }
            .fullScreenCover(isPresented: $showScan) { QRScanScreen().environmentObject(model) }
            .sheet(isPresented: $share) { InviteView().environmentObject(model) }
            .sheet(isPresented: $showAccounts) {
                VStack(spacing: 14) {
                    Text("Мои аккаунты").font(.title2.bold()).padding(.top, 20)
                    HStack {
                        AvatarView(name: model.me?.name ?? "", url: model.me?.avatarURL, color: model.me?.color ?? 0, size: 44)
                        VStack(alignment: .leading) { Text(model.me?.name ?? "").font(.headline); Text("@" + (model.me?.username ?? "")).font(.caption).foregroundColor(Theme.muted) }
                        Spacer(); Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.a1)
                    }.padding(12).background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
                    ForEach(accounts.list.filter { $0.id != model.myId }) { account in
                        Button { showAccounts = false; Task { await model.switchAccount(account.id) } } label: {
                            HStack { AvatarView(name: account.name, url: account.avatar, color: 0, size: 44); Text(account.name.isEmpty ? account.username : account.name); Spacer() }.padding(12)
                        }.buttonStyle(BouncyButtonStyle())
                    }
                    Button { showAccounts = false; if !model.addAccount() { limitSheet = true } } label: { Label("Добавить аккаунт", systemImage: "plus").padding(12).lumoGlass(Capsule(), interactive: true) }
                    Divider()
                    Button(role: .destructive) { showAccounts = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { confirmLogout = true } } label: { Label("Выйти из аккаунта", systemImage: "rectangle.portrait.and.arrow.right").foregroundColor(Theme.danger) }
                    Spacer(minLength: 0)
                }.padding(18).foregroundColor(Theme.text).presentationDetents([.medium, .large])
            }
        }
        .environment(\.flowSettingsStyle, true)
    }

    private var divider: some View { Divider().overlay(Theme.line).padding(.leading, 50) }

    private var lookSubtitle: String {
        let t = Appearance.shared.theme
        return (t == "light" ? "Светлая тема" : t == "dark" ? "Тёмная тема" : "Как в системе") + " · цвет, фон, текст"
    }

    private var pinnedHeader: some View {
        let light = false
        return HStack {
            Button { showQR = true } label: {
                Image(systemName: "qrcode").font(.system(size: 19, weight: .semibold))
                    .foregroundColor(light ? .white : Theme.text)
                    .frame(width: 46, height: 46)
                    .lumoGlass(Circle(), interactive: true)
                    .contentShape(Rectangle())
            }
            .buttonStyle(BouncyButtonStyle(drop: true))
            .accessibilityLabel("Мой QR-код")
            .qrZoomSource(qrSpace)
            Spacer()
            HeroGlassButton(icon: nil, text: "Изм.", light: light) { path.append(.profileEdit) }
        }
        .overlay {
            Text(headerBlend > 0.6 ? (model.me?.name ?? "") : "Настройки").font(.headline).foregroundColor(Theme.text)
                .lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal, 84)
                .opacity(1)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .zIndex(1)
        .background(Theme.bg.opacity(0.94).ignoresSafeArea(edges: .top))
    }

    private var dashboardSearch: some View {
        let entries: [(SettingsPage, String, String)] = [
            (.profile, "Мой профиль", "person.crop.circle"), (.profileEdit, "Редактировать профиль", "pencil"),
            (.premium, "Lumo Premium", "star.fill"), (.wallet, "Кошелёк и люмены", "sparkle"),
            (.calls, "Недавние звонки", "phone"), (.devices, "Устройства", "laptopcomputer.and.iphone"),
            (.notifications, "Уведомления и звуки", "bell"), (.privacy, "Конфиденциальность и безопасность", "lock"),
            (.dataStorage, "Данные и память", "internaldrive"), (.look, "Оформление, темы, обои и цвета", "paintpalette"),
            (.language, "Язык", "globe"), (.dnd, "Не беспокоить", "moon"),
            (.profileStyle, "Цвет профиля", "paintbrush"), (.phone, "Номер телефона", "phone"),
            (.twofa, "Двухфакторная защита", "lock.shield"), (.blocked, "Заблокированные", "hand.raised"),
            (.gifts, "Подарки", "gift"), (.capsules, "Капсулы времени", "hourglass"), (.streaks, "Огоньки", "flame"),
            (.about, "О Lumo", "info.circle")
        ]
        let filtered = entries.filter { $0.1.localizedCaseInsensitiveContains(settingsQuery.trimmingCharacters(in: .whitespacesAndNewlines)) && ($0.0 != .gifts || RemoteConfig.shared.on("gifts")) }
        return SettingsGroup {
            if filtered.isEmpty {
                Text("Ничего не найдено").foregroundColor(Theme.muted).padding(20)
            }
            ForEach(filtered, id: \.0) { item in
                NavigationLink(value: item.0) {
                    SettingsRow(icon: item.2, color: Theme.a1, title: item.1)
                }
            }
        }
    }

    private var hero: some View {
        let me = model.me
        return VStack(spacing: 12) {
            Color.clear.frame(height: 52)
            VStack(spacing: 14) {
                HStack(spacing: 15) {
                    Button { path.append(.profile) } label: {
                        AvatarView(name: me?.name ?? "", url: me?.avatarURL, color: me?.color ?? 0, size: 74)
                    }.buttonStyle(BouncyButtonStyle(drop: true))
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 4) {
                            Text(me?.name ?? "").font(.system(size: 24, weight: .bold)).foregroundColor(Theme.text).lineLimit(1).minimumScaleFactor(0.7)
                            if me?.premium == true { Image(systemName: "sparkle").foregroundColor(Theme.a1) }
                        }
                        Text("@" + (me?.username ?? "")).font(.subheadline).foregroundColor(Theme.muted)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 8) {
                    dashboardAction("person.crop.circle", "Мой профиль") { path.append(.profile) }
                    dashboardAction("qrcode", "QR-код") { showQR = true }
                    dashboardAction("person.2", "Аккаунты") { showAccounts = true }
                }
            }
            .padding(16)
            .background(LinearGradient(colors: [Theme.a1.opacity(0.18), Theme.a2.opacity(0.09), Theme.panel], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 14)
            HStack(spacing: 10) {
                NavigationLink(value: SettingsPage.wallet) {
                    dashboardTile("КОШЕЛЁК", "\(dashboardLumens.balance)", "люмены", "sparkle", primary: true)
                }.buttonStyle(BouncyButtonStyle(drop: true))
                NavigationLink(value: SettingsPage.premium) {
                    dashboardTile("ПОДПИСКА", "Premium", me?.premium == true ? "Активна" : "Подробнее", "star.fill", primary: false)
                }.buttonStyle(BouncyButtonStyle(drop: true))
            }.padding(.horizontal, 14)
        }
    }

    private func dashboardAction(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                Text(title).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.75)
            }.foregroundColor(Theme.text).frame(maxWidth: .infinity).frame(height: 52)
                .lumoGlass(RoundedRectangle(cornerRadius: 17), interactive: true)
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private func dashboardTile(_ title: String, _ value: String, _ detail: String, _ icon: String, primary: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 10, weight: .semibold))
                Spacer(minLength: 0)
                Image(systemName: icon).font(.system(size: 15, weight: .semibold))
            }
            Text(value).font(.system(size: 23, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            Text(detail).font(.caption)
        }.foregroundColor(primary ? .white : Theme.text)
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20).fill(primary ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.a1.opacity(0.13))))
    }

    private func heroAction(_ icon: String, _ t: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 21)).foregroundColor(Theme.a1).frame(width: 30)
            Text(t).font(.system(size: 17)).foregroundColor(Theme.a1)
            Spacer()
        }
        .padding(.vertical, 9).padding(.horizontal, 4).contentShape(Rectangle())
    }
}

// MARK: - Мой профиль (просмотр, как в Telegram): «+» и «Изм.» сверху, большая аватарка, юзернейм с QR-кодом

struct AccountLimitSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var onPremium: () -> Void = {}
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                        .frame(width: 42, height: 42).background(Circle().fill(Theme.panel2))
                }.buttonStyle(BouncyButtonStyle())
                Spacer()
            }
            Text("Достигнут лимит").font(.system(size: 20, weight: .bold)).foregroundColor(Theme.text).padding(.top, -42)
            HStack(spacing: 6) {
                Image(systemName: "person.fill").font(.system(size: 18)); Text("\(Accounts.shared.limit())").font(.system(size: 28, weight: .heavy))
            }
            .foregroundColor(.white).padding(.horizontal, 20).padding(.vertical, 10)
            .background(Capsule().fill(Theme.accent))
            HStack(spacing: 0) {
                Text("Бесплатно").font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 16)
                HStack { Text("С Premium").font(.system(size: 16, weight: .semibold)); Spacer(); Text("3").font(.system(size: 16, weight: .bold)) }
                    .foregroundColor(.white).padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: 44)
                    .background(Theme.accent)
            }
            .frame(height: 44).background(Theme.panel2).clipShape(Capsule())
            Text(model.isPremium ? "Можно подключить не больше 3 аккаунтов." : "Можно подключить не больше 1 аккаунта. Чтобы увеличить лимит до 3, оформите подписку Lumo Premium.")
                .font(.system(size: 16)).foregroundColor(Theme.text).multilineTextAlignment(.center)
            Spacer(minLength: 4)
            if !model.isPremium {
                Button { dismiss(); onPremium() } label: {
                    Text("Увеличить лимит").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 54).background(Capsule().fill(Theme.accent))
                }.buttonStyle(BouncyButtonStyle())
            }
        }
        .padding(18)
        .background(Theme.bg.ignoresSafeArea())
        .presentationDetents([.fraction(0.52)])
    }
}

struct MyProfileView: View {
    @EnvironmentObject var model: AppModel
    @State private var avatarPick: PhotosPickerItem?
    @State private var showPicker = false
    @State private var addStory = false
    @Namespace private var qrSpace
    @State private var showQR = false
    @State private var avatarFull: IdentifiedURL?
    @State private var uploading = false
    @ObservedObject private var phoneStore = PhoneStore.shared
    @State private var heroExpanded = false
    @State private var portraitPull = PortraitPull()

    private func heroPull(_ y: CGFloat) {
        portraitPull.update(y)
        if y > 90, !heroExpanded, model.me?.avatarURL != nil { heroExpanded = true }
        else if y < -40, heroExpanded { heroExpanded = false }
    }

    static func fmtPhone(_ raw: String?) -> String? {
        guard let raw = raw else { return nil }
        let d = Array(raw.filter { $0.isNumber })
        if d.isEmpty { return nil }
        if d.count == 11 { return "+\(d[0]) \(String(d[1...3])) \(String(d[4...6])) \(String(d[7...8])) \(String(d[9...10]))" }
        return "+" + String(d)
    }

    var body: some View {
        let me = model.me
        ScrollView {
            VStack(spacing: 16) {
                GeometryReader { g in Color.clear.preference(key: ProfileScrollKey.self, value: g.frame(in: .named("myprof")).minY) }.frame(height: 0)
                ProfileTopHero(name: me?.name ?? "", avatarURL: me?.avatarURL, color: me?.color ?? 0,
                               status: me?.premium == true ? me?.emojiStatus : nil, premiumStar: me?.premium == true, verified: me?.verified == true,
                               subtitle: "в сети", subtitleAccent: true, bg: me?.profileBg, pattern: me?.profilePattern,
                               expanded: $heroExpanded, pull: portraitPull,
                               onAvatar: { if let u = me?.avatarURL.flatMap(URL.init(string:)) { avatarFull = IdentifiedURL(url: u) } else { showPicker = true } },
                               top: { EmptyView() }, bottom: {
                                   if uploading { ProgressView() }
                                   if let u = me?.musicURL {
                                       ProfileMusicRow(url: u, title: me?.musicTitle ?? "", artist: me?.musicArtist ?? "", light: !heroExpanded && me?.profileBg != nil, compact: heroExpanded)
                                           .padding(.horizontal, 14).padding(.top, 8)
                                   }
                               })

                VStack(spacing: 0) {
                    HStack {
                        Button {
                            UIPasteboard.general.string = "@" + (me?.username ?? "")
                            model.say("Юзернейм скопирован")
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("имя пользователя").font(.system(size: 14)).foregroundColor(Theme.text)
                                Text("@" + (me?.username ?? "")).font(.system(size: 17)).foregroundColor(Theme.a1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(BouncyButtonStyle())
                        Button { showQR = true } label: {
                            Image(systemName: "qrcode").font(.system(size: 26, weight: .medium)).foregroundColor(Theme.a1)
                                .frame(width: 48, height: 48).contentShape(Rectangle())
                        }
                        .buttonStyle(BouncyButtonStyle(drop: true, glass: true))
                        .qrZoomSource(qrSpace)
                    }
                    .padding(.vertical, 10)
                    Divider().overlay(Theme.line)
                    NavigationLink(value: SettingsPage.phone) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("номер телефона").font(.system(size: 14)).foregroundColor(Theme.text)
                                Text(Self.fmtPhone(phoneStore.phone) ?? "Привязать номер").font(.system(size: 17)).foregroundColor(Self.fmtPhone(phoneStore.phone) == nil ? Theme.a1 : Theme.text)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.muted.opacity(0.6))
                        }
                        .padding(.vertical, 10).contentShape(Rectangle())
                    }
                    .buttonStyle(BouncyButtonStyle())
                    if let bio = me?.bio, !bio.isEmpty {
                        Divider().overlay(Theme.line)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("о себе").font(.system(size: 14)).foregroundColor(Theme.text)
                            Text(bio).font(.system(size: 17)).foregroundColor(Theme.text)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 10)
                    }
                    if let b = Birthday.text(me?.birthday, age: true) {
                        Divider().overlay(Theme.line)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("день рождения").font(.system(size: 14)).foregroundColor(Theme.text)
                            Text(b).font(.system(size: 17)).foregroundColor(Theme.text)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 10)
                    }
                }
                .padding(.horizontal, 18)
                .background(RoundedRectangle(cornerRadius: 22).fill(Theme.panel))
                .padding(.horizontal, 14)
                if let p = me { ProfileChannelCard(p: p) }
                if let id = model.myId { ProfileTabs(userId: id) }
                Color.clear.frame(height: 30)
            }
        }
        .coordinateSpace(name: "myprof")
        .onPull { y in heroPull(y) }
        .islandPortraitOverlay()
        .ignoresSafeArea(.container, edges: heroExpanded ? .top : [])
        .task { if !phoneStore.loaded { await phoneStore.load() } }
        .background(Theme.bg.ignoresSafeArea())
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Menu {
                    Button { showPicker = true } label: { Label("Новое фото профиля", systemImage: "camera") }
                    Button { addStory = true } label: { Label("Новая история", systemImage: "plus.circle.dashed") }
                } label: {
                    Image(systemName: "plus.circle.dashed").font(.system(size: 19, weight: .semibold))
                }
                NavigationLink(value: SettingsPage.profileEdit) {
                    Text("Изм.").font(.system(size: 17, weight: .semibold))
                }
            }
        }
        .sheet(isPresented: $showPicker) { AvatarPickerSheet().environmentObject(model) }
        .fullScreenCover(isPresented: $showQR) { MyQRView().environmentObject(model).qrZoomDestination(qrSpace) }
        .sheet(isPresented: $addStory) { AddStoryView().environmentObject(model) }
        .fullScreenCover(item: $avatarFull) { ImageScreen(url: $0.url) }
    }
}

// MARK: - Изменить профиль (как в Telegram)

/// Карточка со скруглением как в Telegram
struct TGCard<Content: View>: View {
    @Environment(\.flowSettingsStyle) private var flow
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(spacing: 0) { content() }
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: flow ? 22 : 26, style: .continuous))
            .overlay { if flow { RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.line, lineWidth: 0.6) } }
            .padding(.horizontal, 16)
    }
}

/// Подсказка под карточкой и ссылка «Изменить ›»
struct TGHint: View {
    let text: String
    var link: String? = nil
    var action: () -> Void = {}
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text).font(.system(size: 14)).foregroundColor(Theme.muted)
            if let l = link {
                Button(action: action) { Text(l + " ›").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.a1) }
                    .buttonStyle(BouncyButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 32).padding(.top, 6).padding(.bottom, 16)
    }
}

struct TGIconRow: View {
    @Environment(\.flowSettingsStyle) private var flow
    let icon: String
    let color: Color
    let title: String
    var value: String? = nil
    var valueColor: Color = Theme.muted
    var chevron = true
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundColor(flow ? color : .white)
                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(flow ? color.opacity(0.15) : color))
            Text(title).font(.system(size: 17)).foregroundColor(Theme.text).lineLimit(1)
            Spacer(minLength: 8)
            if let v = value { Text(v).font(.system(size: flow ? 13 : 17)).foregroundColor(valueColor).lineLimit(1) }
            if chevron { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.muted.opacity(0.6)) }
        }
        .padding(.horizontal, 18).frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

func privLabel(_ v: String) -> String { v == "contacts" ? "Контакты" : (v == "none" ? "Никто" : "Все") }

struct ProfileEditView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var first = ""
    @State private var last = ""
    @State private var bio = ""
    @State private var birthday: String?
    @State private var saving = false
    @State private var photoMenu = false
    @State private var editEmojiStatus = false
    @State private var showPicker = false
    @State private var avatarPick: PhotosPickerItem?
    @State private var dateSheet = false
    @State private var datePick = Date()
    @State private var channelSheet = false
    @State private var showExtra = false
    @State private var pwSheet = false
    @State private var confirmDelete = false
    @ObservedObject private var accounts = Accounts.shared
    @State private var loaded = false

    var body: some View {
        let me = model.me
        ScrollView {
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 20, weight: .semibold)).foregroundColor(Theme.text)
                            .frame(width: 52, height: 52).lumoGlass(Circle(), interactive: true)
                    }
                    .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                    .accessibilityLabel("Отменить изменения")
                    Spacer()
                    VStack(spacing: 12) {
                        Button { showPicker = true } label: {
                            AvatarView(name: [first, last].joined(separator: " "), url: me?.avatarURL, color: me?.color ?? 0, size: 124)
                        }
                        .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                        Button { showPicker = true } label: {
                            Text("Изменить фотографию").font(.system(size: 18)).foregroundColor(Theme.a1)
                                .padding(.horizontal, 12).padding(.vertical, 7)
                        }
                        .buttonStyle(BouncyButtonStyle(glass: true))
                    }
                    .padding(.top, 6)
                    Spacer()
                    Button { save() } label: {
                        ZStack {
                            if saving { ProgressView().tint(.white) }
                            else { Image(systemName: "checkmark").font(.system(size: 22, weight: .bold)).foregroundColor(.white) }
                        }
                        .frame(width: 52, height: 52)
                        .lumoGlass(Circle(), interactive: true, tint: Theme.a1)
                    }
                    .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                    .disabled(saving)
                    .accessibilityLabel("Сохранить профиль")
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 22)

                TGCard {
                    TextField("Имя", text: $first).font(.system(size: 17)).padding(.horizontal, 20).frame(height: 58)
                    Divider().overlay(Theme.line).padding(.leading, 20)
                    TextField("Фамилия", text: $last).font(.system(size: 17)).padding(.horizontal, 20).frame(height: 58)
                }
                TGHint(text: "Укажите имя и, если хотите, добавьте фотографию для Вашего профиля.")

                TGCard {
                    TextField("О себе", text: $bio, axis: .vertical).font(.system(size: 17)).lineLimit(1...4)
                        .padding(.horizontal, 20).padding(.vertical, 18)
                        .onChange(of: bio) { v in if v.count > 70 { bio = String(v.prefix(70)) } }
                }
                TGHint(text: "Раздел «О себе» видят: " + privLabel(me?.priv("bio") ?? "all").lowercased() + ".", link: "Изменить") {
                    model.settingsPath.append(.privacyKey("bio"))
                }

                TGCard {
                    Button {
                        datePick = Birthday.date(birthday) ?? Calendar.current.date(byAdding: .year, value: -18, to: Date()) ?? Date()
                        dateSheet = true
                    } label: {
                        TGIconRow(icon: "birthday.cake.fill", color: Color(hex: 0x3a8dff), title: "День рождения",
                                  value: Birthday.text(birthday) ?? "Указать", valueColor: birthday == nil ? Theme.a1 : Theme.muted, chevron: false)
                    }
                    .buttonStyle(RowButtonStyle())
                }
                TGHint(text: "Ваш день рождения видят: " + privLabel(me?.priv("birthday") ?? "contacts").lowercased() + ".", link: "Изменить") {
                    model.settingsPath.append(.privacyKey("birthday"))
                }

                TGCard {
                    NavigationLink(value: SettingsPage.username) {
                        TGIconRow(icon: "at", color: Color(hex: 0x7c5cff), title: "Имя пользователя", value: "@" + (me?.username ?? ""))
                    }
                    .buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    NavigationLink(value: SettingsPage.colors) {
                        TGIconRow(icon: "paintbrush.pointed.fill", color: Color(hex: 0x3ab8ff), title: "Персональные цвета")
                    }
                    .buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    NavigationLink(value: SettingsPage.profileStyle) {
                        TGIconRow(icon: "paintpalette.fill", color: Color(hex: 0xff6fae), title: "Оформление профиля", value: model.me?.profileBg != nil || model.me?.profilePattern != nil ? "Своё" : "Стандартное")
                    }
                    .buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    Button { if model.isPremium { editEmojiStatus = true } else { model.askPremium() } } label: { TGIconRow(icon: "face.smiling", color: Theme.a1, title: "Эмодзи-статус") }
                    .sheet(isPresented: $editEmojiStatus) { EmojiStatusSheet().environmentObject(model) }
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    ExtraProfileRow(show: $showExtra)
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    Button { channelSheet = true } label: {
                        TGIconRow(icon: "megaphone.fill", color: Color(hex: 0xffa33a), title: "Канал", value: me?.channelTitle ?? "Добавить")
                    }
                    .buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    ProfileMusicEditRow().padding(.horizontal, 16)
                }
                Color.clear.frame(height: 22)
                TGCard {
                    Button { pwSheet = true } label: {
                        TGIconRow(icon: "key.fill", color: Color(hex: 0x2bd67b), title: "Пароль", value: "Изменить")
                    }
                    .buttonStyle(RowButtonStyle())
                }
                Color.clear.frame(height: 22)
                TGCard {
                    ForEach(accounts.list.filter { $0.id != model.myId }) { a in
                        Button { Task { await model.switchAccount(a.id) } } label: {
                            HStack(spacing: 14) {
                                AvatarView(name: a.name.isEmpty ? a.username : a.name, url: a.avatar, color: 0, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(a.name.isEmpty ? "Аккаунт" : a.name).font(.system(size: 17)).foregroundColor(Theme.text)
                                    if !a.username.isEmpty { Text("@" + a.username).font(.system(size: 13)).foregroundColor(Theme.muted) }
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.muted.opacity(0.6))
                            }
                            .padding(.horizontal, 18).frame(minHeight: 58).contentShape(Rectangle())
                        }
                        .buttonStyle(RowButtonStyle())
                        Divider().overlay(Theme.line).padding(.leading, 72)
                    }
                    Button { if !model.addAccount() { model.say(model.isPremium ? "Можно добавить не больше 3 аккаунтов" : "Несколько аккаунтов доступны в Premium") } } label: {
                        TGIconRow(icon: "person.badge.plus", color: Theme.a1, title: "Добавить аккаунт", value: nil)
                    }
                    .buttonStyle(RowButtonStyle())
                }
                TGHint(text: "Без Premium доступен один аккаунт, с Premium — до 3. Переключаться между ними можно здесь.")
                TGCard {
                    Button { confirmDelete = true } label: {
                        Text("Удалить аккаунт").font(.system(size: 17)).foregroundColor(Theme.danger)
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(RowButtonStyle())
                }
                Color.clear.frame(height: 40)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            first = me?.firstName ?? ""
            last = me?.lastName ?? ""
            bio = me?.bio ?? ""
            birthday = me?.birthday.map { String($0.prefix(10)) }
        }
        .sheet(isPresented: $showPicker) { AvatarPickerSheet().environmentObject(model) }
        .sheet(isPresented: $dateSheet) {
            NavigationStack {
                DatePicker("", selection: $datePick, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.wheel).labelsHidden().environment(\.locale, Locale(identifier: "ru_RU"))
                    .padding()
                    .navigationTitle("День рождения").navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            if birthday != nil { Button("Удалить", role: .destructive) { birthday = nil; dateSheet = false }.foregroundColor(Theme.danger) }
                            else { Button("Отмена") { dateSheet = false } }
                        }
                        ToolbarItem(placement: .confirmationAction) { LumoToolbarIcon(symbol: "checkmark", label: "Сохранить дату") { birthday = Birthday.string(datePick); dateSheet = false } }
                    }
            }
            .presentationDetents([.height(340)])
        }
        .sheet(isPresented: $showExtra) { ProfileExtraSheet().environmentObject(model) }
        .sheet(isPresented: $channelSheet) { ChannelPickSheet().environmentObject(model).presentationDetents([.medium, .large]) }
        .sheet(isPresented: $pwSheet) { PasswordSheet().environmentObject(model).presentationDetents([.height(300)]) }
        .confirmationDialog("Удалить аккаунт навсегда? Вернуть его будет нельзя.", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Удалить навсегда", role: .destructive) {
                Task { do { try await model.deleteAccount() } catch { model.say(error.localizedDescription) } }
            }
        }
    }

    private func save() {
        guard !saving else { return }
        saving = true
        Task {
            do {
                try await model.saveProfileFull(first: first, last: last, bio: bio, birthday: birthday)
                model.say("Сохранено")
                dismiss()
            } catch { model.say(error.localizedDescription) }
            saving = false
        }
    }
}

/// Выбор своего канала для профиля
struct ChannelPickSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let mine = model.chats.filter { $0.isChannel && $0.role == "owner" }
        NavigationStack {
            List {
                if mine.isEmpty {
                    Text("У вас пока нет своих каналов. Создайте канал — и его можно будет показать в профиле.").foregroundColor(Theme.muted)
                }
                ForEach(mine) { c in
                    Button {
                        Task { await model.setChannel(c.id); dismiss() }
                    } label: {
                        HStack(spacing: 12) {
                            AvatarView(name: c.displayName, url: c.displayAvatar, color: c.displayColor, size: 40)
                            Text(c.displayName).foregroundColor(Theme.text)
                            Spacer()
                            if model.me?.channelId == c.id { Image(systemName: "checkmark").foregroundColor(Theme.a1) }
                        }
                    }
                }
                if model.me?.channelId != nil {
                    Button("Убрать канал из профиля", role: .destructive) { Task { await model.setChannel(nil); dismiss() } }
                }
            }
            .navigationTitle("Канал в профиле").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { dismiss() } } }
        }
    }
}

struct PasswordSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var pw1 = ""
    @State private var pw2 = ""
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                SecureField("Новый пароль", text: $pw1).lumoField()
                SecureField("Повторите пароль", text: $pw2).lumoField()
                Spacer()
            }
            .padding(16)
            .navigationTitle("Пароль").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Отменить") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    LumoToolbarIcon(symbol: "checkmark", label: "Сохранить пароль") {
                        guard pw1.count >= 6 else { model.say("Пароль — минимум 6 символов"); return }
                        guard pw1 == pw2 else { model.say("Пароли не совпадают"); return }
                        Task {
                            do { try await model.setPassword(pw1); model.say("Пароль изменён"); dismiss() }
                            catch { model.say(error.localizedDescription) }
                        }
                    }
                }
            }
        }
    }
}

struct UsernameEditView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var u = ""
    @State private var busy = false
    var body: some View {
        let ok = u.lowercased().range(of: "^[a-z0-9_]{3,32}$", options: .regularExpression) != nil
        ScrollView {
            VStack(spacing: 0) {
                TGCard {
                    HStack(spacing: 2) {
                        Text("@").foregroundColor(Theme.muted)
                        TextField("username", text: $u).textInputAutocapitalization(.never).autocorrectionDisabled()
                    }
                    .font(.system(size: 17)).padding(.horizontal, 20).frame(height: 58)
                }
                .padding(.top, 16)
                TGHint(text: "Латинские буквы, цифры и _, от 3 до 32 символов. По этому имени вас смогут найти в Lumo.\nСсылка: " + "https://lumomess.ru/#@" + u.lowercased())
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Имя пользователя").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                LumoToolbarIcon(symbol: "checkmark", label: "Сохранить") {
                    busy = true
                    Task {
                        do { try await model.setUsername(u); model.say("Сохранено"); dismiss() } catch { model.say(error.localizedDescription) }
                        busy = false
                    }
                }
                .disabled(!ok || busy)
            }
        }
        .onAppear { if u.isEmpty { u = model.me?.username ?? "" } }
    }
}

struct ColorsEditView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var c = -1
    var body: some View {
        let me = model.me
        let sel = c < 0 ? (me?.color ?? 0) : c
        ScrollView {
            VStack(spacing: 0) {
                TGCard {
                    HStack(spacing: 14) {
                        AvatarView(name: me?.name ?? "", url: nil, color: sel, size: 56)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(me?.name ?? "").font(.system(size: 14, weight: .bold)).foregroundColor(Theme.nameColor(sel))
                            Text("Так ваше имя выглядит в группах").foregroundColor(Theme.text)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.panel2))
                        Spacer()
                    }
                    .padding(18)
                }
                .padding(.top, 16)
                TGHint(text: "Цвет используется для кружка с инициалами и вашего имени в группах.")
                TGCard {
                    HStack {
                        ForEach(0..<8, id: \.self) { i in
                            Button { withAnimation(.spring(response: 0.3)) { c = i } } label: {
                                ZStack {
                                    Circle().fill(Theme.avatarGradient(i)).frame(width: 36, height: 36)
                                    if sel == i { Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundColor(.white) }
                                }
                                .overlay(Circle().stroke(sel == i ? Theme.text : .clear, lineWidth: 2.5).frame(width: 42, height: 42))
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(BouncyButtonStyle())
                        }
                    }
                    .padding(.vertical, 18).padding(.horizontal, 8)
                }
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Персональные цвета").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                LumoToolbarIcon(symbol: "checkmark", label: "Сохранить цвет") { Task { await model.setColor(sel); model.say("Цвет сохранён"); dismiss() } }
            }
        }
    }
}

// MARK: - Звонки

// MARK: - Уведомления

struct NotificationsView: View {
    @EnvironmentObject var model: AppModel
    @State private var keepAlive = BackgroundKeeper.shared.enabled

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                FlowSettingsHero(icon: "bell.badge", title: "Всегда на связи", detail: "Управляйте уведомлениями и режимом тишины.")
                SectionTitle(text: "Уведомления")
                SettingsGroup {
                    SettingsRow(icon: "bell.badge.fill", color: Color(hex: 0xff5b5b), title: "Уведомления, когда Lumo свёрнут",
                                subtitle: "Сообщения и звонки приходят сразу. Расходует больше батареи") {
                        Toggle("", isOn: $keepAlive).labelsHidden().tint(Theme.a1)
                    }
                    .onChange(of: keepAlive) { v in BackgroundKeeper.shared.enabled = v }
                    Divider().overlay(Theme.line)
                    Button {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    } label: {
                        SettingsRow(icon: "gearshape.fill", color: Color(hex: 0x8e8ea8), title: "Настройки уведомлений iPhone", subtitle: "Звук, баннеры, значок на иконке")
                    }
                }
                Text("Если смахнуть Lumo из списка открытых приложений, iOS его закроет — тогда уведомления придут только через Telegram-бота.")
                    .font(.footnote).foregroundColor(Theme.muted).padding(.horizontal, 24)

                SectionTitle(text: "Режим тишины")
                SettingsGroup {
                    NavigationLink(value: SettingsPage.dnd) { DNDSettingsRow() }
                }
                SectionTitle(text: "Telegram")
                SettingsGroup {
                    if model.tgLinked {
                        SettingsRow(icon: "paperplane.fill", color: Color(hex: 0x2aabee), title: "Уведомления в Telegram",
                                    subtitle: "Подключено" + (model.botName.map { " · @" + $0 } ?? ""), chevron: false)
                        Divider().overlay(Theme.line)
                        Button { Task { await model.telegramOff() } } label: {
                            SettingsRow(icon: "bell.slash.fill", color: Theme.danger, title: "Отключить", titleColor: Theme.danger, chevron: false)
                        }
                    } else {
                        Button {
                            Task { if let u = await model.telegramLink() { await UIApplication.shared.open(u) } else { model.say("Бот уведомлений ещё не подключён") } }
                        } label: {
                            SettingsRow(icon: "paperplane.fill", color: Color(hex: 0x2aabee), title: "Подключить Telegram",
                                        subtitle: "Бот пришлёт сообщения и звонки, даже когда Lumo закрыт")
                        }
                    }
                }
            }
            .padding(.top, 12)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Уведомления и звуки")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Конфиденциальность (как в Telegram)

struct PrivItem {
    let key: String
    let title: String
    let question: String
    let hint: String
    var noneAllowed = true
}

let privacyItems: [PrivItem] = [
    PrivItem(key: "seen", title: "Время захода", question: "Кто видит время моего последнего входа?", hint: "Если вы скрываете время захода, вы тоже не увидите его у других. Вместо времени будет «был(а) недавно»."),
    PrivItem(key: "photo", title: "Фотографии профиля", question: "Кто видит фотографию моего профиля?", hint: "Те, кому фото недоступно, увидят цветной кружок с инициалами."),
    PrivItem(key: "bio", title: "Раздел «О себе»", question: "Кто видит раздел «О себе»?", hint: "Текст из раздела «О себе» в вашем профиле."),
    PrivItem(key: "phone", title: "Номер телефона", question: "Кто видит мой номер телефона?", hint: "Если выбрать «Никто», друзья не найдут вас по номеру в записной книжке."),
    PrivItem(key: "birthday", title: "День рождения", question: "Кто видит мой день рождения?", hint: "Дата рождения в вашем профиле."),
    PrivItem(key: "calls", title: "Звонки", question: "Кто может мне звонить?", hint: "Остальные не смогут вам позвонить."),
    PrivItem(key: "voice", title: "Голосовые сообщения", question: "Кто может присылать мне голосовые и видеосообщения?", hint: "Остальные смогут писать только текстом."),
    PrivItem(key: "messages", title: "Сообщения", question: "Кто может писать мне первым?", hint: "Тем, с кем вы уже переписываетесь, ограничение не помешает ответить.", noneAllowed: false),
    PrivItem(key: "invites", title: "Приглашения", question: "Кто может приглашать меня в группы и каналы?", hint: "Вы можете выбрать, кому разрешаете приглашать Вас в группы и каналы."),
]

struct PrivacyView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var e2e = E2E.shared
    @ObservedObject private var ex = ExtraStore.shared
    @ObservedObject private var store = PhoneStore.shared
    @State private var showLock = false
    @State private var showPolicy = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                FlowSettingsHero(icon: "shield.lefthalf.filled", title: "Lumo Security", detail: "Защита аккаунта, переписки и устройств")
                TGCard {
                    TGIconRow(icon: "checkmark.shield.fill", color: Theme.a1, title: "Защита входа", value: store.tfa ? "Двухэтапная" : "Настройте")
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    TGIconRow(icon: "lock.fill", color: Theme.a1, title: "Блокировка", value: ex.hasLock ? "Включена" : "Не настроена")
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    TGIconRow(icon: "key.fill", color: Theme.a1, title: "Ключи на устройстве", value: e2e.status == .ready ? "Доступны" : "Проверьте")
                }
                TGHint(text: "Статусы показывают текущие настройки, а не гарантируют отсутствие рисков.")
                SectionTitle(text: "Конфиденциальность")
                TGCard {
                    ForEach(Array(privacyItems.enumerated()), id: \.offset) { i, it in
                        NavigationLink(value: it.key == "messages" ? SettingsPage.msgPrivacy : SettingsPage.privacyKey(it.key)) {
                            let icon: String = it.key == "phone" || it.key == "calls" ? "phone" : it.key == "seen" ? "clock" : it.key == "photo" ? "photo" : it.key == "voice" ? "waveform" : it.key == "birthday" ? "birthday.cake" : it.key == "invites" ? "person.2" : it.key == "messages" ? "message" : "person"
                            TGIconRow(icon: icon, color: Theme.a1, title: it.title,
                                      value: it.key == "messages" ? (model.me?.privacy["msg_prem"] == "premium" ? "Контакты и Premium" : "Все") : privLabel(it.key == "phone" ? (model.me?.privacy["phone"] ?? "contacts") : (model.me?.priv(it.key) ?? "all")))
                        }.buttonStyle(RowButtonStyle())
                        if i < privacyItems.count - 1 { Divider().overlay(Theme.line).padding(.leading, 68) }
                    }
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    NavigationLink(value: SettingsPage.blocked) {
                        TGIconRow(icon: "hand.raised.fill", color: Theme.danger, title: "Заблокированные", value: model.blockedByMe.isEmpty ? "Никого" : "\(model.blockedByMe.count)")
                    }.buttonStyle(RowButtonStyle())
                }
                SectionTitle(text: "Безопасность")
                TGCard {
                    Button { showLock = true } label: {
                        TGIconRow(icon: "lock.fill", color: Theme.a1, title: "Блокировка приложения", value: ex.hasLock ? "Включена" : "Код при входе")
                    }.buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    NavigationLink(value: SettingsPage.twofa) {
                        TGIconRow(icon: "lock.shield.fill", color: Color(hex: 0xff8a3d), title: "Двухэтапная защита", value: store.tfa ? "Включена" : "Выключена")
                    }.buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    Button { if e2e.status == .ready { Task { model.say(await e2e.autoBackup() ? "Ключи сохранены автоматически" : "Не удалось сохранить ключи, попробуйте позже") } } else if e2e.status == .needRestore { e2e.promptBackup = true } } label: {
                        TGIconRow(icon: "lock.shield.fill", color: Theme.a1, title: "Сквозное шифрование", value: e2e.status == .ready ? (e2e.backedUp ? "Копия сохранена" : "Автоматически") : "Восстановить ключ")
                    }.buttonStyle(RowButtonStyle())
                    Divider().overlay(Theme.line).padding(.leading, 68)
                    NavigationLink(value: SettingsPage.devices) {
                        TGIconRow(icon: "laptopcomputer.and.iphone", color: Theme.a1, title: "Активные сеансы")
                    }.buttonStyle(RowButtonStyle())
                }
                TGHint(text: "Настройки видимости применяются к вашему аккаунту.")
                TGCard {
                    Button { showPolicy = true } label: {
                        TGIconRow(icon: "doc.text.fill", color: Color(hex: 0x13b0a5), title: "Политика конфиденциальности", value: "")
                    }
                    .buttonStyle(RowButtonStyle())
                }
                .padding(.top, 12)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .fullScreenCover(isPresented: $showLock) { LockSettingsSheet().environmentObject(model) }
        .sheet(isPresented: $showPolicy) { PolicyView() }
        .navigationTitle("Lumo Security")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.loadBlocks(); await model.loadMe(); await store.load() }
    }
}

struct PrivacyKeyView: View {
    @EnvironmentObject var model: AppModel
    let key: String

    var body: some View {
        let item = privacyItems.first { $0.key == key }
        let cur = key == "phone" ? (model.me?.privacy["phone"] ?? "contacts") : (model.me?.priv(key) ?? "all")
        let opts = ["all", "contacts"] + ((item?.noneAllowed ?? true) ? ["none"] : [])
        ScrollView {
            VStack(spacing: 0) {
                FlowSettingsHero(icon: "person.crop.circle.badge.checkmark", title: item?.title ?? "Конфиденциальность", detail: item?.question ?? "").padding(.vertical, 12)
                TGCard {
                    ForEach(Array(opts.enumerated()), id: \.offset) { i, v in
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            Task { await model.setPrivacyKey(key, v) }
                        } label: {
                            HStack {
                                Text(v == "contacts" ? "Мои контакты" : privLabel(v)).font(.system(size: 17)).foregroundColor(Theme.text)
                                Spacer()
                                if cur == v { Image(systemName: "checkmark").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.a1) }
                            }
                            .padding(.horizontal, 20).frame(height: 56).contentShape(Rectangle())
                        }
                        .buttonStyle(RowButtonStyle())
                        if i < opts.count - 1 { Divider().overlay(Theme.line).padding(.leading, 20) }
                    }
                }
                TGHint(text: item?.hint ?? "")
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle(item?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// «Кто может отправлять мне сообщения»: все или контакты и подписчики Premium
struct MsgPrivacyView: View {
    @EnvironmentObject var model: AppModel
    @State private var goPremium = false
    @State private var paidPrice = 0

    private func row(_ title: String, value: String, locked: Bool) -> some View {
        let cur = model.me?.privacy["msg_prem"] == "premium" ? "premium" : "all"
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            if value == "premium" && !model.isPremium { model.askPremium(); return }
            Task { await model.setPrivacyKey("msg_prem", value) }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    if cur == value { Image(systemName: "checkmark").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.a1) }
                    else if locked { Image(systemName: "lock.fill").font(.system(size: 16)).foregroundColor(Theme.muted) }
                }.frame(width: 28)
                Text(title).font(.system(size: 17)).foregroundColor(Theme.text)
                Spacer()
            }
            .padding(.horizontal, 20).frame(height: 58).contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("КТО МОЖЕТ ОТПРАВЛЯТЬ МНЕ СООБЩЕНИЯ").font(.system(size: 13)).foregroundColor(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.top, 20).padding(.bottom, 8)
                TGCard {
                    row("Все", value: "all", locked: false)
                    Divider().overlay(Theme.line).padding(.leading, 62)
                    row("Контакты и Premium-подписчики", value: "premium", locked: !model.isPremium)
                }
                TGHint(text: "Вы можете запретить входящие сообщения от пользователей, которых нет в Вашем списке контактов и которым Вы не писали сами.")
                NavigationLink(value: SettingsPage.premium) {
                    Text("Подробнее о Lumo Premium").font(.system(size: 16)).foregroundColor(Theme.a1)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.top, 8)
                }
                Text("ПЛАТНЫЕ СООБЩЕНИЯ").font(.system(size: 13)).foregroundColor(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 8)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach([(0, "Бесплатно"), (5, "5"), (10, "10"), (25, "25"), (50, "50"), (100, "100")], id: \.0) { v, t in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                if v > 0 && !model.isPremium { model.askPremium(); return }
                                Task {
                                    do { _ = try await API.shared.rpc("lm_paid_set", ["p_price": v]); paidPrice = v; model.say(v == 0 ? "Платные сообщения выключены" : "Цена сообщения: \(v)") }
                                    catch { model.say(error.localizedDescription) }
                                }
                            } label: {
                                Text(t).font(.system(size: 15, weight: .semibold)).foregroundColor(paidPrice == v ? .white : Theme.text)
                                    .padding(.horizontal, 16).padding(.vertical, 9)
                                    .background(paidPrice == v ? Theme.a1 : Theme.panel, in: Capsule())
                            }.buttonStyle(BouncyButtonStyle()).animation(.spring(response: 0.3, dampingFraction: 0.7), value: paidPrice)
                        }
                    }.padding(.horizontal, 20)
                }
                TGHint(text: "Незнакомые люди смогут написать вам только за люмены, а вы получите оплату. Контакты и те, с кем вы уже переписываетесь, пишут бесплатно. Отключить для конкретного человека можно в его чате.")
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Сообщения")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await model.loadMe()
            let r = try? await API.shared.rpc("lm_paid_get")
            paidPrice = (r as? Int) ?? (r as? NSNumber)?.intValue ?? 0
        }
    }
}

struct BlockedView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if model.blockedByMe.isEmpty {
                    Text("Вы никого не заблокировали").foregroundColor(Theme.muted).padding(40)
                }
                ForEach(Array(model.blockedByMe), id: \.self) { id in
                    HStack(spacing: 12) {
                        AvatarView(name: model.displayName(id), url: model.profiles[id]?.avatarURL, color: model.profiles[id]?.color ?? 0, size: 46)
                        Text(model.displayName(id)).font(.system(size: 16, weight: .bold))
                        Spacer()
                        Button("Разблокировать") { Task { await model.setBlocked(id, false) } }
                            .font(.subheadline.weight(.bold))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                }
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Заблокированные пользователи")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.loadBlocks(); await model.loadProfiles(Array(model.blockedByMe)) }
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Image("LaunchLogo").resizable().scaledToFit().frame(width: 96, height: 96).padding(19)
                    .background(Theme.a1.opacity(0.10), in: RoundedRectangle(cornerRadius: 27)).padding(.top, 20)
                Text("Lumo").font(.system(size: 30, weight: .heavy))
                BetaBadge()
                Text(Config.versionLabel).foregroundColor(Theme.muted)
                Text("Приложение в бета-версии: мы ещё исправляем ошибки. Если что-то работает не так — напишите нам.")
                    .font(.footnote).multilineTextAlignment(.center).foregroundColor(Theme.muted).padding(.horizontal, 30)
                Text("Быстрый и красивый мессенджер: переписка, голосовые и видеосообщения, звонки, истории, группы и каналы. Тот же аккаунт работает на сайте и в приложении.")
                    .multilineTextAlignment(.center).foregroundColor(Theme.text).padding(.horizontal, 30)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("О Lumo")
        .navigationBarTitleDisplayMode(.inline)
    }
}


/// Личный канал в профиле
struct ProfileChannelCard: View {
    @EnvironmentObject var model: AppModel
    let p: Profile
    var body: some View {
        if let id = p.channelId {
            Button {
                Task { if model.chat(id) != nil { model.open(id) } else { await model.join(id) } }
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("КАНАЛ").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted)
                    HStack(spacing: 12) {
                        AvatarView(name: p.channelTitle ?? "", url: p.channelAvatar, color: p.channelColor, size: 46)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.channelTitle ?? "Канал").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                            Text("\(p.channelMembers) подписч." + (p.channelUsername.map { " · @" + $0 } ?? "")).font(.subheadline).foregroundColor(Theme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(Theme.muted)
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 22).fill(Theme.panel))
                .padding(.horizontal, 14)
            }
            .buttonStyle(BouncyButtonStyle())
        }
    }
}

/// Вкладки профиля: Публикации (мои истории) · Подарки
struct MyProfileTabs: View {
    @Environment(\.accessibilityReduceMotion) private var reduceDropMotion
    @Namespace private var myTabsNS
    @EnvironmentObject var model: AppModel
    @ObservedObject private var store = GiftStore.shared
    @State private var tab = 0
    @State private var stories: [JSON]? = nil
    @State private var gift: OwnedGift?
    @State private var image: IdentifiedURL?
    @State private var video: IdentifiedURL?

    private func tabBtn(_ t: String, _ i: Int) -> some View {
        Button { withAnimation(reduceDropMotion ? nil : .interactiveSpring(response: 0.27, dampingFraction: 0.77)) { tab = i } } label: {
            Text(t).font(.system(size: 15, weight: .semibold))
                .foregroundColor(tab == i ? .white : Theme.text)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background {
                    if tab == i {
                        Capsule().fill(Theme.accent).matchedGeometryEffect(id: "profile", in: myTabsNS)
                    }
                }
                .background(Theme.panel, in: Capsule())
        }.buttonStyle(BouncyButtonStyle(drop: true, glass: false))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) { tabBtn("Публикации", 0); tabBtn("Подарки", 1); Spacer() }.padding(.horizontal, 14)
            if tab == 0 {
                if let l = stories {
                    if l.isEmpty {
                        Text("Вы ещё не публиковали истории").foregroundColor(Theme.muted).padding(24)
                    } else {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 3), spacing: 3) {
                            ForEach(Array(l.enumerated()), id: \.offset) { _, st in
                                let kind = st.str("kind") ?? "", url = st.str("media_url") ?? ""
                                Button {
                                    guard let u = URL(string: url) else { return }
                                    if kind == "video" { video = IdentifiedURL(url: u) } else if kind != "text" { image = IdentifiedURL(url: u) }
                                } label: {
                                    ZStack {
                                        Color.black
                                        if kind == "text" || url.isEmpty {
                                            Text(st.str("caption") ?? "").font(.system(size: 12)).foregroundColor(.white).multilineTextAlignment(.center).lineLimit(5).padding(6)
                                        } else {
                                            if let u = URL(string: url) {
                                                CachedImage(url: u) { $0.resizable().scaledToFill() } placeholder: { Color.clear }
                                            }
                                        }
                                        if kind == "video" { Image(systemName: "play.circle.fill").font(.system(size: 28)).foregroundColor(.white.opacity(0.9)) }
                                    }
                                    .aspectRatio(0.75, contentMode: .fit).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }.buttonStyle(BouncyButtonStyle())
                            }
                        }.padding(.horizontal, 14)
                    }
                } else { ProgressView().padding(30) }
            } else {
                if store.mine.isEmpty {
                    Text("Подарков пока нет").foregroundColor(Theme.muted).padding(24)
                } else {
                    OwnedGrid(list: store.mine) { gift = $0 }
                }
            }
        }
        .task {
            stories = ((try? await API.shared.rpc("lm_my_stories")) as? [JSON]) ?? []
            await store.load()
        }
        .sheet(item: $gift) { OwnedGiftSheet(o: $0).environmentObject(model) }
        .fullScreenCover(item: $image) { ImageScreen(url: $0.url) }
        .fullScreenCover(item: $video) { v in
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                VideoPlayer(player: AVPlayer(url: v.url)).ignoresSafeArea()
                Button { video = nil } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 30)).foregroundColor(.white).padding(16) }
            }
        }
    }
}
