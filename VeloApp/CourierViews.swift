import SwiftUI
import CoreLocation
import UIKit

struct CourierResponse:Decodable{let courier:Courier}
struct ApplicationResponse:Decodable{let application:Application}
func vehicleName(_ s:String)->String{switch s{case "walk":return "Пешком";case "scooter":return "Самокат";default:return "Велосипед"}}

struct CourierRoot:View {
    @EnvironmentObject var store:VeloStore
    @State private var page=0
    @State private var selected:AvailableOrder?
    var body:some View {
        NavigationStack {
            VStack(spacing:0){
                HStack{BrandHeader(subtitle:"Курьер");if store.signedIn{Button{Task{await store.refresh()}}label:{Image(systemName:"arrow.clockwise").padding(10)}}}.padding(.horizontal,18).padding(.vertical,9)
                if !store.signedIn{ScrollView{VStack(spacing:20){Image(systemName:"bicycle").font(.system(size:85,weight:.light)).foregroundStyle(accent).padding(28);Text("Доставляйте с Velo").font(.largeTitle.bold());LoginCard(customer:false)}.padding(18)}}
                else if let d=store.dashboard{
                    if d.courier?.status=="approved" && d.application?.status=="approved"{
                        if let o=store.activeCourierOrder,page==0{CourierActive(initial:o).id(o.key)}
                        else{ScrollView{VStack(alignment:.leading,spacing:16){if let error=store.connectionError{ConnectionNotice(text:error)};if page==0{shift(d)}else if page==1{history(d)}else{profile(d)}}.padding(16)}.refreshable{await store.refresh()}}
                        HStack(spacing:0){tab(0,"bicycle","Смена");tab(1,"clock.arrow.circlepath","История");tab(2,"person.crop.circle","Профиль")}.padding(.top,8).background(.regularMaterial)
                    }else if d.application?.status=="pending"{ScrollView{VStack(spacing:18){EmptyVelo(symbol:"doc.text.magnifyingglass",title:"Анкета на проверке",detail:"Тестовая анкета ожидает решения. После одобрения откроется демонстрационный кабинет.");VeloButton(title:"Обновить статус",icon:"arrow.clockwise"){Task{await store.refresh()}};VeloButton(title:"Выйти",secondary:true){Task{await store.logout()}}}.padding(16)}}
                    else{RegisterCourier(reason:d.application?.reason)}
                }else{VStack(spacing:16){if let e=store.connectionError{ConnectionNotice(text:e);VeloButton(title:"Повторить"){Task{await store.refresh()}}}else{ProgressView("Загружаем кабинет…")};VeloButton(title:"Выйти",secondary:true){Task{await store.logout()}}}.padding(18);Spacer()}
            }.background(appBackground)
            .sheet(item:$selected){a in NavigationStack{AvailableDetail(order:a){selected=nil;page=0}}.environmentObject(store)}
        }
    }
    func tab(_ i:Int,_ symbol:String,_ title:String)->some View {
        Button{withAnimation(.easeInOut(duration:0.18)){page=i}}label:{VStack(spacing:4){Image(systemName:symbol).font(.system(size:22,weight:.semibold));Text(title).font(.caption2.weight(.semibold))}.foregroundStyle(page==i ? accent:Color.secondary).frame(maxWidth:.infinity).padding(.vertical,6)}.buttonStyle(.plain)
    }
    func shift(_ d:Dashboard)->some View{
        VStack(alignment:.leading,spacing:16){
            Text("Рабочая смена").font(.largeTitle.bold())
            if let email=store.api.email{VeloCard{VStack(alignment:.leading,spacing:6){Label("Доступ одобрен",systemImage:"checkmark.seal.fill").foregroundStyle(.green).font(.headline);Text("Ваш логин: "+email).font(.subheadline);Text("В следующий раз войдите по этой почте и паролю, выбранному при регистрации.").font(.caption).foregroundStyle(.secondary)}}}
            VeloCard{VStack(alignment:.leading,spacing:12){Toggle(isOn:Binding(get:{d.courier?.online==true},set:{v in Task{await store.action{let _:CourierResponse=try await store.api.request("courier/online",body:["online":v])}}})){VStack(alignment:.leading,spacing:5){Text(d.courier?.online==true ? "На линии":"Не на линии").font(.title2.bold());Text(d.courier?.online==true ? "Получаете новые заказы":"Включите смену для поиска заказов").font(.caption).foregroundStyle(.secondary)}}.disabled(store.busy).tint(.green)
                Divider();Label(store.catalog.cities[d.application?.city ?? "moscow"]?.name ?? "Москва",systemImage:"mappin.circle.fill").font(.subheadline)
            }}
            HStack{Metric(icon:"checkmark.circle",value:String(d.mine.filter{$0.elapsed>=235 && !$0.cancelled}.count),title:"Доставлено");Metric(icon:"shippingbox",value:String(d.available.count),title:"Доступно")}
            Text("Заказы поблизости").font(.title2.bold())
            if d.available.isEmpty{EmptyVelo(symbol:"tray",title:d.courier?.online==true ? "Пока нет заказов":"Вы вне линии",detail:"Новый заказ автоматически появится здесь.")}
            ForEach(d.available){o in Button{selected=o}label:{VeloCard{VStack(alignment:.leading,spacing:10){HStack{Text(o.restaurant).font(.headline);Spacer();Text("№\(o.id)").font(.caption).foregroundStyle(.secondary)};Label(o.restaurantAddress,systemImage:"storefront");Label(o.address,systemImage:"mappin.circle");HStack{if let distance=o.distance{Text(String(format:"%.1f км",distance/1000)).font(.caption.weight(.semibold)).foregroundStyle(accent)};Spacer();Text("Открыть").font(.subheadline.bold()).foregroundStyle(accent);Image(systemName:"chevron.right").foregroundStyle(accent)}}.foregroundStyle(Color.primary)}}.buttonStyle(.plain)}
        }
    }
    func history(_ d:Dashboard)->some View{VStack(alignment:.leading,spacing:14){Text("История доставок").font(.largeTitle.bold());if d.mine.isEmpty{EmptyVelo(symbol:"clock",title:"История пуста",detail:"Здесь будут ваши доставки.")};ForEach(d.mine){o in OrderRow(order:o)}}}
    func profile(_ d:Dashboard)->some View{VStack(alignment:.leading,spacing:16){Text("Профиль").font(.largeTitle.bold());VeloCard{VStack(alignment:.leading,spacing:14){Label(d.courier?.alias ?? "Курьер",systemImage:"person.crop.circle.fill").font(.title2.bold());Label("Тестовый доступ одобрен",systemImage:"checkmark.seal.fill").foregroundStyle(.green);Label(vehicleName(d.courier?.vehicle ?? ""),systemImage:"bicycle");Label(store.catalog.cities[d.application?.city ?? "moscow"]?.name ?? "Москва",systemImage:"location")}};VeloCard{Picker("Оформление",selection:$store.theme){Text("Системное").tag(0);Text("Светлое").tag(1);Text("Тёмное").tag(2)}};VeloButton(title:"Выйти из аккаунта",secondary:true,disabled:store.activeCourierOrder != nil || store.busy){Task{await store.action{if d.courier?.online==true{let _:CourierResponse=try await store.api.request("courier/online",body:["online":false])};await store.logout()}}};if store.activeCourierOrder != nil{Text("Завершите доставку перед выходом.").font(.caption).foregroundStyle(.secondary)}}}
}
struct AvailableDetail:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    let order:AvailableOrder;let accepted:()->Void
    var body:some View{
        VStack(spacing:0){VeloMap(center:order.restaurantPoint,pins:[MapPin(id:"restaurant",title:order.restaurant,point:order.restaurantPoint,symbol:"fork.knife")]).frame(minHeight:200)
            VStack(alignment:.leading,spacing:12){Text(order.restaurant).font(.title.bold());Label(order.restaurantAddress,systemImage:"storefront");Label(order.address,systemImage:"mappin.circle");if let d=order.distance{Text("От ресторана до клиента: "+String(format:"%.1f км",d/1000)).foregroundStyle(.secondary).font(.subheadline)};VeloButton(title:"Принять заказ",icon:"checkmark",disabled:store.busy){Task{await store.action{let _:OrderResponse=try await store.api.request("courier/accept",body:["key":order.key]);accepted()}}}}.padding(18)
        }.background(appBackground).navigationTitle("Заказ №\(order.id)").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Закрыть"){dismiss()}}}
    }
}
struct CourierActive:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.scenePhase) var scene
    @StateObject private var gps=CourierGPS()
    let initial:Order
    @State private var route:RouteResult?
    @State private var routeError:String?
    @State private var lastSend=Date.distantPast
    @State private var lastRoute=Date.distantPast
    @State private var sending=false
    @State private var routing=false
    @State private var follow=true
    @State private var threeD=false
    @State private var focus="initial"
    @State private var chat=false
    @State private var details=false
    var o:Order{store.dashboard?.mine.first{$0.key==initial.key} ?? initial}
    var target:Point{o.nextDestination}
    var pins:[MapPin]{var list=[MapPin(id:"restaurant",title:o.restaurant,point:o.restaurantPoint,symbol:"fork.knife",orange:false)];if let dest=o.destination{list.append(MapPin(id:"destination",title:"Клиент",point:dest,symbol:"house.fill"))};if let p=gps.location{list.append(MapPin(id:"me",title:"Вы",point:p,symbol:"location.fill"))};return list}
    var stageButton:String{switch o.elapsed{case ..<53:return "Выехал в ресторан";case ..<86:return "Прибыл в ресторан";case ..<112:return "Забрал заказ";case ..<208:return "Прибыл к клиенту";default:return "Передал заказ"}}
    var body:some View{
        VStack(spacing:0){
            ZStack(alignment:.topTrailing){VeloMap(center:target,pins:pins,route:route?.points ?? o.gps?.route ?? [],focusKey:focus,follow:follow && gps.active,threeD:threeD);HStack(spacing:8){Button{threeD.toggle()}label:{Text(threeD ? "2D":"3D").font(.subheadline.bold()).frame(width:44,height:44).background(.regularMaterial,in:Circle())}.accessibilityLabel(threeD ? "Плоская карта":"Объёмная карта");Button{follow.toggle();focus=UUID().uuidString}label:{Image(systemName:follow ? "location.fill":"location").frame(width:44,height:44).background(.regularMaterial,in:Circle())}}.padding(12)}.frame(minHeight:180)
            ScrollView{VStack(alignment:.leading,spacing:13){
                HStack{VStack(alignment:.leading,spacing:4){Text("Заказ №\(o.id)").font(.caption.bold()).foregroundStyle(accent);Text(o.status).font(.title2.bold())};Spacer();Button{details.toggle()}label:{Image(systemName:details ? "chevron.down":"chevron.up").padding(12)}}
                Label(o.elapsed<112 ? o.restaurantAddress:o.address,systemImage:o.elapsed<112 ? "storefront":"mappin.circle.fill").font(.headline)
                HStack{Circle().fill(gps.active ? Color.green:Color.secondary).frame(width:9,height:9);Text(gps.status).font(.caption);Spacer();Button(gps.active ? "Остановить":"Включить GPS"){if gps.active{gps.stop()}else{gps.start()}}.font(.subheadline.bold())}
                if let r=route{HStack{Label(String(format:"%.1f км",Double(r.distance)/1000),systemImage:"road.lanes");Spacer();Label("\(max(1,r.duration/60)) мин",systemImage:"clock")}.font(.subheadline.bold());if let instruction=r.instructions.dropFirst().first{Label(instruction,systemImage:"arrow.turn.up.right").font(.subheadline)}}
                if let error=routeError{ConnectionNotice(text:error)}
                VeloButton(title:routing ? "Строим маршрут…":"Построить маршрут",icon:"arrow.triangle.turn.up.right.diamond",secondary:true,disabled:routing || gps.location==nil){if let p=gps.location{Task{await buildRoute(from:p,force:true)}}}
                VeloButton(title:stageButton,icon:"checkmark.circle",disabled:store.busy){Task{await store.action{let _:OrderResponse=try await store.api.request("courier/advance",body:["key":o.key])}}}
                VeloButton(title:"Написать клиенту",icon:"message",secondary:true){chat=true}
                if details{VeloCard{VStack(alignment:.leading,spacing:12){Label(o.restaurantAddress,systemImage:"storefront");Label(o.address,systemImage:"mappin");if !o.flat.isEmpty{Text(o.flat.joined(separator:" · "))};Text(o.how);if !o.comment.isEmpty{Text(o.comment)};Divider();ForEach(o.bag){b in Text("\(b.n) × "+b.name)};Text("Оплата: "+o.pay).font(.subheadline.bold())}};if let r=route{ForEach(Array(r.instructions.enumerated()),id:\.offset){idx,s in Text("\(idx+1). "+s).font(.caption)}}}
            }.padding(16)}
            .frame(maxHeight:details ? nil:340)
        }.sheet(isPresented:$chat){ChatView(key:o.key,channel:"courier").environmentObject(store)}
        .onAppear{gps.onLocation={location in Task{await send(location)}};gps.start()}
        .onDisappear{gps.stop();gps.onLocation=nil}
        .onChange(of:scene){phase in if phase != .active{gps.stop()}}
        .onChange(of:o.elapsed>=112){_ in route=nil;lastRoute=Date.distantPast;focus=UUID().uuidString}
    }
    func send(_ l:CLLocation)async{
        guard gps.active,!sending,o.active,o.elapsed<235,Date().timeIntervalSince(lastSend)>2 else{return}
        sending=true;lastSend=Date();defer{sending=false}
        let p=Point(l.coordinate)
        do{let _:OK=try await store.api.request("courier/location",body:["key":o.key,"point":[p.lat,p.lon],"accuracy":l.horizontalAccuracy,"heading":max(0,l.course)]);if !routing,Date().timeIntervalSince(lastRoute)>35 && (route==nil || (route!.points.map{$0.distance(p)}.min() ?? 1000)>70){await buildRoute(from:p,force:false)}}catch{routeError=error.localizedDescription}
    }
    func buildRoute(from p:Point,force:Bool)async{
        guard gps.active,!routing,Date().timeIntervalSince(lastRoute)>(force ? 10:35) else{return};routing=true;lastRoute=Date();defer{routing=false}
        let destination=target
        do{let r=try await Router.get(p,destination,vehicle:store.dashboard?.courier?.vehicle ?? "bike");guard gps.active,destination==target else{return};let _:OK=try await store.api.request("courier/route",body:["key":o.key,"route":r.points.map{[$0.lat,$0.lon]}]);route=r;routeError=nil;focus=UUID().uuidString}catch{routeError=error.localizedDescription}
    }
}
struct RegisterCourier:View {
    @EnvironmentObject var store:VeloStore
    let reason:String?
    @State private var alias=""
    @State private var city="moscow"
    @State private var vehicle="bike"
    @State private var consent=false
    @State private var uploading=false
    var valid:Bool{(2...40).contains(alias.trimmingCharacters(in:.whitespacesAndNewlines).count) && consent && !uploading}
    var body:some View{
        ScrollView{VStack(alignment:.leading,spacing:18){
            Text("Стать курьером").font(.largeTitle.bold())
            Text("Заполните тестовую анкету для проверки администратором. Это не трудоустройство.").foregroundStyle(.secondary)
            if let email=store.api.email{Text("Аккаунт: "+email).font(.subheadline).foregroundStyle(.secondary)}
            if let reason=reason{ConnectionNotice(text:"Анкету вернули: "+reason)}
            VeloCard{VStack(alignment:.leading,spacing:14){
                VeloField(title:"Имя для тестовой анкеты",text:$alias,placeholder:"До 40 символов")
                Text("Город").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                HStack{ForEach(["moscow","kazan"],id:\.self){value in Button{withAnimation(.spring(response:0.28,dampingFraction:0.8)){city=value}}label:{Text(value=="moscow" ? "Москва":"Казань").font(.subheadline.bold()).frame(maxWidth:.infinity).padding(12).background(city==value ? accent.opacity(0.13):Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:13)).foregroundStyle(city==value ? accent:Color.primary)}.buttonStyle(VeloPressStyle())}}
                Text("Транспорт").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                ForEach(["bike","walk","scooter"],id:\.self){v in Button{withAnimation(.spring(response:0.26,dampingFraction:0.8)){vehicle=v}}label:{HStack{Image(systemName:v=="walk" ? "figure.walk":v=="scooter" ? "scooter":"bicycle").frame(width:25);Text(vehicleName(v));Spacer();Image(systemName:vehicle==v ? "checkmark.circle.fill":"circle")}.padding(13).foregroundStyle(vehicle==v ? accent:Color.primary).background(vehicle==v ? accent.opacity(0.10):Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:13))}.buttonStyle(VeloPressStyle())}
            }}
            VeloCard{VStack(alignment:.leading,spacing:11){Label("Тестовая регистрация",systemImage:"lock.shield").font(.headline);Text("Сервер пока не принимает паспорта и селфи. Не вводите реальные паспортные данные. Анкета будет доступна администратору.").font(.subheadline).foregroundStyle(.secondary);Toggle("Понимаю, что анкета тестовая",isOn:$consent).font(.subheadline)}}
            VeloButton(title:uploading ? "Отправляем…":"Отправить анкету",icon:"paperplane.fill",disabled:!valid){Task{await submit()}}
            VeloButton(title:"Выйти из аккаунта",secondary:true,disabled:uploading){Task{await store.logout()}}
        }.padding(16)}
    }
    func submit()async{guard valid else{return};uploading=true;defer{uploading=false}
        do{let _:ApplicationResponse=try await store.api.request("courier/register-demo",body:["alias":alias.trimmingCharacters(in:.whitespacesAndNewlines),"city":city,"vehicle":vehicle,"demo":true]);UINotificationFeedbackGenerator().notificationOccurred(.success);await store.refresh()}catch{store.error=error.localizedDescription}
    }
}
