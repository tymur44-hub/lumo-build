import SwiftUI

extension AppModel {
    /// Войти по одноразовому токену, который выдал сервер после проверки кода
    func phoneLogin(_ tokenHash: String, created: Bool) async throws {
        try await API.shared.verifyMagic(tokenHash)
        loggedIn = true
        await start()
        if created {
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                say("Аккаунт создан — имя и юзернейм можно поменять в настройках")
            }
        }
    }
}

enum PhoneMode { case login, bind }

/// Номер → код → (имя) → (пароль двухэтапной защиты) → анимация успеха
struct PhoneAuthView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var store = PhoneStore.shared
    let mode: PhoneMode
    var required = false
    var onClose: (() -> Void)?

    private enum Step { case phone, code, name, username, tfa, done }
    @State private var step: Step = .phone
    @State private var digits = ""          // 10 цифр после +7
    @State private var code = ""
    @State private var name = ""
    @State private var lastName = ""
    @State private var username = ""
    @State private var tfaPwd = ""
    @State private var tfaHint = ""
    @State private var error: String?
    @State private var busy = false
    @State private var resend = 0
    @State private var isNew = false
    @State private var resetNote: String?
    @State private var chan = "sms"
    @State private var tgLink: String?
    @State private var tgDirect = false
    @Environment(\.openURL) private var openURL
    @FocusState private var focus: Bool

    private var full: String { "7" + digits }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            if step == .done {
                SuccessBurst(title: mode == .bind ? "Номер привязан" : "Готово")
                    .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    HStack {
                        if step != .phone || !required {
                            Button { back() } label: {
                                Image(systemName: step == .phone ? "xmark" : "chevron.left").font(.system(size: 17, weight: .bold))
                                    .foregroundColor(Theme.text).frame(width: 40, height: 40).background(.ultraThinMaterial, in: Circle())
                            }
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.top, 10)
                    ScrollView {
                        VStack(spacing: 14) {
                            Image(systemName: icon).font(.system(size: 34, weight: .semibold)).foregroundColor(.white)
                                .frame(width: 92, height: 92).background(Theme.accent, in: RoundedRectangle(cornerRadius: 29))
                                .shadow(color: Theme.a1.opacity(0.4), radius: 14, y: 6).padding(.top, 30)
                            Text(title).font(.system(size: 26, weight: .heavy)).foregroundColor(Theme.text).multilineTextAlignment(.center)
                            Text(subtitle).font(.system(size: 15)).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(.horizontal, 20)
                            content.padding(.top, 8)
                            if let e = error { Text(e).font(.subheadline).foregroundColor(Theme.danger).multilineTextAlignment(.center) }
                            if let r = resetNote { Text(r).font(.footnote).foregroundColor(Theme.muted).multilineTextAlignment(.center) }
                        }
                        .padding(.horizontal, 24)
                    }
                    .scrollDismissesKeyboard(.interactively)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
        .onAppear { focus = true }
        .task(id: resend) {
            guard resend > 0 else { return }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            if resend > 0 { resend -= 1 }
        }
    }

    private var icon: String {
        switch step { case .phone: return "phone.fill"; case .code: return "message.fill"; case .name: return "person.fill"; case .username: return "at"; case .tfa: return "lock.fill"; case .done: return "checkmark" }
    }
    private var title: String {
        switch step {
        case .phone: return mode == .bind ? "Привяжите номер телефона" : "Ваш номер телефона"
        case .code: return "Введите код"
        case .name: return "Как вас зовут?"
        case .username: return "Придумайте юзернейм"
        case .tfa: return "Пароль защиты"
        case .done: return ""
        }
    }
    private var subtitle: String {
        switch step {
        case .phone: return mode == .bind ? "Номер нужен для входа и защиты аккаунта. Видеть его можно ограничить в настройках." : "Введите российский номер для входа или создания аккаунта."
        case .code:
            if chan == "telegram" { return tgDirect ? "Код отправлен вам в Telegram (бот Lumo)" : "Откройте бота Lumo в Telegram, нажмите «Старт» и поделитесь номером — код придёт в чат" }
            return "Код отправлен на " + PhoneStore.pretty(full)
        case .name: return "Имя и фамилия по желанию — их увидят ваши контакты. Можно пропустить."
        case .username: return "По юзернейму вас смогут найти. Латиница, цифры и _, от 3 символов."
        case .tfa: return "Для аккаунта включена двухэтапная аутентификация. Введите пароль." + (tfaHint.isEmpty ? "" : "\nПодсказка: " + tfaHint)
        case .done: return ""
        }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .phone:
            VStack(spacing: 14) {
                VStack(spacing: 0) {
                    HStack { Text("🇷🇺 Россия").font(.subheadline.weight(.semibold)); Spacer(); Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.a1) }.padding(16)
                    Divider()
                HStack(spacing: 8) {
                    Text("+7").font(.system(size: 20, weight: .semibold)).foregroundColor(Theme.text)
                    PhoneDigitsField(digits: Binding(get: { digits }, set: { digits = $0; error = nil }))
                    .frame(height: 40)
                }
                .padding(.horizontal, 16).frame(height: 56)
                }
                .foregroundColor(Theme.text)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.a1.opacity(0.2), lineWidth: 1))
                GradientButton(title: "Получить код", loading: busy) { sendCode() }
                    .opacity(digits.count == 10 ? 1 : 0.5).disabled(digits.count != 10)
                if mode == .bind && !required {
                    // отсрочка доступна только один раз
                    EmptyView()
                }
            }
        case .code:
            VStack(spacing: 18) {
                ZStack {
                    TextField("", text: Binding(get: { code }, set: { v in
                        code = String(v.filter { $0.isNumber }.prefix(5)); error = nil
                        if code.count == 5 { verify() }
                    }))
                    .keyboardType(.numberPad).textContentType(.oneTimeCode).focused($focus).opacity(0.01).frame(width: 1, height: 1)
                    HStack(spacing: 10) {
                        ForEach(0..<5, id: \.self) { i in
                            let ch = i < code.count ? String(Array(code)[i]) : ""
                            Text(ch).font(.system(size: 28, weight: .heavy)).foregroundColor(Theme.text)
                                .frame(width: 54, height: 66)
                                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(i == code.count ? Theme.a1 : (error != nil ? Theme.danger.opacity(0.6) : .clear), lineWidth: 2))
                                .scaleEffect(i == code.count - 1 ? 1.06 : 1)
                                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: code.count)
                        }
                    }
                    .contentShape(Rectangle()).onTapGesture { focus = true }
                }
                if busy { ProgressView() }
                if chan == "telegram", !tgDirect, let l = tgLink, let u = URL(string: l) {
                    GradientButton(title: "Открыть Telegram", loading: false) { openURL(u) }
                }
                if chan == "sms" {
                    Button("Получить код в Telegram") { sendCode(viaTg: true) }.font(.footnote.weight(.semibold))
                }
                Button { if resend == 0 { sendCode() } } label: {
                    Text(resend > 0 ? "Отправить ещё раз через \(resend) с" : "Отправить код ещё раз").font(.system(size: 15, weight: .semibold))
                        .foregroundColor(resend > 0 ? Theme.muted : Theme.a1)
                }
                Button("Изменить номер") { code = ""; error = nil; step = .phone }.font(.footnote.weight(.semibold))
            }
        case .name:
            VStack(spacing: 14) {
                TextField("Имя", text: $name).textContentType(.givenName).lumoField().focused($focus)
                TextField("Фамилия", text: $lastName).textContentType(.familyName).lumoField()
                GradientButton(title: "Продолжить", loading: false) { error = nil; step = .username }
                Button("Пропустить") { name = ""; lastName = ""; error = nil; step = .username }.font(.footnote.weight(.semibold))
            }
        case .username:
            VStack(spacing: 14) {
                TextField("Юзернейм", text: Binding(get: { username }, set: { v in
                    username = String(v.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }.prefix(32)); error = nil
                }))
                .textInputAutocapitalization(.never).autocorrectionDisabled().textContentType(.username).lumoField().focused($focus)
                GradientButton(title: "Готово", loading: busy) { verify() }
                    .opacity(username.count < 3 ? 0.5 : 1).disabled(username.count < 3)
            }
        case .tfa:
            VStack(spacing: 14) {
                SecureField("Пароль", text: $tfaPwd).lumoField().focused($focus)
                GradientButton(title: "Войти", loading: busy) { verify() }
                    .opacity(tfaPwd.isEmpty ? 0.5 : 1).disabled(tfaPwd.isEmpty)
                Button("Забыли пароль?") { verify(reset: true) }.font(.footnote.weight(.semibold))
            }
        case .done: EmptyView()
        }
    }

    private func format(_ d: String) -> String {
        let a = Array(d); var s = ""
        for (i, c) in a.enumerated() {
            if i == 3 || i == 6 { s += (i == 3 ? " " : "-") }
            if i == 8 { s += "-" }
            s.append(c)
        }
        return s
    }

    private func back() {
        error = nil; resetNote = nil
        switch step {
        case .phone: onClose?()
        case .code: code = ""; step = .phone
        case .name, .tfa: code = ""; tfaPwd = ""; step = .code
        case .username: step = .name
        case .done: break
        }
    }

    private func fail(_ j: JSON) {
        let c = j.str("error") ?? ""
        error = PhoneStore.message(c, j)
        if ["sms_off", "sms_fail", "busy", "too_many", "server", "link"].contains(c) { store.authFailed = true }
        if c == "username_taken" || c == "bad_username" { UINotificationFeedbackGenerator().notificationOccurred(.error); return }
        if c == "bad_code" || c == "expired" || c == "locked" { UINotificationFeedbackGenerator().notificationOccurred(.error); code = "" }
        if c == "bad_tfa" { UINotificationFeedbackGenerator().notificationOccurred(.error); tfaPwd = "" }
    }

    private func sendCode(viaTg: Bool = false) {
        guard digits.count == 10, !busy else { return }
        if mode == .login && RemoteConfig.shared.secretNumbers.contains(full) { digits = ""; store.legacyRequest = true; return }
        busy = true; error = nil
        Task {
            defer { busy = false }
            do {
                var body: JSON = ["phone": full, "purpose": mode == .bind ? "bind" : "auth"]
                if viaTg { body["channel"] = "telegram" }
                let j = try await store.call("send", body, auth: mode == .bind)
                if j.str("error") != nil { fail(j); return }
                code = ""; resend = 60; step = .code; focus = true
                chan = j.str("channel") ?? "sms"; tgLink = j.str("link"); tgDirect = (j["direct"] as? Bool) == true
                if chan == "telegram", !tgDirect, let l = tgLink, let u = URL(string: l) { openURL(u) }
            } catch { self.error = "Нет соединения. Попробуйте ещё раз"; store.authFailed = true }
        }
    }

    private func verify(reset: Bool = false) {
        guard !busy else { return }
        busy = true; error = nil
        Task {
            defer { busy = false }
            var body: JSON = ["phone": full, "code": code, "purpose": mode == .bind ? "bind" : "auth"]
            if !name.trimmingCharacters(in: .whitespaces).isEmpty { body["name"] = name.trimmingCharacters(in: .whitespaces) }
            if !lastName.trimmingCharacters(in: .whitespaces).isEmpty { body["last_name"] = lastName.trimmingCharacters(in: .whitespaces) }
            if !username.isEmpty { body["username"] = username }
            if !tfaPwd.isEmpty { body["tfa"] = tfaPwd }
            if reset { body["reset_tfa"] = true }
            do {
                let j = try await store.call("verify", body, auth: mode == .bind)
                if j.str("error") != nil { fail(j); if j.str("error") == "expired" || j.str("error") == "locked" { step = .code }; return }
                if (j["need_name"] as? Bool) == true { step = .name; return }
                if (j["need_tfa"] as? Bool) == true { tfaHint = j.str("hint") ?? ""; step = .tfa; return }
                if (j["reset_pending"] as? Bool) == true {
                    resetNote = "Запрос на сброс пароля принят. Сбросить его можно через 7 дней: повторите вход и нажмите «Забыли пароль?»."
                    return
                }
                if mode == .bind {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    withAnimation(Motion.snappy) { step = .done }
                    await store.load()
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    onClose?()
                } else if let th = j.str("token_hash") {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    isNew = (j["created"] as? Bool) ?? false
                    withAnimation(Motion.snappy) { step = .done }
                    try? await Task.sleep(nanoseconds: 1_600_000_000)
                    try await model.phoneLogin(th, created: isNew)
                    onClose?()
                }
            } catch { self.error = "Нет соединения. Попробуйте ещё раз" }
        }
    }
}

