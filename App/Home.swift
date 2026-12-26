import SwiftUI
import UserNotifications

extension Color {static let crimson=Color(red:0.886,green:0.102,blue:0.102)}
extension View {
    @ViewBuilder func glass(_ radius:CGFloat=26)->some View {
        if UIAccessibility.isReduceTransparencyEnabled {
            background(Color(uiColor:.secondarySystemBackground),in:RoundedRectangle(cornerRadius:radius))
        }else{
            #if compiler(>=6.2)
            if #available(iOS 26.0,*) {
                glassEffect(.regular,in:RoundedRectangle(cornerRadius:radius))
            }else{frost(radius)}
            #else
            frost(radius)
            #endif
        }
    }
    func frost(_ radius:CGFloat)->some View {
        background(.regularMaterial,in:RoundedRectangle(cornerRadius:radius))
        .overlay(RoundedRectangle(cornerRadius:radius).stroke(.white.opacity(0.35),lineWidth:0.7))
        .shadow(color:.black.opacity(0.12),radius:12,y:5)
    }
}
struct Push:ButtonStyle {
    func makeBody(configuration:Configuration)->some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.94:1).animation(.spring(duration:0.2),value:configuration.isPressed)
    }
}
struct MainAction:View {
    let title:String,icon:String,action:()->Void
    init(_ title:String,_ icon:String="arrow.right",action:@escaping()->Void){self.title=title;self.icon=icon;self.action=action}
    var body:some View {
        Button(action:action){Label(title,systemImage:icon).font(.headline).frame(maxWidth:.infinity,minHeight:55).background(Color.crimson.gradient,in:RoundedRectangle(cornerRadius:20)).foregroundStyle(.white)}.buttonStyle(Push())
    }
}
@main struct RailApp:App {
    @StateObject var engine=Engine()
    @AppStorage("theme") var theme=0
    var body:some Scene {
        WindowGroup {
            Home(e:engine).tint(.crimson).preferredColorScheme(theme==0 ? nil:(theme==1 ? .light:.dark))
        }
    }
}
struct Home:View {
    @ObservedObject var e:Engine
    @State var splash=true
    @State var confirm=false
    @State var voice=false
    @AppStorage("introduced") var introduced=false
    @AppStorage("mute") var mute=false
    @Environment(\.verticalSizeClass) var height
    @Environment(\.accessibilityReduceMotion) var reduce
    @Namespace var tabs
    let nav:[(String,String,Panel?)]=[("Карта","location.fill",nil),("Маршруты","point.topleft.down.to.point.bottomright.curvepath",.plan),("Поезда","tram.fill",.trains),("Поездки","clock.arrow.circlepath",.history),("Профиль","person.fill",.profile)]
    var body:some View {
        ZStack {
            RailMap(e:e).ignoresSafeArea()
            VStack(spacing:10){
                if e.active {topTrip}else{
                    HStack {
                        round("person.fill","Профиль"){e.panel = .profile}
                        Spacer()
                        if e.offline || e.stations.isEmpty {
                            Text(e.offline ? "Офлайн":"Загрузка путей…").font(.caption.bold()).padding(10).glass()
                        }
                        Spacer()
                        round("square.3.layers.3d","Слои"){e.panel = .layers}
                    }
                }
                HStack(alignment:.top){
                    if e.active {meter}
                    Spacer()
                    controls
                }.frame(maxHeight:.infinity,alignment:e.active ? .top:.center)
                if e.active {bottomTrip}
                else if let r=e.route {preview(r)}
                else {dock}
            }.padding(.horizontal,14).padding(.vertical,6)
            if e.busy {ProgressView("Ищем путь по рельсам").padding(24).glass()}
            if !introduced {Welcome{introduced=true;e.locate()}}
            if splash {
                ZStack {
                    Color(uiColor:.systemBackground).ignoresSafeArea()
                    VStack(spacing:20){
                        Image("logo.jpg").resizable().frame(width:108,height:108).clipShape(RoundedRectangle(cornerRadius:25)).shadow(color:.red.opacity(0.25),radius:22,y:12)
                        Text("Навигатор РЖД").font(.title.bold())
                    }.transition(.scale)
                }.transition(.opacity.combined(with:.scale(scale:reduce ? 1:0.94)))
            }
        }
        .task{try? await Task.sleep(for:.seconds(1.3));withAnimation(.easeOut(duration:0.35)){splash=false}}
        .animation(reduce ? nil:.spring(duration:0.42),value:e.active)
        .sensoryFeedback(.selection,trigger:e.panel)
        .sheet(item:$e.panel,onDismiss:{voice=false}){ panel in
            Panels(e:e,initial:panel,voice:voice)
                .presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
                .presentationCornerRadius(30)
        }
        .confirmationDialog("Завершить поездку?",isPresented:$confirm,titleVisibility:.visible){
            Button("Завершить",role:.destructive){e.finish()}
            Button("Продолжить поездку",role:.cancel){}
        }
        .alert("Скоро ваша станция",isPresented:$e.wake){
            Button("Я проснулся"){}
            Button("Через 5 минут"){e.notify(300)}
            Button("Открыть маршрут"){e.panel=nil}
        }message:{Text(e.dest?.name ?? "Проверьте маршрут")}
        .alert("ЖД Навигатор",isPresented:Binding(get:{e.error != nil && e.panel==nil},set:{if !$0 {e.error=nil}})){Button("Понятно"){e.error=nil}}message:{Text(e.error ?? "")}
    }
    func round(_ icon:String,_ title:String,_ action:@escaping()->Void)->some View {
        Button(action:action){Image(systemName:icon).font(.system(size:20,weight:.semibold)).frame(width:46,height:46).glass()}.accessibilityLabel(title).buttonStyle(Push()).foregroundStyle(.primary)
    }
    var controls:some View {
        VStack(spacing:8){
            if height != .compact {
                VStack(spacing:0){
                    Button{zoom(0.6)}label:{Image(systemName:"plus").frame(width:46,height:45)}
                    Divider().frame(width:28)
                    Button{zoom(1.65)}label:{Image(systemName:"minus").frame(width:46,height:45)}
                }.font(.headline).glass()
            }
            Button{e.pitch.toggle();e.overview=false;e.camera+=1}label:{Text(e.pitch ? "2D":"3D").font(.headline).frame(width:46,height:46).glass()}
            round(e.follow ? "location.fill":"location","К поезду"){
                e.overview=false;e.follow=true;e.zoom=1;e.camera+=1
                if !e.demo {e.locate()}
            }
            if e.active && height != .compact {round(mute ? "speaker.slash.fill":"speaker.wave.2.fill","Звук"){mute.toggle()}}
        }.foregroundStyle(.primary).buttonStyle(Push())
    }
    func zoom(_ by:Double){e.overview=false;e.zoom=max(0.03,min(50,e.zoom*by));e.camera+=1}
    var dock:some View {
        VStack(spacing:10){
            if height != .compact {
                ScrollView(.horizontal,showsIndicators:false){
                    HStack{
                        chip("Начать поездку","play.fill"){e.start(false)}
                        chip("Рядом","location.circle.fill"){e.panel = .near}
                        chip("Избранное","star.fill"){e.panel = .favorites}
                        chip("Найти поезд","tram.fill"){e.panel = .trains}
                        chip("История","clock"){e.panel = .history}
                    }.padding(.horizontal,2).padding(.vertical,4)
                }.scrollClipDisabled()
            }
            HStack {
                Button{e.panel = .search}label:{
                    HStack(spacing:12){Image(systemName:"magnifyingglass").foregroundStyle(Color.crimson);Text("Куда поедем?").font(.headline);Spacer()}.contentShape(Rectangle())
                }
                Button{voice=true;e.panel = .search}label:{Image(systemName:"mic.fill").frame(width:44,height:44)}.accessibilityLabel("Голосовой поиск")
            }.font(.title3).padding(.leading,19).padding(.trailing,6).frame(height:58).glass(29)
            HStack(spacing:0){
                ForEach(nav.indices,id:\.self){i in
                    let item=nav[i]
                    Button{withAnimation(.spring(duration:0.3)){e.panel=item.2}}label:{
                        VStack(spacing:4){Image(systemName:item.1).font(.system(size:19,weight:.medium));Text(item.0).font(.system(size:10,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.7)}
                            .frame(maxWidth:.infinity,minHeight:52)
                            .foregroundStyle(e.panel==item.2 ? Color.crimson:Color.primary)
                            .background{if e.panel==item.2 {Capsule().fill(Color.crimson.opacity(0.12)).matchedGeometryEffect(id:"tab",in:tabs)}}
                    }
                }
            }.padding(5).glass(34)
            credit
        }.foregroundStyle(.primary).buttonStyle(Push()).frame(maxWidth:540)
    }
    var credit:some View {
        Link("© OpenStreetMap contributors · ODbL",destination:URL(string:"https://www.openstreetmap.org/copyright")!).font(.caption2).padding(.horizontal,8).padding(.vertical,2).background(.regularMaterial,in:Capsule()).foregroundStyle(.primary)
    }
    func chip(_ title:String,_ icon:String,_ f:@escaping()->Void)->some View {
        Button(action:f){HStack(spacing:6){Image(systemName:icon).foregroundStyle(Color.crimson);Text(title)}.font(.subheadline.bold()).padding(.horizontal,14).frame(height:40).glass(20)}
    }
    func preview(_ r:Route)->some View {
        VStack(spacing:10){
            HStack {
                VStack(alignment:.leading){Text(r.title).font(.headline).lineLimit(2);Text(km(r.length)+" · Исследовательский путь").font(.caption).foregroundStyle(.secondary)}
                Spacer()
                Button{e.route=nil;e.overview=false}label:{Image(systemName:"xmark.circle.fill").font(.title2)}
            }
            if height != .compact {Text("По путям OSM. Рейс и остановки не подтверждены.").font(.caption)}
            HStack{Button("Станции"){e.panel = .stops};Spacer();Button("Демонстрация"){e.start(true)}}
            MainAction("Поехали","location.fill"){e.start(false)}
            credit
        }.padding(16).glass().frame(maxWidth:510)
    }
    var meter:some View {
        Button{e.panel = .stats}label:{
            ZStack{
                Circle().stroke(.secondary.opacity(0.18),lineWidth:4)
                Circle().trim(from:0,to:min(1,(e.speed ?? 0)/90)).stroke(Color.crimson,style:StrokeStyle(lineWidth:4,lineCap:.round)).rotationEffect(.degrees(-90))
                VStack(spacing:0){Text(e.velocity).font(.system(size:35,weight:.bold,design:.rounded)).contentTransition(.numericText());Text("км/ч").font(.caption)}
            }.frame(width:86,height:86).padding(6).glass(50)
        }.foregroundStyle(.primary)
    }
    var topTrip:some View {
        VStack(alignment:.leading,spacing:4){
            HStack{
                Text(e.demo ? "Демонстрация · "+(e.status=="У цели" ? "У цели":"OSM"):e.status).font(.caption.bold()).foregroundStyle(Color.crimson)
                Spacer()
                if e.demo {
                    Menu("\(Int(e.rate))×"){ForEach([1,2,5,10,50,100],id:\.self){n in Button("\(n)×"){e.rate=Double(n)}}}
                }else if e.offline {Text("Офлайн").font(.caption)}
            }
            if let stop=e.next {
                HStack {
                    Text(stop.station.name).font(.title2.bold()).lineLimit(1)
                    Spacer()
                    Text(e.matched==nil ? "—":km(stop.m-e.m)).font(.headline)
                }
                Text(e.demo ? "Симуляция движения" : "Станция на пути · остановка не подтверждена").font(.caption).foregroundStyle(.secondary)
            }else{Text(km(e.trip?.total ?? 0)+" · "+clock(e.trip?.seconds ?? 0)).font(.headline)}
        }.padding(16).glass().frame(maxWidth:520)
    }
    var bottomTrip:some View {
        VStack(spacing:10){
            if !e.follow {chip("Вернуться к поезду","location.fill"){e.overview=false;e.follow=true;e.camera+=1}}
            VStack(spacing:12){
                if let r=e.route {
                    if height != .compact {
                        HStack{
                            metric("Прибытие ≈",e.eta)
                            metric("Осталось",e.matched == nil ? "—":km(e.remaining))
                            metric("В пути ещё",e.etaSeconds.map{clock($0)} ?? "—")
                        }
                        ProgressView(value:e.progress).tint(.blue)
                    }
                    Text(r.stops.last!.station.name+" · "+String(Int(e.progress*100))+"%").font(.subheadline.bold()).lineLimit(1)
                }
                HStack{
                    Button{e.panel=e.route==nil ? .stats:.stops}label:{Image(systemName:"list.bullet")}
                    Spacer()
                    if e.route != nil {
                        Button{e.overview=true;e.follow=false;e.camera+=1}label:{Image(systemName:"map")}
                        Spacer()
                        Button{e.panel = .alarm}label:{Image(systemName:e.alarm==0 ? "bell":"bell.fill")}
                    }else{Button("Рядом"){e.panel = .near}}
                    Spacer()
                    Button("Завершить"){confirm=true}.font(.subheadline.bold()).buttonStyle(.bordered)
                }.font(.title3)
            }.padding(16).glass().gesture(DragGesture().onEnded{v in if v.translation.height < -25 {e.panel=e.route==nil ? .stats:.stops}})
            credit
        }.frame(maxWidth:520)
    }
    func metric(_ key:String,_ value:String)->some View {
        VStack{Text(key).font(.caption).foregroundStyle(.secondary);Text(value).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.68)}.frame(maxWidth:.infinity)
    }
}
struct Welcome:View {
    let done:()->Void
    @State var page=0
    let titles=["Вся железная дорога на карте","Следите за своей поездкой","Не пропустите свою станцию"]
    let details=["Исследуйте пути и станции России. Расчёт пути не подтверждает наличие рейса.","С разрешения геолокации покажем скорость и расстояние. История остаётся на устройстве.","Включите уведомления при настройке напоминания. Для заблокированного экрана включите фоновое сопровождение."]
    var body:some View {
        VStack {
            TabView(selection:$page){
                ForEach(0..<3){i in
                    ScrollView{
                        VStack(spacing:24){
                            Image(systemName:["map.fill","tram.fill","bell.badge.fill"][i]).font(.system(size:86)).foregroundStyle(Color.crimson.gradient).frame(width:180,height:180).glass(56)
                            Text(titles[i]).font(.largeTitle.bold())
                            Text(details[i]).foregroundStyle(.secondary)
                        }.padding(.top,48).padding(24)
                    }.tag(i)
                }
            }.tabViewStyle(.page).indexViewStyle(.page(backgroundDisplayMode:.always))
            MainAction(page==2 ? "Начать":"Далее"){if page==2 {done()}else{withAnimation{page+=1}}}.padding()
        }.background(Color(uiColor:.systemGroupedBackground).ignoresSafeArea())
    }
}
