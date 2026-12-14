import SwiftUI

// MARK: - Анимированные смайлик-статусы

/// Ключ хранится в профиле как «a:ключ»; у остальных клиентов он показывается как обычный эмодзи
let animEmoji: [(String, String)] = [("fire", "🔥"), ("heart", "❤️"), ("star", "⭐"), ("rocket", "🚀"), ("crown", "👑"), ("gem", "💎"),
                                      ("bolt", "⚡"), ("ghost", "👻"), ("sun", "☀️"), ("moon", "🌙"), ("clover", "🍀"), ("note", "🎵"),
                                      ("snow", "❄️"), ("trophy", "🏆"), ("skull", "💀"), ("pumpkin", "🎃"), ("confetti", "🎊"), ("witch", "🧙")]

func emojiGlyph(_ s: String) -> String {
    if s.hasPrefix("a:") { return animEmoji.first { $0.0 == String(s.dropFirst(2)) }?.1 ?? "⭐" }
    return s
}

/// Значок статуса: нарисованный анимированный значок или обычный эмодзи
struct StatusEmojiView: View {
    let s: String
    var size: CGFloat = 16

    var body: some View {
        if s.hasPrefix("a:") {
            DrawnStatusView(key: String(s.dropFirst(2)), size: size * 1.15)
        } else {
            Text(s).font(.system(size: size))
        }
    }
}

struct EmojiStatusSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    /// выбор значка для канала/группы: не сохраняет в профиль, а отдаёт выбранное
    var onPick: ((String) -> Void)? = nil

    private func choose(_ e: String) { if let f = onPick { f(e); dismiss() } else { Task { await model.setEmojiStatus(e); dismiss() } } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(onPick != nil ? "Значок показывается рядом с названием." : "Значок показывается рядом с вашим именем. Анимированные двигаются у всех, кто пользуется Lumo.")
                        .font(.footnote).foregroundColor(Theme.muted)
                    Text("Анимированные").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                        ForEach(animEmoji, id: \.0) { e in
                            Button { choose("a:" + e.0) } label: {
                                StatusEmojiView(s: "a:" + e.0, size: 32).frame(maxWidth: .infinity).frame(height: 58)
                                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14))
                            }
                        }
                    }
                    Button("Убрать статус", role: .destructive) { choose("") }
                        .padding(.top, 8)
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Смайлик-статус").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Закрыть") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

// MARK: - Страница Lumo Premium

struct Feat: Identifiable {
    let id = UUID()
    let icon: String, color: UInt32, title: String, desc: String
    var soon = false
}

/// Кнопка с градиентом и бегущим бликом
struct ShimmerButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            TimelineView(.animation) { tl in
                let x = ((tl.date.timeIntervalSinceReferenceDate / 2.2).truncatingRemainder(dividingBy: 1)) * 1.8 - 0.4
                Text(title).font(.system(size: 17, weight: .heavy)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background(
                        GeometryReader { geo in
                            ZStack {
                                LinearGradient(colors: [Color(hex: 0x5b8cff), Color(hex: 0xa066ff), Color(hex: 0xd86bff)], startPoint: .leading, endPoint: .trailing)
                                LinearGradient(colors: [.clear, .white.opacity(0.38), .clear], startPoint: .leading, endPoint: .trailing)
                                    .frame(width: geo.size.width * 0.36)
                                    .offset(x: geo.size.width * (x - 0.5))
                            }
                        }
                    )
                    .clipShape(Capsule())
            }
        }
        .buttonStyle(BouncyButtonStyle())
    }
}

private struct DetailIdx: Identifiable { let i: Int; var id: Int { i } }

struct PremiumPageView: View {
    @EnvironmentObject var model: AppModel
    @State private var plan = "year"
    @State private var until: String?
    @State private var owner = false
    @State private var showEmoji = false
    @State private var detail: Int?
    @State private var giftFriend = false
    @State private var giftRecipient: IdentifiedString?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var planSpace