/// Красивая анимация после верного кода: круг рисуется, галочка, волны и искры
struct SuccessBurst: View {
    let title: String
    @State private var ring: CGFloat = 0
    @State private var fill = false
    @State private var check: CGFloat = 0
    @State private var wave = false
    @State private var spark = false

    var body: some View {
        VStack(spacing: 26) {
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle().stroke(Theme.a1.opacity(wave ? 0 : 0.5), lineWidth: 3)
                        .frame(width: 110, height: 110)
                        .scaleEffect(wave ? 2.4 + CGFloat(i) * 0.5 : 1)
                        .animation(.easeOut(duration: 1.3).delay(0.45 + Double(i) * 0.18), value: wave)
                }
                ForEach(0..<14, id: \.self) { i in
                    let a = Double(i) / 14 * 2 * .pi
                    Circle().fill([Theme.a1, Theme.a2, Color.yellow, Color.pink][i % 4])
                        .frame(width: i % 2 == 0 ? 9 : 6, height: i % 2 == 0 ? 9 : 6)
                        .offset(x: spark ? CGFloat(cos(a)) * 110 : 0, y: spark ? CGFloat(sin(a)) * 110 : 0)
                        .scaleEffect(spark ? 0.2 : 1).opacity(spark ? 0 : 1)
                        .animation(.easeOut(duration: 0.9).delay(0.5), value: spark)
                }
                Circle().trim(from: 0, to: ring).stroke(Theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90)).frame(width: 112, height: 112)
                Circle().fill(Theme.accent).frame(width: 112, height: 112).scaleEffect(fill ? 1 : 0.2).opacity(fill ? 1 : 0)
                CheckShape().trim(from: 0, to: check).stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                    .frame(width: 50, height: 38)
            }
            .frame(height: 260)
            Text(title).font(.system(size: 28, weight: .heavy)).foregroundColor(Theme.text).opacity(fill ? 1 : 0).offset(y: fill ? 0 : 12)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5)) { ring = 1 }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6).delay(0.4)) { fill = true }
            withAnimation(.easeOut(duration: 0.4).delay(0.65)) { check = 1 }
            wave = true; spark = true
        }
    }
}

