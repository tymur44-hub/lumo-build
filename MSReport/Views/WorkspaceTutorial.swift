import SwiftUI
import Charts

/// Tutorial exercises use an isolated, locally computed sample, never the user's real report history.
struct WorkspaceTutorial: View {
    let name:String
    let industry:String
    let finish:()->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage(StudioNarrator.enabledKey) private var aloud=true
    @State private var page=0
    @State private var sample:SalesReport?
    @State private var loading=false
    @State private var issue=""
    @State private var opened=false
    @State private var selectedMonth:Int?
    @State private var asked=false
    @State private var added=false
    @State private var progress=0.0
    @State private var resumed=false
    private let account=WorkspaceAccount.shared
    private let narrator=StudioNarrator.shared
    private var key:String {"ms.lesson."+String(account.userID ?? "local")}
    private var product:String{
        switch industry {
        case "Кофейня":return "Капучино"
        case "Ресторан или кафе":return "Обед"
        case "Сфера услуг":return "Консультация"
        case "Производство":return "Изделие"
        default:return "Товар"
        }
    }
    private var months:[(String,Double)]{
        guard let sample else{return []}
        var totals:[Date:Double]=[:]
        let cal=Calendar(identifier:.gregorian)
        for day in sample.daily{
            if let month=cal.dateInterval(of:.month,for:day.date)?.start{totals[month,default:0]+=day.revenue}
        }
        return totals.keys.sorted().map{($0.formatted(.dateTime.month(.abbreviated).locale(Locale(identifier:"ru_RU"))),totals[$0] ?? 0)}
    }
    private var best:(String,Double)?{months.max{$0.1<$1.1}}
    var body:some View {
        VStack(spacing:0){
            HStack{
                Text("M.S").font(.title2.bold()).foregroundStyle(Theme.goldGradient)
                Spacer()
                Button{aloud.toggle();if aloud{narrate()}}label:{Image(systemName:aloud ? "speaker.wave.2.fill":"speaker.slash.fill").foregroundStyle(Theme.gold).frame(width:44,height:44)}
                Button("Пропустить"){complete()}.font(.subheadline).foregroundStyle(.secondary)
            }.padding(.horizontal,22)
            HStack(spacing:5){ForEach(0..<6){i in Capsule().fill(i<=page ? Theme.gold:Theme.stroke).frame(height:4)}}
                .padding(.horizontal,24)
            ScrollView{
                VStack(alignment:.leading,spacing:17){
                    Text("Знакомство с приложением · \(page+1) из 6").font(.caption).foregroundStyle(.secondary)
                    Group{
                        switch page{
                        case 0:
                            ZStack{
                                ForEach(0..<3){i in Circle().stroke(Theme.gold.opacity(0.13),lineWidth:1).frame(width:CGFloat(110+i*34),height:CGFloat(110+i*34))}
                                Circle().fill(Theme.goldGradient).frame(width:94,height:94)
                                Text("M.S").font(.system(size:31,weight:.heavy,design:.rounded)).foregroundStyle(.black)
                            }.frame(maxWidth:.infinity,minHeight:205).studioEntrance(0,style:.focus)
                            header("Добро пожаловать, \(name)!","Я Intelligence, ваш бизнес-аналитик. За несколько коротких шагов покажу, как пользоваться приложением.")
                            Label("Учебные данные не попадут в историю",systemImage:"lock.shield").font(.caption).foregroundStyle(Theme.gold)
                        case 1:
                            header("Загрузите учебный файл","Попробуйте настоящий разбор учебной таблицы. Исходные данные примера вымышлены.")
                            VStack(spacing:12){
                                Image(systemName:sample == nil ? "doc.text.fill":"checkmark.seal.fill").font(.system(size:54)).foregroundStyle(Theme.gold)
                                Text("Учебные продажи.csv").font(.headline)
                                if loading {ProgressView().tint(Theme.gold)}
                                if let sample{Label("Обработано \(sample.parsedRows ?? sample.checks) строк",systemImage:"checkmark.circle.fill").foregroundStyle(Theme.success)}
                                else{Button("Загрузить учебный файл"){loadSample()}.buttonStyle(GoldButtonStyle()).disabled(loading)}
                            }.frame(maxWidth:.infinity).card().studioEntrance(1,style:.focus)
                        case 2:
                            header("Главное в отчёте","Откройте карточку, затем коснитесь одного месяца, чтобы изучить его выручку.")
                            if let sample{
                                Button{withAnimation(reduced ? nil:Theme.spring){opened=true;progress=1}}label:{
                                    VStack(alignment:.leading,spacing:9){
                                        Label("Главное за период",systemImage:"chart.bar.xaxis").foregroundStyle(Theme.gold)
                                        Text(Fmt.rub(sample.revenue)).font(.largeTitle.bold()).foregroundStyle(Theme.gold)
                                        Label("Открыть подробности",systemImage:"chevron.right").font(.caption)
                                    }.frame(maxWidth:.infinity,alignment:.leading).card(radius:22)
                                }.buttonStyle(PressableStyle())
                                if opened {
                                    VStack(alignment:.leading,spacing:12){
                                        Text("Динамика продаж").font(.headline)
                                        Chart(Array(months.enumerated()),id:\.offset){entry in
                                            BarMark(x:.value("Месяц",entry.element.0),y:.value("Выручка",entry.element.1*(reduced ? 1:progress)))
                                                .foregroundStyle(selectedMonth==entry.offset ? Theme.goldLight:Theme.gold).cornerRadius(5)
                                        }.chartYScale(domain:StudioChartDomain.range(months.map{$0.1})).frame(height:170)
                                        LazyVGrid(columns:[GridItem(.adaptive(minimum:68))],spacing:7){
                                            ForEach(Array(months.enumerated()),id:\.offset){entry in
                                                Button{withAnimation(reduced ? nil:.easeInOut(duration:0.22)){selectedMonth=entry.offset}}label:{Text(entry.element.0).font(.caption.bold()).frame(maxWidth:.infinity).padding(10).background(selectedMonth==entry.offset ? Theme.gold.opacity(0.24):Theme.cardRaised,in:RoundedRectangle(cornerRadius:10))}
                                            }
                                        }
                                        if let i=selectedMonth,months.indices.contains(i){Text(Fmt.rub(months[i].1)).font(.title2.bold()).foregroundStyle(Theme.gold).contentTransition(.numericText())}
                                    }.card(radius:22).studioEntrance(1,style:.rise)
                                }
                            }else{Button("Подготовить учебный файл"){loadSample()}.buttonStyle(GoldButtonStyle()).disabled(loading)}
                        case 3:
                            header("Спросите Intelligence","Здесь можно задавать вопросы текстом и голосом. Попробуем вопрос на учебных данных.")
                            Image(systemName:"waveform.circle.fill").font(.system(size:75,weight:.light)).foregroundStyle(Theme.goldGradient).frame(maxWidth:.infinity).studioEntrance(0,style:.focus)
                            Button {
                                if sample==nil{loadSample();return}
                                asked=true
                                if let best{narrator.speak("В учебном отчёте максимальная выручка в месяце \(best.0). Сумма: \(Fmt.rub(best.1)).")}
                            }label:{Label("Когда выручка была максимальной?",systemImage:"arrow.up.circle.fill").frame(maxWidth:.infinity)}.buttonStyle(GoldButtonStyle())
                            if asked,let best{
                                VStack(alignment:.leading,spacing:8){
                                    Label("Intelligence · учебный пример",systemImage:"sparkles").foregroundStyle(Theme.gold)
                                    Text(best.0).font(.headline)
                                    Text(Fmt.rub(best.1)).font(.largeTitle.bold()).foregroundStyle(Theme.gold)
                                    Text("Вывод рассчитан по учебной таблице. В реальном отчёте используйте сравнение сопоставимых периодов.").font(.caption).foregroundStyle(.secondary)
                                }.card().studioEntrance(1,style:.focus)
                            }
                        case 4:
                            header("Постройте свой бизнес в 3D","Добавляйте предметы, настраивайте размеры и создавайте рабочие зоны.")
                            TutorialRoom(added:added).frame(height:220).card()
                            Button{withAnimation(reduced ? nil:Theme.spring){added=true};Haptics.soft()}label:{Label(added ? "Стол добавлен":"Добавить стол",systemImage:added ? "checkmark":"plus.circle.fill")}.buttonStyle(GoldButtonStyle()).disabled(added)
                            Text("Это учебная планировка. Настоящий редактор доступен во вкладке «Бизнес».").font(.caption).foregroundStyle(.secondary)
                        default:
                            header("Ваш кабинет","Профиль организации, тариф, обучение и настройки безопасности находятся в разделе «Кабинет».")
                            VStack(alignment:.leading,spacing:10){
                                Label("Пробный доступ",systemImage:"gift").font(.headline).foregroundStyle(Theme.gold)
                                Text("14 дней").font(.largeTitle.bold())
                                Text("Базовый анализ и 3D-проект. Расширенные функции зависят от тарифа. Автосписаний нет.").font(.subheadline).foregroundStyle(.secondary)
                            }.card().studioEntrance(1,style:.focus)
                        }
                    }.id(page).studioEntrance(0,style:.slide)
                    if !issue.isEmpty{Text(issue).foregroundStyle(Theme.danger).font(.caption)}
                }.padding(24)
            }
            HStack(spacing:12){
                if page>0{Button("Назад"){move(-1)}.buttonStyle(GhostButtonStyle())}
                Button(page==0 ? "Начать обучение":page==5 ? "Начать пользоваться":"Продолжить"){if page==5{complete()}else{move(1)}}.buttonStyle(GoldButtonStyle()).disabled(!canAdvance)
            }.padding(20)
        }.background(Theme.background).preferredColorScheme(.dark)
            .task {
                if !resumed {
                    resumed=true
                    // Re-open the last completed exercise without requiring real files.
                    let saved=UserDefaults.standard.integer(forKey:key)
                    if saved>0 {page=min(5,saved);if page>=2{loadSample()}}
                    narrate()
                }
            }
            .onChange(of:aloud){_,enabled in if !enabled{narrator.stop()}}
            .onDisappear{narrator.stop()}
    }
    private var canAdvance:Bool{
        switch page{case 1:return sample != nil;case 2:return opened && selectedMonth != nil;case 3:return asked;case 4:return added;default:return true}
    }
    private func header(_ title:String,_ detail:String)->some View {
        VStack(alignment:.leading,spacing:8){Text(title).font(.largeTitle.bold());Text(detail).foregroundStyle(.secondary)}
    }
    private func move(_ step:Int){
        narrator.stop(immediate:true)
        withAnimation(reduced ? nil:.easeInOut(duration:0.25)){page=max(0,min(5,page+step))}
        UserDefaults.standard.set(page,forKey:key)
        narrate()
    }
    private func complete(){narrator.stop();UserDefaults.standard.removeObject(forKey:key);finish()}
    private func narrate(){
        let scripts=["Здравствуйте, \(name)! Я ваш бизнес-аналитик. Давайте познакомимся с приложением.","Загрузите учебный файл. Приложение рассчитает показатели на примере.","Откройте карточку отчёта. Выберите месяц, чтобы увидеть его выручку.","Спросите Интеллидженс, в каком месяце выручка была максимальной.","Добавьте стол в учебную планировку. Настоящий редактор находится в разделе Бизнес.","В кабинете можно управлять организацией, настройками и тарифом. Спасибо!"]
        if aloud{narrator.speak(scripts[page])}
    }
    private func loadSample(){
        guard !loading else{return}
        loading=true;issue=""
        let item=product
        Task{
            do {
                let report=try await Task.detached(priority:.userInitiated){
                    let url=FileManager.default.temporaryDirectory.appendingPathComponent("ms-lesson-"+UUID().uuidString+".csv")
                    defer{try? FileManager.default.removeItem(at:url)}
                    var rows=["Дата;Товар;Кол-во;Цена;Сумма"]
                    for month in 1...6{
                        for day in [3,12,24]{
                            let count=month*4+day
                            let price=550+month*25
                            rows.append(String(format:"2026-%02d-%02d;%@;%d;%d;%d",month,day,item,count,price,count*price))
                        }
                    }
                    try rows.joined(separator:"\n").write(to:url,atomically:true,encoding:.utf8)
                    let table=try FileLoader.load(url:url)
                    let mapping=ColumnDetector.detect(headers:table.headers)
                    var result=try ReportBuilder.makeReport(table:table,mapping:mapping,fileName:"Учебные продажи.csv")
                    result.isDemo=true
                    return result
                }.value
                sample=report
            }catch{issue="Не удалось обработать учебную таблицу. Попробуйте ещё раз."}
            loading=false
        }
    }
}

