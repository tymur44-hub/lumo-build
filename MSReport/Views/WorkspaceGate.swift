import SwiftUI

struct WorkspaceGate: View {
    private let account = WorkspaceAccount.shared
    @Environment(ProfileStore.self) private var legacy
    var body: some View {
        Group {
            if !account.restored {
                ProgressView().tint(Theme.gold)
            } else if account.mfaPending {
                WorkspaceMFA()
            } else if account.unlocked, let id=account.userID {
                if let record=account.record {
                    WorkspaceMain(record:record,id:id).id(id)
                } else {
                    WorkspaceSetup(legacy:legacy.profile,hasLegacy:legacy.onboarded)
                }
            } else {
                WorkspaceLogin()
            }
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
        .background(Theme.background)
        .task { await account.restore() }
    }
}

private struct WorkspaceMain: View {
    let record: WorkspaceRecord
    let id: String
    @State private var reports: ReportStore
    @State private var profile: ProfileStore
    @State private var flow = ImportFlow()
    @State private var tutorial = false
    @State private var appUnlocked = false
    @State private var showPrivacy = false
    @Environment(\.scenePhase) private var scenePhase
    private let account = WorkspaceAccount.shared

    init(record: WorkspaceRecord, id: String) {
        self.record = record
        self.id = id
        _reports = State(initialValue: ReportStore(accountID: id))
        _profile = State(initialValue: ProfileStore(accountProfile: record.profile))
    }

    private var privacyDecisionKey: String { "ms.ai.privacyDecision.v2." + id.lowercased() }

    var body: some View {
        Group {
            if appUnlocked {
                MainView()
            } else {
                MSAppLockView(accountID: id) { unlockApp() }
            }
        }
        .environment(reports).environment(profile).environment(flow)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                // Hide all business information immediately when app leaves foreground.
                appUnlocked = false
                tutorial = false
                showPrivacy = false
            }
        }
        .onChange(of: record.profile) { _, value in profile.profile = value }
        .fullScreenCover(isPresented: $tutorial) {
            WorkspaceTutorial(name: profile.profile.name,
                              industry: profile.profile.industry ?? "Другое") {
                UserDefaults.standard.set(true, forKey: "ms.tutorial." + id)
                tutorial = false
                Task { _ = await account.save(tutorial: true) }
                if !UserDefaults.standard.bool(forKey: privacyDecisionKey) { showPrivacy = true }
            }
        }
        .sheet(isPresented: $showPrivacy) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 17) {
                    Image(systemName: "sparkles").font(.largeTitle).foregroundStyle(Theme.gold)
                    Text("Анализ данных с MS AI").font(.title2.bold())
                    Text("MS AI может обрабатывать рассчитанные показатели из загруженных отчётов, необходимые названия товаров и групп и ваши вопросы на защищённом сервере. Сам файл целиком не передаётся.")
                        .font(.subheadline)
                    Text("Разрешение запрашивается однократно для этого аккаунта. Позже его можно изменить в разделе MS AI → Настройки анализа данных. При отказе локальные расчёты и отчёты останутся доступны.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("Разрешить MS AI") { decidePrivacy(true) }.buttonStyle(GoldButtonStyle())
                    Button("Продолжить без AI-анализа") { decidePrivacy(false) }.buttonStyle(GhostButtonStyle())
                    Spacer()
                }
                .padding(22)
                .navigationTitle("Конфиденциальность")
                .navigationBarTitleDisplayMode(.inline)
            }.interactiveDismissDisabled()
        }
    }

    private func unlockApp() {
        // Refresh local UI flags for the active account, not the previous user.
        if UserDefaults.standard.bool(forKey: privacyDecisionKey) {
            let enabled = MSAIClient.reportAnalysisAllowed(owner: id)
            UserDefaults.standard.set(enabled, forKey: MSAIClient.consentKey)
            UserDefaults.standard.set(enabled ? "allowed" : "denied", forKey: IntelligenceClient.privacyKey)
        }
        appUnlocked = true
        if !record.tutorialDone && !UserDefaults.standard.bool(forKey: "ms.tutorial." + id) {
            tutorial = true
        } else if !UserDefaults.standard.bool(forKey: privacyDecisionKey) {
            showPrivacy = true
        }
    }

    private func decidePrivacy(_ allowed: Bool) {
        MSAIClient.setReportAnalysisAllowed(allowed, owner: id)
        UserDefaults.standard.set(allowed, forKey: MSAIClient.consentKey)
        UserDefaults.standard.set(allowed ? "allowed" : "denied", forKey: IntelligenceClient.privacyKey)
        UserDefaults.standard.set(true, forKey: privacyDecisionKey)
        showPrivacy = false
    }
}