struct CheckShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY + 2))
        p.addLine(to: CGPoint(x: r.width * 0.36, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        return p
    }
}

/// Напоминание «привяжите номер»: отсрочка на 7 дней один раз, потом привязка обязательна
struct PhoneReminderSheet: View {
    @ObservedObject private var store = PhoneStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var bind = false

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "phone.badge.checkmark").font(.system(size: 40)).foregroundColor(.white)
                .frame(width: 88, height: 88).background(Circle().fill(Theme.accent)).padding(.top, 30)
            Text("Привяжите номер телефона").font(.system(size: 24, weight: .heavy)).foregroundColor(Theme.text).multilineTextAlignment(.center)
            Text(store.status == "remind"
                 ? "Теперь в Lumo можно входить по номеру и защитить аккаунт кодом. Привязать номер нужно в течение 7 дней."
                 : "Привязать номер нужно до " + (store.skipText) + ". После этого пользоваться Lumo без номера будет нельзя.")
                .font(.system(size: 15)).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(.horizontal, 24)
            Spacer()
            GradientButton(title: "Привязать номер") { bind = true }.padding(.horizontal, 24)
            Button(store.status == "remind" ? "Напомнить через 7 дней" : "Позже") {
                Task { if store.status == "remind" { await store.skip() }; store.reminderShown = true; dismiss() }
            }.font(.system(size: 16, weight: .semibold)).padding(.bottom, 20)
        }
        .background(Theme.bg.ignoresSafeArea())
        .fullScreenCover(isPresented: $bind) { PhoneAuthView(mode: .bind) { bind = false; if store.phone != nil { dismiss() } } }
        .presentationDetents([.large])
    }
}