/// Isometric training illustration; no real project is modified.
private struct TutorialRoom:View{
    let added:Bool
    var body:some View{
        GeometryReader{geo in
            let w=geo.size.width,h=geo.size.height
            ZStack{
                Path{p in p.move(to:CGPoint(x:w*0.08,y:h*0.46));p.addLine(to:CGPoint(x:w*0.5,y:h*0.16));p.addLine(to:CGPoint(x:w*0.92,y:h*0.46));p.addLine(to:CGPoint(x:w*0.5,y:h*0.9));p.closeSubpath()}.fill(Theme.gold.opacity(0.16))
                Path{p in p.move(to:CGPoint(x:w*0.08,y:h*0.46));p.addLine(to:CGPoint(x:w*0.5,y:h*0.16));p.addLine(to:CGPoint(x:w*0.92,y:h*0.46));p.addLine(to:CGPoint(x:w*0.5,y:h*0.9));p.closeSubpath()}.stroke(Theme.gold.opacity(0.5),lineWidth:1)
                Image(systemName:"square.stack.3d.up").font(.system(size:42)).foregroundStyle(Theme.gold).position(x:w*0.36,y:h*0.42)
                if added{Image(systemName:"table.furniture.fill").font(.system(size:50)).foregroundStyle(Theme.goldLight).position(x:w*0.61,y:h*0.57).transition(.scale.combined(with:.opacity))}
            }
        }
    }
}