    private let plans: [(String, String, String, String)] = [
        ("year", "12 месяцев", "2 490 ₽", "12 месяцев"),
        ("half", "6 месяцев", "1 490 ₽", "6 месяцев"),
        ("month", "1 месяц", "199 ₽", "без скидки"),
    ]
    private let features: [Feat] = [
        Feat(icon: "sparkles", color: 0xff9f0a, title: "Анимированные смайлик-статусы", desc: "Двигающийся значок рядом с именем"),
        Feat(icon: "party.popper.fill", color: 0xff5b7a, title: "Анимированные эффекты сообщений", desc: "Удерживайте кнопку отправки и выберите эффект"),
        Feat(icon: "face.smiling.inverse", color: 0xffb020, title: "Анимированные эмодзи", desc: "Вкладка «Анимации» в панели эмодзи: оживающие эмодзи в любом чате"),
        Feat(icon: "heart.circle.fill", color: 0xff5b7a, title: "До 3 реакций на сообщение", desc: "Без Premium — одна реакция"),
        Feat(icon: "doc.fill", color: 0x2b8cff, title: "Файлы до 200 МБ", desc: "Без Premium — до 100 МБ на файл или видео"),
        Feat(icon: "photo.artframe", color: 0x2b8cff, title: "Обои для вас и собеседника", desc: "Свои обои в личном чате — только для вас или сразу для двоих"),
        Feat(icon: "timer", color: 0x1fb6a6, title: "Исчезающие сообщения", desc: "Автоудаление в чате через час, день, неделю или месяц"),
        Feat(icon: "chart.bar.fill", color: 0x22a6ff, title: "Статистика каналов", desc: "Подписчики и посты по дням"),
        Feat(icon: "cpu.fill", color: 0xff8a3d, title: "Создание своих ботов", desc: "Через @botfather командой /newbot"),
        Feat(icon: "waveform", color: 0xa35bff, title: "Расшифровка голосовых и кружков", desc: "Кнопка справа от голосового сообщения"),
        Feat(icon: "square.grid.2x2.fill", color: 0x5b6cff, title: "Иконки приложения", desc: "Шесть оформлений иконки с премиум-значком"),
        Feat(icon: "faceid", color: 0x5b6cff, title: "Блокировка и Face ID", desc: "Код или Face ID при входе в Lumo"),
        Feat(icon: "envelope.fill", color: 0xffb020, title: "Писать мне только Premium", desc: "Ограничьте входящие сообщения в «Конфиденциальности»"),
        Feat(icon: "paintpalette.fill", color: 0xe05bff, title: "Свои цвета и фоны чатов", desc: "Цвет сообщений, обои и акценты оформления"),
        Feat(icon: "shield.lefthalf.filled", color: 0x2b8cff, title: "Запрет пересылки и скриншотов", desc: "Защищённый чат: пересылка и копирование отключены, экран скрывается при записи"),
        Feat(icon: "person.3.fill", color: 0x34c759, title: "Групповые голосовые и видеозвонки", desc: "Звонок с несколькими участниками"),
        Feat(icon: "person.crop.rectangle.fill", color: 0x64d2ff, title: "Размытие фона в видеозвонке", desc: "Кнопка «Фон» в звонке открывает системные эффекты камеры"),
        Feat(icon: "record.circle.fill", color: 0xff453a, title: "Запись звонка с согласия собеседника", desc: "Собеседник должен подтвердить запись", soon: true),
        Feat(icon: "video.circle.fill", color: 0xff5e8a, title: "Видео-аватарка", desc: "Видео до 10 секунд вместо фото — играет по кругу у всех в списке чатов"),
        Feat(icon: "star.fill", color: 0xffb020, title: "Значок Premium", desc: "Звезда рядом с именем в чатах и профиле"),
    ]
    private let about: [(String, String)] = [
        ("Что это", "Lumo Premium — необязательная подписка с дополнительными возможностями для общения. Основные функции мессенджера остаются бесплатными."),
        ("Где работает", "Подписка привязана к вашему аккаунту и действует на всех устройствах: сайт, iOS, Android и Windows."),
        ("Как оформить", "Нажмите «Оформить Premium» и оплатите банковской картой через ЮMoney прямо в Lumo. После оплаты значок и функции включаются сами, обычно за минуту."),
        ("Безопасность", "Шифрование медиа остаётся бесплатным для всех. Premium не даёт доступа к чужим перепискам."),
        ("Скоро", "Функции с пометкой «в разработке» появятся в следующих обновлениях."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                membershipCard
                purchaseButton
                if model.isPremium {
                    Button { showEmoji = true } label: {
                        HStack {
                            Image(systemName: "face.smiling").foregroundColor(Theme.a1)
                            Text("Мой эмодзи-статус").foregroundColor(Theme.text)
                            Spacer()
                            if let e = model.me?.emojiStatus { StatusEmojiView(s: e, size: 23) }
                            Image(systemName: "chevron.right").foregroundColor(Theme.muted).font(.caption)
                        }.padding(14).lumoGlass(RoundedRectangle(cornerRadius: 18), interactive: true)
                    }.buttonStyle(BouncyButtonStyle(drop: true))
                }
                section("Преимущества Premium")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach([0, 4, 13, 9], id: \.self) { i in featureTile(i) }
                }
                section("Тарифы")
                HStack(spacing: 8) {
                    ForEach(Array(plans.reversed()), id: \.0) { item in
                        planTile(item)
                    }
                }
                purchaseButton
                Button { giftFriend = true } label: {
                    HStack(spacing: 13) {
                        Image(systemName: "gift.fill").font(.system(size: 23)).foregroundColor(Theme.a1)
                            .frame(width: 48, height: 48).background(Theme.a1.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Подарить Premium").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                            Text("Подарите подписку другу").font(.caption).foregroundColor(Theme.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").foregroundColor(Theme.muted)
                    }.padding(13).lumoGlass(RoundedRectangle(cornerRadius: 22), interactive: true)
                }.buttonStyle(BouncyButtonStyle(drop: true))
                section("Все возможности")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(features.indices.filter { ![0, 4, 13, 9].contains($0) }, id: \.self) { i in featureTile(i) }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("О Lumo Premium").font(.headline).foregroundColor(Theme.text)
                    ForEach(Array(about.enumerated()), id: \.offset) { _, item in
                        Text(item.0).font(.subheadline.bold()).foregroundColor(Theme.a1)
                        Text(item.1).font(.subheadline).foregroundColor(Theme.muted)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(16)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22))
                Color.clear.frame(height: 90)
            }.padding(.horizontal, 16).padding(.top, 12)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Premium").navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEmoji) { EmojiStatusSheet().environmentObject(model) }
        .sheet(isPresented: $giftFriend) {
            PeoplePicker(title: "Кому подарить Premium", buttonTitle: "Далее") { ids in
                guard let id = ids.first else { return }
                giftFriend = false
                Task { try? await Task.sleep(nanoseconds: 450_000_000); giftRecipient = IdentifiedString(value: id) }
            }.environmentObject(model)
        }
        .sheet(item: $giftRecipient) { recipient in
            PremiumPlansSheet(to: recipient.value, sel: selectedMonths).environmentObject(model)
        }
        .sheet(item: Binding(get: { detail.map { DetailIdx(i: $0) } }, set: { detail = $0?.i })) { d in
            PremiumDetailSheet(features: features, index: d.i, owner: owner) {
                detail = nil; Pay.shared.showPlans(months: selectedMonths)
            }.environmentObject(model)
        }
        .task { await refreshStatus() }
        .onReceive(NotificationCenter.default.publisher(for: .lumoPaid)) { _ in Task { await refreshStatus() } }
    }

    private var selectedMonths: Int { plan == "year" ? 12 : plan == "half" ? 6 : 1 }

    private func refreshStatus() async {
        if let r = try? await API.shared.rpc("lm_my_premium", [:]) {
            let o = (r as? [String: Any]) ?? ((r as? [[String: Any]])?.first)
            if let o = o { owner = (o["owner"] as? Bool) ?? false; until = o["until"] as? String }
        }
    }

    private var membershipCard: some View {
        let dark = scheme == .dark
        return ZStack(alignment: .trailing) {
            RoundedRectangle(cornerRadius: 26).fill(LinearGradient(
                colors: dark ? [Color(hex: 0x161422), Color(hex: 0x36234C), Color(hex: 0x6949A3)] :
                    [Color(hex: 0xEBE1FF), Color(hex: 0xCDBBFF), Color(hex: 0xA99AF8)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            Ellipse().strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
                .frame(width: 175, height: 80).rotationEffect(.degrees(-30)).offset(x: 42, y: 35)
            Image(systemName: "crown.fill").font(.system(size: 66, weight: .medium))
                .foregroundStyle(LinearGradient(colors: dark ? [Color(hex: 0xFFF0AE), Color(hex: 0xB98BFF), Color(hex: 0x6E55DA)] : [.white, Color(hex: 0x976EF1), Color(hex: 0x5C4AC7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: Color(hex: 0xBEA0FF).opacity(0.65), radius: 12)
                .rotationEffect(.degrees(-9)).padding(.trailing, 20).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 10) {
                Label("Lumo Premium", systemImage: "crown").font(.system(size: 21, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(model.isPremium ? (owner ? "Активен бессрочно" : (until.map { "До " + String($0.prefix(10)) } ?? "Подписка активна")) : "Не активен")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(dark ? .white : Color(hex: 0x523B9F))
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background((model.isPremium ? Color.green : Color.white).opacity(dark ? 0.17 : 0.45), in: Capsule())
                Text("Больше свободы в общении").font(.caption).opacity(0.78)
            }.foregroundColor(dark ? .white : Color(hex: 0x302254))
                .padding(18).padding(.trailing, 92).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(height: 153).clipShape(RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(dark ? 0.19 : 0.5), lineWidth: 1))
            .shadow(color: Color(hex: 0x8C6BE6).opacity(0.16), radius: 12, y: 5)
    }

    private var purchaseButton: some View {
        Button { Pay.shared.showPlans(months: selectedMonths) } label: {
            Text(model.isPremium ? "Продлить Premium" : "Подключить Premium")
                .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                .frame(maxWidth: .infinity).frame(height: 51)
                .lumoGlass(Capsule(), interactive: true, tint: Color(hex: 0x7653DB))
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private func section(_ title: String) -> some View {
        Text(title).font(.system(size: 21, weight: .bold)).foregroundColor(Theme.text)
    }

    private func featureTile(_ i: Int) -> some View {
        let f = features[i]
        return Button { detail = i } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: f.icon).font(.system(size: 20, weight: .semibold)).foregroundColor(Theme.a1)
                    .frame(width: 35, height: 35).background(Theme.a1.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                Text(f.title).font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.text).lineLimit(2)
                Text(f.soon ? "В разработке" : f.desc).font(.system(size: 11)).foregroundColor(Theme.muted).lineLimit(2)
            }.frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading).padding(11)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private func planTile(_ item: (String, String, String, String)) -> some View {
        let on = plan == item.0
        let months = item.0 == "year" ? 12 : item.0 == "half" ? 6 : 1
        let price = PremiumPlansSheet.plans.first { $0.m == months }?.price ?? 0
        return Button {
            withAnimation(reduced ? nil : .spring(response: 0.32, dampingFraction: 0.82)) { plan = item.0 }
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                Text(item.1).font(.system(size: 12, weight: .semibold)).foregroundColor(Theme.text)
                Text(rub(Double(price))).font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
                Text(months == 1 ? "За месяц" : rub(Double(price) / Double(months)) + "/мес")
                    .font(.system(size: 10)).foregroundColor(Theme.muted)
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(on ? Theme.a1 : Theme.muted)
            }.lineLimit(1).minimumScaleFactor(0.65)
                .padding(11).frame(maxWidth: .infinity, alignment: .leading).frame(height: 114)
                .background {
                    RoundedRectangle(cornerRadius: 18).fill(Theme.panel)
                    if on {
                        Color.clear.lumoGlass(RoundedRectangle(cornerRadius: 18), tint: Theme.a1.opacity(0.18))
                            .matchedGeometryEffect(id: "premiumPlan", in: planSpace)
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(on ? Theme.a1 : Theme.line, lineWidth: on ? 1.5 : 0.7))
        }.buttonStyle(BouncyButtonStyle(drop: true)).accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Эффекты сообщений

let fxList = ["👍", "👎", "❤️", "🔥", "🎉", "💩", "😍", "🤩", "🥳", "💯", "👏", "😂", "😢", "😡"]

private struct FxParticle {
    let x: CGFloat, delay: CGFloat, size: CGFloat, dx: CGFloat, dy: CGFloat, rot: CGFloat
}

/// Облако эмодзи, летящее по экрану
struct FxOverlayView: View {
    let emoji: String
    let onDone: () -> Void
    @State private var start = Date()
    @State private var parts: [FxParticle] = []

    private var up: Bool { emoji == "🔥" || emoji == "❤️" || emoji == "😍" }
    private var down: Bool { emoji == "💩" }

    private func make() -> [FxParticle] {
        (0..<28).map { _ in
            FxParticle(x: 0.08 + CGFloat.random(in: 0...1) * 0.84, delay: CGFloat.random(in: 0...0.35), size: 22 + CGFloat.random(in: 0...32),
                       dx: (CGFloat.random(in: 0...1) - 0.5) * ((up || down) ? 0.3 : 0.9),
                       dy: up ? -(0.4 + CGFloat.random(in: 0...0.35)) : (down ? (0.5 + CGFloat.random(in: 0...0.3)) : (CGFloat.random(in: 0...1) - 0.5) * 0.6),
                       rot: (CGFloat.random(in: 0...1) - 0.5) * 120)
        }
    }

    private func one(_ q: FxParticle, _ prog: CGFloat, _ size: CGSize) -> some View {
        let t = min(1, max(0, (prog - q.delay) / (1 - q.delay)))
        let a = t < 0.15 ? t / 0.15 : 1 - (t - 0.15) / 0.85
        let y0 = up ? size.height * (0.7 + q.delay * 0.7) : (down ? size.height * 0.05 : size.height * 0.5)
        return Text(emoji).font(.system(size: q.size))
            .scaleEffect(0.3 + 0.9 * t)
            .rotationEffect(.degrees(Double(q.rot * t)))
            .opacity(Double(max(0, min(1, a))))
            .position(x: size.width * (q.x + q.dx * t), y: y0 + q.dy * size.height * t)
    }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { tl in
                let prog = CGFloat(tl.date.timeIntervalSince(start) / 2.8)
                ZStack {
                    ForEach(0..<parts.count, id: \.self) { i in one(parts[i], prog, geo.size) }
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
        .task {
            start = Date(); parts = make()
            try? await Task.sleep(nanoseconds: 2_900_000_000)
            onDone()
        }
    }
}

/// Меню долгого нажатия на кнопку отправки: эффекты и действия на размытом фоне
struct SendMenuOverlay: View {
    @EnvironmentObject var model: AppModel
    let text: String
    var onClose: () -> Void
    var onFx: (String) -> Void
    var onAction: (Int) -> Void
    var onSend: () -> Void
    @State private var more = false

    private func cell(_ e: String) -> some View {
        Button { onFx(e) } label: {
            ZStack(alignment: .bottomTrailing) {
                Text(e).font(.system(size: 28)).frame(width: 42, height: 42)
                if !model.isPremium {
                    Image(systemName: "lock.fill").font(.system(size: 8, weight: .bold)).foregroundColor(.white)
                        .frame(width: 15, height: 15).background(Circle().fill(Theme.muted))
                }
            }
        }
    }

    private func row(_ icon: String, _ t: String, _ k: Int) -> some View {
        Button { onAction(k) } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 18)).frame(width: 24)
                Text(t).font(.system(size: 16))
                Spacer()
            }
            .foregroundColor(Theme.text).padding(.horizontal, 14).padding(.vertical, 13)
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea().onTapGesture { onClose() }
            VStack(alignment: .trailing, spacing: 10) {
                VStack(spacing: 6) {
                    Text("Добавить анимированный эффект").font(.system(size: 14)).foregroundColor(Theme.muted)
                    HStack { ForEach(Array(fxList.prefix(7)), id: \.self) { cell($0) } }
                    if more { HStack { ForEach(Array(fxList.dropFirst(7)), id: \.self) { cell($0) } } }
                    else {
                        Button { withAnimation(Motion.snappy) { more = true } } label: {
                            Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                                .frame(width: 32, height: 32).background(Circle().fill(Theme.a1.opacity(0.5)))
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .padding(10).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28))
                HStack(alignment: .bottom, spacing: 10) {
                    Text(String(text.prefix(400))).font(.system(size: 16)).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 20).fill(Theme.accent))
                    Button { onSend() } label: {
                        Image(systemName: "arrow.up").font(.system(size: 17, weight: .heavy)).foregroundColor(.white)
                            .frame(width: 48, height: 48).background(Circle().fill(Theme.accent))
                    }
                }
                VStack(spacing: 0) {
                    row("bell.slash", "Отправить без звука", 0)
                    row("clock", "Отложить отправку", 1)
                    row("list.bullet", "Запланированные", 2)
                }
                .frame(width: 260).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26))
            }
            .padding(14).padding(.bottom, 58)
        }
        .transition(.opacity)
    }
}


// MARK: - Иконка приложения

struct AppIconSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var cur: String? = UIApplication.shared.alternateIconName
    private var icons: [(String?, String, String)] {
        var l = baseIcons
        // иконка события Vice Nights — бесплатно для всех, пока идёт событие (или если уже стоит)
        if Vice.available || UIApplication.shared.alternateIconName == "AppIcon-vice" { l.insert(("AppIcon-vice", "Vice Nights", "IconPrev-vice"), at: 1) }
        return l
    }
    private let baseIcons: [(String?, String, String)] = [
        (nil, "Классика", "IconPrev-classic"), ("AppIcon-gold", "Золото", "IconPrev-gold"), ("AppIcon-aurora", "Аврора", "IconPrev-aurora"),
        ("AppIcon-midnight", "Полночь", "IconPrev-midnight"), ("AppIcon-sakura", "Сакура", "IconPrev-sakura"), ("AppIcon-neon", "Неон", "IconPrev-neon"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Иконка на экране «Домой» поменяется сразу.").font(.footnote).foregroundColor(Theme.muted)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 16) {
                        ForEach(icons, id: \.1) { ic in
                            Button { pick(ic.0) } label: {
                                VStack(spacing: 6) {
                                    IconPreview(name: ic.2)
                                        .frame(width: 80, height: 80)
                                        .clipShape(RoundedRectangle(cornerRadius: 18))
                                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(cur == ic.0 ? Theme.a1 : Color.clear, lineWidth: 3).padding(-2))
                                    Text(ic.1).font(.system(size: 13, weight: .semibold)).foregroundColor(cur == ic.0 ? Theme.a1 : Theme.text)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Иконка приложения").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Закрыть") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func pick(_ name: String?) {
        if name != nil && name != "AppIcon-vice" && !model.isPremium { model.askPremium(); return }
        UIApplication.shared.setAlternateIconName(name) { err in
            DispatchQueue.main.async {
                if let err = err { model.say(err.localizedDescription) } else { cur = name }
            }
        }
    }
}

/// Превью иконки из каталога ресурсов (набор иконок читаем из бандла как файл, иначе рисуем градиент)
private struct IconPreview: View {
    let name: String
    var body: some View {
        if let img = UIImage(named: name) {
            Image(uiImage: img).resizable().scaledToFill()
        } else {
            LinearGradient(colors: [Color(hex: 0x7c5cff), Color(hex: 0x22c1ff)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay(Image(systemName: "bubble.left.fill").font(.system(size: 34)).foregroundColor(.white))
        }
    }
}