/// Поле номера: цифры форматируются на лету, курсор всегда остаётся в конце и не «прыгает»
struct PhoneDigitsField: UIViewRepresentable {
    @Binding var digits: String

    static func format(_ d: String) -> String {
        var s = ""
        for (i, c) in d.enumerated() {
            if i == 3 { s += " " }
            if i == 6 || i == 8 { s += "-" }
            s.append(c)
        }
        return s
    }

    func makeUIView(context: Context) -> UITextField {
        let t = UITextField()
        t.keyboardType = .numberPad
        t.font = .systemFont(ofSize: 20, weight: .semibold)
        t.placeholder = "900 123-45-67"
        t.textContentType = .telephoneNumber
        t.delegate = context.coordinator
        t.setContentHuggingPriority(.defaultLow, for: .horizontal)
        t.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        t.text = Self.format(digits)
        DispatchQueue.main.async { t.becomeFirstResponder() }   // клавиатура открывается один раз при появлении
        return t
    }

    func updateUIView(_ t: UITextField, context: Context) {
        context.coordinator.parent = self
        let want = Self.format(digits)
        if t.text != want { t.text = want }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: PhoneDigitsField
        init(_ p: PhoneDigitsField) { parent = p }

        @objc func changed(_ t: UITextField) {
            var d = (t.text ?? "").filter { $0.isNumber }
            if d.count > 10 && (d.hasPrefix("7") || d.hasPrefix("8")) { d.removeFirst() }
            d = String(d.prefix(10))
            let f = PhoneDigitsField.format(d)
            if t.text != f { t.text = f }
            // курсор — всегда в конец
            let end = t.endOfDocument
            t.selectedTextRange = t.textRange(from: end, to: end)
            if parent.digits != d { parent.digits = d }
        }
    }
}
