import SwiftUI
import MapKit
import Charts
import UserNotifications

struct Panels:View {
    @ObservedObject var e:Engine
    let initial:Panel
    var voice=false
    @AppStorage("background") var background=false
    @AppStorage("screen") var screen=false
    @AppStorage("live") var live=true
    @AppStorage("mute") var mute=false
    @AppStorage("theme") var theme=0
    @AppStorage("style") var style=0
    @AppStorage("marks") var marks=true
    @AppStorage("tracks") var tracks=true
    @AppStorage("autozoom") var autozoom=true
    @AppStorage("infrastructure") var infrastructure=false
    @AppStorage("cars") var cars=3
    @State var large=false
    @State var remove=false
    @State var custom=5.0
    var body:some View {
        NavigationStack {
            Group {
                switch initial {
                case .search,.near,.favorites,.origin:SearchList(e:e,kind:initial,voice:voice && initial == .search)
                case .station:station
                case .plan:planner
                case .profile:settings
                case .layers:layers
                case .stops:stops
                case .history:history
                case .stats,.report:
                    if let t=initial == .report ? e.report:e.trip {Report(e:e,t:t)}
                case .alarm:alarm
                case .trains:Trains(e:e)
                }
            }.navigationTitle(initial.rawValue).navigationBarTitleDisplayMode(.inline).toolbar{
                ToolbarItem(placement:.confirmationAction){Button("Готово"){e.panel=nil}}
            }
        }.disabled(e.busy).overlay{if e.busy{ProgressView().padding().glass()}}
        .alert("ЖД Навигатор",isPresented:Binding(get:{e.error != nil},set:{if !$0{e.error=nil}})){Button("Понятно"){e.error=nil}}message:{Text(e.error ?? "")}
    }
    var station:some View {
        List {
            if let st=e.selected {
                Section {
                    Text(st.display).font(.title.bold())
                    Text(st.major ? "Станция":"Остановочный пункт")
                    if let p=e.raw {LabeledContent("По прямой",value:km(distanceM(p,st.point)))}
                    Text(String(format:"%.5f, %.5f",st.lat,st.lon)).font(.caption).textSelection(.enabled)
                    if !st.aliases.trimmingCharacters(in:.whitespaces).isEmpty {Text(st.aliases)}
                    Button(e.favorites.contains(st.id) ? "Убрать из избранного":"В избранное"){e.toggle(st)}
                    ShareLink(item:URL(string:"https://maps.apple.com/?ll=\(st.lat),\(st.lon)")!)
                }
                if !e.active || e.switching {
                    MainAction("Маршрут","point.topleft.down.to.point.bottomright.curvepath"){
                        e.dest=st
                        if e.origin==nil,let p=e.raw,let nearest=e.nearest(p),distanceM(p,nearest.point)<2000 {e.origin=nearest}
                        e.panel = .plan
                    }.listRowBackground(Color.clear)
                    Button("Отправиться отсюда"){e.origin=st;e.panel = .plan}
                }
            }
        }
    }
    var planner:some View {
        Form {
            Section {
                if let p=e.raw,let start=e.origin,distanceM(p,start.point)<1500 {
                    Text("Проверьте вокзал отправления. Рядом могут быть другие станции.").font(.caption).foregroundStyle(.orange)
                }
                Button{e.panel = .origin}label:{LabeledContent("Откуда",value:e.origin?.display ?? "Выбрать станцию")}
                HStack{
                    Button("Ближайшая"){if let p=e.raw {e.origin=e.nearest(p)}else{e.locate();e.panel = .origin}}
                    Spacer()
                    Button{let a=e.origin;e.origin=e.dest;e.dest=a}label:{Image(systemName:"arrow.up.arrow.down")}
                }.buttonStyle(.borderless)
                Button{e.panel = .search}label:{LabeledContent("Куда",value:e.dest?.display ?? "Выбрать станцию")}
            }footer:{Text("Исследовательский путь по рельсам. Он может отличаться от маршрута вашего поезда.")}
            MainAction("Построить маршрут"){e.plan()}.listRowBackground(Color.clear).disabled(e.origin==nil || e.dest==nil)
            if !e.active {Button("Без маршрута"){e.route=nil;e.start(false)}}
            if !e.active,let t=e.read(e.draft) {
                Button("Продолжить · "+t.title){
                    if t.stations.count==2 {e.origin=t.stations[0];e.dest=t.stations[1];e.plan(resume:t)}
                    else {e.route=nil;e.start(false,resume:t)}
                }
            }
        }
    }
    var settings:some View {
        Form {
            Section {
                Label("Пассажир",systemImage:"person.crop.circle.fill").font(.title.bold())
                LabeledContent("Всего пройдено",value:km(e.history.reduce(0){$0+$1.total}))
                Button("Избранные станции"){e.panel = .favorites}
                Button("Мои поездки"){e.panel = .history}
                Button("Карта и слои"){e.panel = .layers}
            }
            Section("Сопровождение"){
                Toggle("В фоне",isOn:$background).onChange(of:background){_,on in e.background(on);if on{e.locate()}}
                Toggle("Не выключать экран",isOn:$screen)
                Toggle("Live Activities",isOn:$live)
                Toggle("Без объявлений",isOn:$mute)
                Toggle("Автомасштаб",isOn:$autozoom)
                Stepper("Вагонов · \(cars)",value:$cars,in:0...6)
                Picker("Тема",selection:$theme){Text("Системная").tag(0);Text("Светлая").tag(1);Text("Тёмная").tag(2)}
            }
            Section("О приложении"){
                Text("Навигатор РЖД · независимый проект для пассажиров. Не связан с ОАО «РЖД». Не используйте для управления поездом или обеспечения безопасности движения.")
                Text("Пути и станции доступны локально. Базовая карта Apple требует сети. История хранится на этом устройстве.")
                Link("© OpenStreetMap contributors · ODbL",destination:URL(string:"https://www.openstreetmap.org/copyright")!)
                Button("Системные разрешения"){UIApplication.shared.open(URL(string:UIApplication.openSettingsURLString)!)}
            }
        }
    }
    var layers:some View {
        Form {
            Picker("Карта",selection:$style){Text("Схема").tag(0);Text("Спутник").tag(1);Text("Гибрид").tag(2)}.pickerStyle(.segmented)
            Toggle("Пути",isOn:$tracks)
            Toggle("Станции",isOn:$marks)
            Toggle("Инфраструктура",isOn:$infrastructure)
            if infrastructure {
                Label("Мосты",systemImage:"circle.fill").foregroundStyle(.orange)
                Label("Тоннели",systemImage:"circle.fill").foregroundStyle(.purple)
                Label("Электрификация",systemImage:"circle.fill").foregroundStyle(.teal)
            }
            Text("Приблизьте карту, чтобы увидеть пути. Показаны участки с доступными данными OSM.")
            LabeledContent("Станций в памяти",value:String(e.stations.count))
        }
    }
    var stops:some View {
        List {
            Toggle("Только станции без остановочных пунктов",isOn:$large)
            Text("Объекты у линии пути по OSM. Это не список остановок рейса.").font(.caption)
            ForEach((e.route?.stops ?? []).filter{!large || $0.station.major}){stop in
                Button{e.selected=stop.station;e.panel = .station}label:{
                    HStack{
                        Image(systemName:stop.m<e.m ? "checkmark.circle.fill":"circle.inset.filled").foregroundStyle(stop.m<e.m ? Color.green:(e.next?.id==stop.id ? Color.crimson:Color.secondary))
                        Text(stop.station.name).foregroundStyle(.primary)
                        Spacer()
                        Text(km(abs(stop.m-e.m))).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
    var history:some View {
        List {
            if e.history.isEmpty {ContentUnavailableView("Пока нет поездок",systemImage:"tram",description:Text("Здесь появятся завершённые записи GPS."))}
            else {
                LabeledContent("Пройдено",value:km(e.history.reduce(0){$0+$1.total}))
                ForEach(e.history){t in
                    NavigationLink{Report(e:e,t:t)}label:{
                        VStack(alignment:.leading){Text(t.title).bold();Text(t.start.formatted()+" · "+km(t.total)).font(.caption)}
                    }
                }.onDelete{index in
                    for i in index.sorted(by:>) {
                        do {try FileManager.default.removeItem(at:e.folder.appending(path:e.history[i].id.uuidString+".trip"));e.history.remove(at:i)}
                        catch {e.error="Не удалось удалить запись."}
                    }
                }
            }
        }
    }
    var alarm:some View {
        Form {
            Section("До конечной по текущей скорости"){
                ForEach([5,10,15,20,30,60],id:\.self){v in
                    Button("За \(v) мин"){arm(Double(v*60))}
                }
            }
            Section{
                Stepper("За \(Int(custom)) км",value:$custom,in:1...200)
                Button("По расстоянию"){arm(-custom*1000)}
                Button("Отключить",role:.destructive){e.alarm=0;e.center.removePendingNotificationRequests(withIdentifiers:["wake"]);e.panel=nil}
            }footer:{Text("Нужны свежие координаты. Включите фоновое сопровождение до поездки. Беззвучный режим, ограничения iOS и потеря GPS могут помешать сигналу.")}
        }
    }
    func arm(_ value:Double){
        e.center.requestAuthorization(options:[.alert,.sound]){ok,_ in DispatchQueue.main.async{
            if ok {e.alarm=value;e.panel=nil}else{e.error="Разрешите уведомления в системных настройках."}
        }}
    }
}

struct Report:View {
    @ObservedObject var e:Engine
    let t:Trip
    @State private var date:Date?
    @State private var file:URL?
    var body:some View {
        List {
            Text(t.title).font(.headline)
            if !t.track.isEmpty {
                Map {
                    MapPolyline(coordinates:t.track.map{$0.pos.p.coord}).stroke(.blue,lineWidth:4)
                    if let date,let point=t.track.min(by:{abs($0.time.timeIntervalSince(date))<abs($1.time.timeIntervalSince(date))}) {
                        Marker("Здесь",coordinate:point.pos.p.coord).tint(.red)
                    }
                }.frame(height:190).clipShape(RoundedRectangle(cornerRadius:20))
                Chart(t.track,id:\.time){p in
                    if let speed=p.speed {LineMark(x:.value("Время",p.time),y:.value("км/ч",speed*3.6)).foregroundStyle(Color.crimson)}
                }.frame(height:155).chartXSelection(value:$date)
            }
            LabeledContent("Расстояние по GPS",value:km(t.total))
            LabeledContent("Время",value:clock(t.seconds))
            LabeledContent("Максимум",value:"\(Int(t.peak*3.6)) км/ч")
            LabeledContent("Средняя",value:"\(Int(t.total*3.6/max(1,t.seconds))) км/ч")
            if e.active {
                if e.route==nil {
                    Button("Добавить станцию назначения"){
                        e.switching=true
                        e.origin=e.raw.flatMap{e.nearest($0)}
                        e.dest=nil;e.panel = .search
                    }
                }
                LabeledContent("Точность GPS",value:e.accuracy.map{km($0)} ?? "—")
                if let h=t.track.last?.height {LabeledContent("Высота",value:"\(Int(h)) м")}
            }else{
                HStack{Button("Создать GPX"){file=t.export(gpx:true)};Spacer();Button("Создать CSV"){file=t.export(gpx:false)}}.buttonStyle(.borderless)
                if let file {ShareLink(item:file)}
                if t.stations.count==2 {Button("Повторить маршрут"){e.origin=t.stations[0];e.dest=t.stations[1];e.plan()}}
            }
        }
    }
}