private struct WorkspaceLogin:View {
    private let account=WorkspaceAccount.shared
    @State private var mode=0
    @State private var email=""
    @State private var password=""
    @State private var confirm=""
    @State private var code=""
    @State private var message=""
    @State private var showPassword=false
    @State private var useOtherAccount=false
    var body:some View {
        ScrollView{
            VStack(alignment:.leading,spacing:18){
                HStack{Text("M.S").font(.title2.bold()).foregroundStyle(Theme.goldGradient);Spacer();Text("WORKSPACE").font(.caption.bold()).tracking(2).foregroundStyle(.secondary)}
                if mode==0 && account.hasSavedSession && !useOtherAccount {
                    returningAccount
                } else if mode==0 {
                    Image(systemName:"chart.line.uptrend.xyaxis").font(.system(size:76,weight:.light)).foregroundStyle(Theme.goldGradient).frame(maxWidth:.infinity).padding(.vertical,36).studioEntrance(0,style:.focus)
                    Text("Ваш бизнес.\nНовый уровень.").font(.system(size:40,weight:.bold,design:.rounded)).studioEntrance(1,style:.rise)
                    Text("Превращайте таблицы в решения. Настройте рабочее пространство и познакомьтесь с Intelligence.").foregroundStyle(.secondary)
                    Button("Создать аккаунт"){change(1)}.buttonStyle(GoldButtonStyle())
                    Button("Уже есть аккаунт? Войти"){change(2)}.buttonStyle(GhostButtonStyle())
                    if account.hasSavedSession { Button("Вернуться к сохранённому аккаунту") { useOtherAccount=false; change(0) }.buttonStyle(GhostButtonStyle()) }
                    Label("14 дней пробного доступа",systemImage:"gift").font(.caption).foregroundStyle(Theme.gold)
                } else {
                    Button{change(0)}label:{Label("Назад",systemImage:"chevron.left")}.foregroundStyle(Theme.gold)
                    Text(mode==1 ? "Создайте аккаунт":mode==2 ? "Войдите в M.S":mode==3 ? "Восстановление пароля":"Новый пароль").font(.largeTitle.bold()).studioEntrance(0,style:.focus)
                    TextField("Электронная почта",text:$email).textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
                    if mode==4 {TextField("Код из письма",text:$code).keyboardType(.numberPad).textContentType(.oneTimeCode).textFieldStyle(.roundedBorder)}
                    if mode != 3 {
                        HStack{
                            Group{
                                if showPassword{TextField("Пароль",text:$password)}else{SecureField("Пароль",text:$password)}
                            }.textContentType(mode==2 ? .password:.newPassword).textInputAutocapitalization(.never).autocorrectionDisabled()
                            Button{showPassword.toggle()}label:{Image(systemName:showPassword ? "eye.slash":"eye")}
                        }.padding(12).background(Theme.cardRaised,in:RoundedRectangle(cornerRadius:12))
                        if mode != 2 {
                            SecureField("Повторите пароль",text:$confirm).textContentType(.newPassword).textFieldStyle(.roundedBorder)
                            Text("Не менее 8 символов. Используйте уникальный пароль.").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button {
                        Task{
                            if mode==3 {
                                if await account.recover(email:email){change(4);message="Если адрес зарегистрирован, письмо отправлено. Введите код восстановления из письма."}
                            } else if mode==4 {
                                if await account.reset(email:email,code:code,password:password){change(2);message="Пароль изменён. Войдите заново."}
                            } else {
                                await account.authenticate(email:email,password:password,register:mode==1)
                                if account.requiresVerification {change(2);message="Подтвердите адрес по ссылке из письма, затем вернитесь сюда и войдите."}
                            }
                        }
                    } label:{
                        HStack{if account.busy{ProgressView().tint(.black)};Text(mode==1 ? "Создать аккаунт":mode==2 ? "Войти":mode==3 ? "Отправить письмо":"Сохранить пароль")}
                    }.buttonStyle(GoldButtonStyle()).disabled(account.busy || !email.contains("@") || (mode != 3 && password.count<8) || ((mode==1 || mode==4) && confirm != password) || (mode==4 && code.count<6))
                    if mode==2 {Button("Забыли пароль?"){change(3)}.buttonStyle(GhostButtonStyle())}
                    if mode==1 {Text("После регистрации подтвердите почту. Профиль организации хранится на сервере; исходные файлы отчётов остаются на устройстве.").font(.caption).foregroundStyle(.secondary)}
                }
                if !message.isEmpty{Text(message).font(.subheadline).foregroundStyle(Theme.gold)}
                if !account.error.isEmpty{Label(account.error,systemImage:"exclamationmark.circle").font(.subheadline).foregroundStyle(Theme.danger)}
            }.padding(24)
        }
    }
    private var returningAccount: some View {
        VStack(alignment:.leading,spacing:18) {
            Image(systemName:"person.crop.circle.badge.checkmark").font(.system(size:76,weight:.light)).foregroundStyle(Theme.goldGradient).frame(maxWidth:.infinity).padding(.vertical,24)
            Text("С возвращением!").font(.system(size:36,weight:.bold,design:.rounded))
            Text(account.savedEmail).font(.subheadline).foregroundStyle(Theme.gold).textSelection(.enabled)
            Text(account.faceIDEnabled ? "Введите пароль или войдите с Face ID." : "Введите пароль, чтобы продолжить.").foregroundStyle(.secondary)
            HStack {
                Group { if showPassword { TextField("Пароль",text:$password) } else { SecureField("Пароль",text:$password) } }
                    .textContentType(.password).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button { showPassword.toggle() } label: { Image(systemName:showPassword ? "eye.slash":"eye") }
            }.padding(14).background(Theme.cardRaised,in:RoundedRectangle(cornerRadius:14))
            Button { Task { await account.authenticate(email:account.savedEmail,password:password,register:false); password="" } } label: {
                HStack { if account.busy { ProgressView().tint(.black) }; Text("Войти") }
            }.buttonStyle(GoldButtonStyle()).disabled(account.busy || password.count<8)
            if account.faceIDEnabled {
                Button { Task { await account.unlock() } } label: { Label("Войти с Face ID",systemImage:"faceid") }.buttonStyle(GhostButtonStyle()).disabled(account.busy)
            }
            Button("Забыли пароль?"){email=account.savedEmail;change(3)}.buttonStyle(GhostButtonStyle()).disabled(account.busy)
            Button("Войти в другой аккаунт"){useOtherAccount=true;email="";change(2)}.font(.footnote).foregroundStyle(Theme.gold).disabled(account.busy)
        }.studioEntrance(0,style:.focus)
    }
    private func change(_ next:Int){
        password="";confirm="";code="";message="";account.error=""
        withAnimation(.easeInOut(duration:0.25)){mode=next}
    }
}

private struct WorkspaceSetup:View {
    private let account=WorkspaceAccount.shared
    let legacy:UserProfile
    let hasLegacy:Bool
    @State private var draft=UserProfile()
    @State private var page=0
    @State private var claim=false
    private let roles=["Владелец бизнеса","Руководитель","Управляющий","Аналитик","Другое"]
    private let industries=["Кофейня","Ресторан или кафе","Магазин","Сфера услуг","Производство","Интернет-магазин","Другое"]
    private let goals=["Увеличить прибыль","Сократить расходы","Контролировать сотрудников","Анализировать продажи","Открывать новые точки","Автоматизировать отчётность"]
    var body:some View {
        ScrollView{
            VStack(alignment:.leading,spacing:18){
                HStack{Button{if page>0{move(-1)}else{account.signOut()}}label:{Image(systemName:"chevron.left")};Spacer();Text("M.S").foregroundStyle(Theme.gold);Spacer();Text("\(page+1) из 4").font(.caption)}
                HStack(spacing:4){ForEach(0..<4){i in Capsule().fill(i<=page ? Theme.gold:Theme.stroke).frame(height:4)}}
                Group{
                    switch page{
                    case 0:
                        header("person.crop.circle","Давайте познакомимся","Как к вам обращаться?")
                        TextField("Имя и фамилия",text:$draft.name).textContentType(.name).textFieldStyle(.roundedBorder)
                        options(roles,selected:draft.role ?? ""){draft.role=$0}
                    case 1:
                        header("building.2","Ваш бизнес","Укажите название и сферу деятельности.")
                        TextField("Название организации",text:$draft.shopName).textContentType(.organizationName).textFieldStyle(.roundedBorder)
                        options(industries,selected:draft.industry ?? ""){draft.industry=$0}
                    case 2:
                        header("mappin.and.ellipse","Где вы работаете?","Основное расположение и количество точек.")
                        TextField("Страна",text:Binding(get:{draft.country ?? ""},set:{draft.country=$0})).textFieldStyle(.roundedBorder)
                        TextField("Город (необязательно)",text:$draft.city).textFieldStyle(.roundedBorder)
                        Stepper(draft.points==0 ? "Только онлайн":"Количество точек: \(draft.points)",value:$draft.points,in:0...100000)
                        TextField("Количество точек",value:$draft.points,format:.number).keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                    default:
                        header("target","Ваши цели","Что вы хотите улучшить в первую очередь?")
                        ForEach(goals,id:\.self){goal in
                            let active=draft.goals?.contains(goal)==true
                            Button{var selected=draft.goals ?? [];if active{selected.removeAll{$0==goal}}else{selected.append(goal)};draft.goals=selected}label:{
                                HStack{Image(systemName:active ? "checkmark.circle.fill":"circle").foregroundStyle(Theme.gold);Text(goal);Spacer()}.padding(12).background(Theme.card,in:RoundedRectangle(cornerRadius:12))
                            }.buttonStyle(.plain)
                        }
                        if hasLegacy {
                            Toggle("Перенести отчёты, 3D-проект и существующий тариф с этого iPhone",isOn:$claim).tint(Theme.gold)
                            Text("Перенос локальных файлов разрешается одному аккаунту. Существующая подписка сохраняется, если ещё не привязана.").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }.id(page).studioEntrance(0,style:.slide)
                Button{
                    if page<3{move(1)}else{
                        Task{
                            _ = await account.setup(draft,claim:claim)
                        }
                    }
                }label:{HStack{if account.busy{ProgressView().tint(.black)};Text(page==3 ? "Создать рабочее пространство":"Продолжить");Image(systemName:"arrow.right")}}.buttonStyle(GoldButtonStyle()).disabled(account.busy || !valid)
                if !account.error.isEmpty{Text(account.error).foregroundStyle(Theme.danger).font(.footnote)}
            }.padding(24)
        }.onAppear{
            if hasLegacy {
                draft.name=legacy.name;draft.shopName=legacy.shopName;draft.city=legacy.city;draft.points=legacy.points;draft.monthlyGoal=legacy.monthlyGoal
            }
        }
    }
    private var valid:Bool {
        switch page {
        case 0:return !draft.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && draft.name.count<=100
        case 1:return !draft.shopName.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && draft.shopName.count<=160
        case 2:return !(draft.country ?? "").trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && (0...100000).contains(draft.points)
        default:return true
        }
    }
    private func move(_ by:Int){withAnimation(.easeInOut(duration:0.25)){page+=by}}
    private func header(_ icon:String,_ title:String,_ detail:String)->some View {
        VStack(alignment:.leading,spacing:10){Image(systemName:icon).font(.system(size:44)).foregroundStyle(Theme.gold);Text(title).font(.largeTitle.bold());Text(detail).foregroundStyle(.secondary)}
    }
    private func options(_ values:[String],selected:String,choose:@escaping(String)->Void)->some View{
        VStack(spacing:8){ForEach(values,id:\.self){value in Button{choose(value)}label:{HStack{Text(value);Spacer();Image(systemName:selected==value ? "checkmark.circle.fill":"circle").foregroundStyle(Theme.gold)}.padding(14).background(Theme.card,in:RoundedRectangle(cornerRadius:14))}.buttonStyle(.plain)}}
    }
}


private struct WorkspaceMFA: View {
    private let account = WorkspaceAccount.shared
    @State private var code = ""
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:20) {
                Image(systemName:"lock.shield").font(.system(size:48)).foregroundStyle(Theme.gold)
                Text("Двухфакторная защита").font(.largeTitle.bold())
                if account.factorID == nil {
                    Text("Настройте приложение-аутентификатор для защиты аккаунта.")
                    Button("Настроить 2FA") { Task { await account.enrollMFA() } }.buttonStyle(GoldButtonStyle()).disabled(account.busy)
                } else {
                    if let secret=account.mfaSecret {
                        Text("Добавьте вручную аккаунт M.S Report в аутентификаторе (TOTP, 6 цифр, 30 секунд). Сохраните ключ в безопасном месте, не передавайте его другим.")
                        Text(secret).font(.system(.body,design:.monospaced)).textSelection(.enabled).privacySensitive()
                    }
                    Text("Введите текущий шестизначный код.")
                    TextField("000000",text:$code).keyboardType(.numberPad).textContentType(.oneTimeCode).textFieldStyle(.roundedBorder)
                    Button("Подтвердить") { Task { await account.verifyMFA(code); code="" } }.buttonStyle(GoldButtonStyle()).disabled(account.busy || code.range(of:"^[0-9]{6}$",options:.regularExpression)==nil)
                }
                if account.busy { ProgressView() }
                if !account.error.isEmpty { Text(account.error).foregroundStyle(Theme.danger) }
                Button("Выйти") { account.signOut() }.buttonStyle(GhostButtonStyle()).disabled(account.busy)
            }.padding(24)
        }
    }
}
