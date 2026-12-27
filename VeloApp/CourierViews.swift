import SwiftUI
import CoreLocation
import UIKit

struct CourierResponse:Decodable{let courier:Courier}
struct ApplicationResponse:Decodable{let application:Application}
func vehicleName(_ s:String)->String{switch s{case "walk":return "Пешком";case "scooter":return "Самокат";default:return "Велосипед"}}

struct CourierRoot:View {
    @EnvironmentObject var store:VeloStore
    @EnvironmentObject var gps:CourierGPS
    @State private var page=0
    @State private var selected:AvailableOrder?
    @State private var focus="shift"
    @State private var threeD=true
    var body:some View {
        NavigationStack {
            Group{
                if !store.signedIn{
                    VStack(spacing:0){header;ScrollView{VStack(spacing:20){Image(systemName:"bicycle").font(.system(size:72,weight:.light)).foregroundStyle(accent).padding(25);Text("Доставляйте с Velo").font(.largeTitle.bold());LoginCard(customer:false)}.padding(18)}}
                }else if let d=store.dashboard{
                    if d.courier?.status=="approved" && d.application?.status=="approved"{
                        if let order=store.activeCourierOrder,page==0{
                            CourierActive(initial:order,onBack:{withAnimation(.easeInOut(duration:0.22)){page=1}}).id(order.key)
                        }else{
                            VStack(spacing:0){
                                header
                                ScrollView(showsIndicators:false){
                                    VStack(alignment:.leading,spacing:16){
                                        if let error=store.connectionError{ConnectionNotice(text:error)}
                                        if page==0{shift(d)}
                                        else if page==1{history(d)}
                                        else{profile(d)}
                                    }.padding(.horizontal,16).padding(.bottom,16)
                                }.refreshable{await store.refresh()}
                                if let order=store.activeCourierOrder{
                                    Button{withAnimation(.spring(response:0.30,dampingFraction:0.8)){page=0}}label:{HStack{Image(systemName:"arrow.triangle.turn.up.right.diamond.fill");Text("Вернуться к заказу №\(order.id)").font(.subheadline.bold());Spacer();Image(systemName:"chevron.right")}.foregroundStyle(.white).padding(12).background(accent,in:RoundedRectangle(cornerRadius:15))}.buttonStyle(VeloPressStyle()).padding(.horizontal,12)
                                }
                                tabBar
                            }
                        }
                    }else if d.application?.status=="pending"{
                        VStack{header;ScrollView{VStack(spacing:18){EmptyVelo(symbol:"doc.text.magnifyingglass",title:"Анкета на проверке",detail:"Тестовая анкета ожидает решения. После одобрения откроется кабинет.");VeloButton(title:"Обновить статус",icon:"arrow.clockwise"){Task{await store.refresh()}};VeloButton(title:"Выйти",secondary:true){Task{await store.logout()}}}.padding(16)}}
                    }else{VStack(spacing:0){header;RegisterCourier(reason:d.application?.reason)}}
                }else{
                    VStack(spacing:16){header;if let e=store.connectionError{ConnectionNotice(text:e);VeloButton(title:"Повторить"){Task{await store.refresh()}}}else{ProgressView("Загружаем кабинет…")};VeloButton(title:"Выйти",secondary:true){Task{await store.logout()}};Spacer()}.padding(.horizontal,16)
                }
            }.background(appBackground)
            .toolbar(.hidden,for:.navigationBar)
            .sheet(item:$selected){a in NavigationStack{AvailableDetail(order:a){selected=nil;page=0}}.environmentObject(store).environmentObject(gps)}
            .onChange(of:gps.location != nil){ready in if ready{focus=UUID().uuidString}}
        }
    }
    var header:some View{
        HStack(alignment:.center,spacing:12){
            VStack(alignment:.leading,spacing:0){Text("Velo").font(.system(size:37,weight:.black,design:.rounded)).foregroundStyle(accent);Text("Курьер").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)}
            Spacer()
            if store.signedIn{
                Button{Task{await store.refresh()}}label:{Image(systemName:"arrow.clockwise").font(.system(size:20,weight:.semibold)).frame(width:45,height:45).background(surface,in:RoundedRectangle(cornerRadius:15))}.buttonStyle(VeloPressStyle()).accessibilityLabel("Обновить заказы")
                Button{withAnimation(.easeInOut(duration:0.22)){page=2}}label:{ZStack{Circle().fill(accent.opacity(0.13));Image(systemName:"person.crop.circle.fill").font(.system(size:38,weight:.light)).foregroundStyle(accent)}.frame(width:47,height:47)}.buttonStyle(VeloPressStyle()).accessibilityLabel("Профиль")
            }
        }.padding(.horizontal,18).padding(.vertical,9)
    }
    var tabBar:some View{
        HStack(spacing:0){tab(0,"bicycle","Смена");tab(1,"bag","Заказы");tab(2,"person.crop.circle","Профиль")}
            .padding(.top,7).padding(.bottom,4).background(.regularMaterial)
    }
    func tab(_ i:Int,_ symbol:String,_ title:String)->some View {
        Button{withAnimation(.easeInOut(duration:0.20)){page=i}}label:{VStack(spacing:4){Image(systemName:symbol).font(.system(size:23,weight:page==i ? .semibold:.regular));Text(title).font(.caption.weight(page==i ? .bold:.medium))}.foregroundStyle(page==i ? accent:Color.secondary).frame(maxWidth:.infinity).padding(.vertical,6)}.buttonStyle(VeloPressStyle())
    }
    func shift(_ d:Dashboard)->some View{
        let online=d.courier?.online==true
        let city=d.application?.city ?? "moscow"
        let center=gps.location ?? store.catalog.cities[city]?.center ?? Point(55.7558,37.6173)
        var pins:[MapPin]=[]
        if let location=gps.location,online{pins.append(MapPin(id:"me",title:"Вы",point:location,symbol:"location.fill",heading:gps.heading,vehicle:d.courier?.vehicle ?? "bike",moving:gps.speed>0.6))}
        if let next=d.available.first{pins.append(MapPin(id:"restaurant",title:"Ресторан",point:next.restaurantPoint,symbol:"fork.knife",orange:false))}
        let areas=store.catalog.zones.filter{$0.city==city}.map{ServiceArea(id:$0.id,polygon:$0.polygon,enabled:store.enabledZones[$0.id] != false)}
        return VStack(alignment:.leading,spacing:15){
            VStack(alignment:.leading,spacing:10){
                Toggle(isOn:Binding(get:{online},set:{v in changeOnline(v)})){
                    VStack(alignment:.leading,spacing:4){
                        Text(online ? "На линии":"Не на линии").font(.system(size:27,weight:.heavy)).foregroundStyle(online ? Color.green:Color.primary)
                        Text(online ? "Ищем заказы рядом":"Начните рабочую смену").font(.subheadline).foregroundStyle(.secondary)
                    }
                }.disabled(store.busy).tint(.green)
                HStack{
                    GPSBadge(active:gps.gpsReady && online,title:online ? gps.status:"GPS выключен")
                    Spacer()
                    if online && !gps.active{Button("Разрешить"){gps.requestBackgroundPermission()}.font(.caption.bold()).foregroundStyle(accent)}
                    else if online && gps.canRequestAlways{Button("Фоновый GPS"){gps.requestBackgroundPermission()}.font(.caption.bold()).foregroundStyle(accent)}
                }
            }.padding(17).frame(maxWidth:.infinity,alignment:.leading).background(online ? Color.green.opacity(0.10):surface,in:RoundedRectangle(cornerRadius:23))
            ZStack(alignment:.bottomTrailing){
                VeloMap(center:center,pins:pins,focusKey:focus,follow:gps.gpsReady && online,threeD:threeD,areas:areas).frame(height:265)
                HStack(spacing:6){Button{withAnimation(.easeInOut(duration:0.24)){threeD.toggle()}}label:{Text(threeD ? "2D":"3D").font(.subheadline.bold()).frame(width:43,height:43).background(.regularMaterial,in:Circle())}.buttonStyle(VeloPressStyle());MapCircleButton(icon:"location",label:"Показать местоположение"){focus=UUID().uuidString}}.padding(10)
            }.clipShape(RoundedRectangle(cornerRadius:24))
            HStack{Text("Новые заказы").font(.system(size:25,weight:.heavy));Spacer();if !d.available.isEmpty{Text("\(d.available.count)").font(.caption.bold()).foregroundStyle(accent).padding(8).background(accent.opacity(0.12),in:Capsule())}}
            if d.available.isEmpty{
                EmptyVelo(symbol:online ? "tray":"power",title:online ? "Пока нет заказов":"Вы вне линии",detail:online ? "Новый заказ автоматически появится здесь.":"Включите смену для поиска заказов.")
            }
            ForEach(d.available){o in orderOffer(o)}
        }
    }
    func changeOnline(_ online:Bool){
        guard !store.busy else{return}
        Task{await store.action{
            let result:CourierResponse=try await store.api.request("courier/online",body:["online":online]);store.applyCourierState(result.courier);gps.synchronize(store)
            UIImpactFeedbackGenerator(style:.medium).impactOccurred()
        }}
    }
    func orderOffer(_ o:AvailableOrder)->some View{
        VeloCard{VStack(alignment:.leading,spacing:13){
            HStack(alignment:.top,spacing:11){
                Image(systemName:"fork.knife").font(.system(size:17,weight:.semibold)).frame(width:37,height:37).background(accent,in:Circle()).foregroundStyle(.white)
                VStack(alignment:.leading,spacing:4){Text(o.restaurant).font(.headline);Text(o.restaurantAddress).font(.subheadline).foregroundStyle(.secondary)}
                Spacer()
            }
            HStack(alignment:.top,spacing:11){
                Image(systemName:"mappin").font(.system(size:17,weight:.heavy)).frame(width:37,height:37).background(accent,in:Circle()).foregroundStyle(.white)
                VStack(alignment:.leading,spacing:5){Text(o.address).font(.headline);if let distance=o.distance{Text(String(format:"%.1f км от ресторана",distance/1000)).font(.caption.weight(.medium)).padding(.horizontal,9).padding(.vertical,6).background(Color(uiColor:.tertiarySystemFill),in:Capsule())}}
                Spacer()
            }
            VeloButton(title:store.busy ? "Подключаем…":"Принять заказ",icon:"arrow.right",disabled:store.busy || !gps.active){accept(o)}
            Button{selected=o}label:{Text("Подробнее").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth:.infinity).padding(.vertical,4)}.buttonStyle(VeloPressStyle())
        }}
    }
    func accept(_ o:AvailableOrder){
        guard gps.active else{gps.requestBackgroundPermission();return}
        Task{await store.action{
            let r:OrderResponse=try await store.api.request("courier/accept",body:["key":o.key])
            store.applyCourierOrder(r.order);gps.synchronize(store);page=0;UINotificationFeedbackGenerator().notificationOccurred(.success)
        }}
    }
    func history(_ d:Dashboard)->some View{VStack(alignment:.leading,spacing:14){
        Text("Заказы").font(.largeTitle.bold())
        if d.mine.isEmpty{EmptyVelo(symbol:"clock",title:"История пуста",detail:"Здесь будут ваши доставки.")}
        ForEach(d.mine){o in if o.key==store.activeCourierOrder?.key{Button{page=0}label:{OrderRow(order:o)}.buttonStyle(VeloPressStyle())}else{OrderRow(order:o)}}
    }}
    func profile(_ d:Dashboard)->some View{VStack(alignment:.leading,spacing:16){
        Text("Профиль").font(.largeTitle.bold())
        VeloCard{VStack(alignment:.leading,spacing:13){
            Label(d.courier?.alias ?? "Курьер",systemImage:"person.crop.circle.fill").font(.title2.bold())
            if let email=store.api.email{Text(email).font(.subheadline).foregroundStyle(.secondary)}
            Label("Анкета одобрена",systemImage:"checkmark.seal.fill").foregroundStyle(.green);Label(vehicleName(d.courier?.vehicle ?? ""),systemImage:"bicycle");Label(store.catalog.cities[d.application?.city ?? "moscow"]?.name ?? "Москва",systemImage:"location")
        }}
        VeloCard{VStack(alignment:.leading,spacing:12){Text("Геопозиция").font(.headline);Text("Во время рабочей смены GPS работает в фоне. Сервер получает координаты только по активному заказу. Вне смены геопозиция не передаётся.").font(.caption).foregroundStyle(.secondary);GPSBadge(active:gps.gpsReady,title:gps.status);if d.courier?.online==true{VeloButton(title:"Настроить разрешение GPS",icon:"location",secondary:true){gps.requestBackgroundPermission()}};Toggle("Голосовые подсказки",isOn:$gps.sound)}}
        VeloCard{Picker("Оформление",selection:$store.theme){Text("Системное").tag(0);Text("Светлое").tag(1);Text("Тёмное").tag(2)}}
        VeloButton(title:"Выйти из аккаунта",secondary:true,disabled:store.activeCourierOrder != nil || store.busy){
            Task{await store.action{if d.courier?.online==true{let result:CourierResponse=try await store.api.request("courier/online",body:["online":false]);store.applyCourierState(result.courier)};gps.stop();await store.logout()}}
        }
        if store.activeCourierOrder != nil{Text("Завершите доставку перед выходом.").font(.caption).foregroundStyle(.secondary)}
    }}
}
struct AvailableDetail:View {
    @EnvironmentObject var store:VeloStore
    @EnvironmentObject var gps:CourierGPS
    @Environment(\.dismiss) var dismiss
    let order:AvailableOrder;let accepted:()->Void
    var body:some View{
        VStack(spacing:0){
            VeloMap(center:order.restaurantPoint,pins:[MapPin(id:"restaurant",title:"Ресторан",point:order.restaurantPoint,symbol:"fork.knife")],threeD:true).frame(minHeight:230)
            VStack(alignment:.leading,spacing:13){
                Text(order.restaurant).font(.title.bold())
                Label(order.restaurantAddress,systemImage:"storefront");Label(order.address,systemImage:"mappin.circle")
                if let d=order.distance{Text("От ресторана до клиента: "+String(format:"%.1f км",d/1000)).foregroundStyle(.secondary).font(.subheadline)}
                if !gps.active{VeloButton(title:"Разрешить GPS",icon:"location",secondary:true){gps.requestBackgroundPermission()}}
                VeloButton(title:"Принять заказ",icon:"checkmark",disabled:store.busy || !gps.active){Task{await store.action{
                    let r:OrderResponse=try await store.api.request("courier/accept",body:["key":order.key]);store.applyCourierOrder(r.order);gps.synchronize(store);accepted()
                }}}
            }.padding(18)
        }.background(appBackground).navigationTitle("Заказ №\(order.id)").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Закрыть"){dismiss()}}}
    }
}
struct CourierActive:View {
    @EnvironmentObject var store:VeloStore
    @EnvironmentObject var gps:CourierGPS
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let initial:Order
    let onBack:()->Void
    @State private var follow=false
    @State private var threeD=true
    @State private var focus="initial"
    @State private var chat=false
    @State private var expanded=false
    @GestureState private var sheetDrag:CGFloat=0
    var o:Order{store.dashboard?.mine.first{$0.key==initial.key} ?? initial}
    var target:Point{o.nextDestination}
    var pins:[MapPin]{
        var list=[MapPin(id:"restaurant",title:"Ресторан",point:o.restaurantPoint,symbol:"fork.knife",orange:false,moving:o.elapsed>=86 && o.elapsed<112)]
        if let dest=o.destination{list.append(MapPin(id:"destination",title:"Адрес клиента",point:dest,symbol:"house.fill",moving:o.elapsed>=223))}
        if let p=gps.location{list.append(MapPin(id:"me",title:"Вы",point:p,symbol:"bicycle",heading:gps.heading,vehicle:store.dashboard?.courier?.vehicle ?? "bike",moving:gps.speed>0.6))}
        return list+gps.roadPins
    }
    var stageButton:String{switch o.elapsed{case ..<53:return "Начать движение";case ..<61:return "Я у ресторана";case ..<86:return "Войти в ресторан";case ..<112:return "Забрал заказ";case ..<208:return "Я у дома";case ..<223:return "Войти в дом";default:return "Передал заказ"}}
    var stageTitle:String{switch o.elapsed{case ..<53:return "Маршрут до ресторана";case ..<61:return "В ресторан";case ..<86:return "У ресторана";case ..<112:return "Заберите заказ";case ..<208:return "К клиенту";case ..<223:return "У дома";default:return "Передайте заказ"}}
    var arrivalRequired:Bool{(o.elapsed>=53 && o.elapsed<61)||(o.elapsed>=112 && o.elapsed<208)}
    var addressDetails:String{
        guard o.flat.count>=3 else{return o.flat.joined(separator:" · ")}
        return "Подъезд \(o.flat[1]) · этаж \(o.flat[2]) · кв. \(o.flat[0])"
    }
    var etaText:String?{
        guard let m=gps.remainingMinutes,let d=gps.remainingMeters else{return nil}
        return "\(m) мин · "+(d>=1000 ? String(format:"%.1f км",Double(d)/1000):"\(d) м")
    }
    func height(_ total:CGFloat)->CGFloat{
        let low=min(total*0.49,390),high=max(low,total*0.84)
        return max(low,min(high,(expanded ? high:low)-sheetDrag))
    }
    var body:some View{
        GeometryReader{geo in
            let h=height(geo.size.height)
            ZStack(alignment:.bottom){
                VeloMap(center:target,pins:pins,route:gps.route?.points ?? o.gps?.route ?? [],focusKey:focus,follow:follow && gps.gpsReady,threeD:threeD,progressPoint:gps.location,bottomInset:h,followsHeading:true).ignoresSafeArea(edges:.bottom)
                VStack(spacing:9){
                    HStack{
                        MapCircleButton(icon:"chevron.left",label:"Назад к смене",action:onBack)
                        Spacer(minLength:4);Text("Заказ №\(o.id)").font(.headline.bold()).padding(.horizontal,16).frame(height:44).background(.regularMaterial,in:Capsule());Spacer(minLength:4)
                        MapCircleButton(icon:gps.sound ? "speaker.wave.2.fill":"speaker.slash",label:"Голосовые подсказки"){gps.sound.toggle()}
                    }
                    GPSBadge(active:gps.gpsReady,title:gps.status)
                    if let notice=gps.roadNotice,follow{GPSBadge(active:true,title:notice)}
                    instruction
                    Spacer()
                    HStack{Spacer();VStack(spacing:8){MapModeSwitch(threeD:$threeD);MapCircleButton(icon:follow ? "location.fill":"location",label:"Центрировать карту"){follow.toggle();focus=UUID().uuidString}}}.padding(.bottom,h+9)
                }.padding(.horizontal,14).padding(.top,9)
                sheet.frame(height:h).background(surface,in:RoundedRectangle(cornerRadius:30,style:.continuous)).shadow(color:.black.opacity(0.13),radius:16,x:0,y:-4)
            }.background(appBackground)
        }
        .toolbar(.hidden,for:.navigationBar)
        .sheet(isPresented:$chat){ChatView(key:o.key,channel:"courier").environmentObject(store)}
        .onAppear{follow=(o.elapsed>=53 && o.elapsed<61)||(o.elapsed>=112 && o.elapsed<208);gps.synchronize(store)}
        .onChange(of:gps.route?.points){_ in if !follow{focus=UUID().uuidString}}
        .onChange(of:o.elapsed>=112){_ in follow=o.elapsed<208;focus=UUID().uuidString;gps.synchronize(store)}
    }
    var instruction:some View{
        HStack(spacing:11){
            Image(systemName:gps.cue?.symbol ?? "arrow.triangle.turn.up.right.diamond").font(.system(size:30,weight:.semibold)).foregroundStyle(.white).frame(width:61,height:61).background(accent,in:RoundedRectangle(cornerRadius:17))
            VStack(alignment:.leading,spacing:3){
                Text(o.elapsed<53 ? "Маршрут готовится":(gps.cue?.title ?? (gps.routing ? "Строим маршрут":"Навигация"))).font(.system(size:22,weight:.heavy)).lineLimit(1).minimumScaleFactor(0.7)
                Text(gps.cue?.detail ?? (gps.active ? "Ожидаем координаты и маршрут":"Разрешите доступ к GPS")).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength:0)
        }.padding(10).background(.regularMaterial,in:RoundedRectangle(cornerRadius:22)).shadow(color:.black.opacity(0.08),radius:10,y:3)
    }
    var sheet:some View{
        VStack(spacing:0){
            Button{toggleSheet()}label:{VStack(spacing:9){
                Capsule().fill(Color.secondary.opacity(0.35)).frame(width:42,height:5)
                HStack{
                    Text(stageTitle).font(.system(size:25,weight:.heavy)).lineLimit(2).minimumScaleFactor(0.75);Spacer(minLength:4)
                    if let eta=etaText{VStack(alignment:.trailing,spacing:2){Text(eta).font(.caption.bold()).monospacedDigit();if let deadline=o.elapsed<112 ? o.timeline?.restaurantDueAt:o.timeline?.deliveryDueAt,(o.elapsed<61 || o.elapsed>=112 && o.elapsed<208){TimelineView(.periodic(from:.now,by:1)){context in
                        let seconds=Int(ceil(deadline/1000-context.date.timeIntervalSince1970))
                        Text(seconds>=0 ? String(format:"%02d:%02d до прибытия",seconds/60,seconds%60):"Позже плана · "+String(format:"%02d:%02d",abs(seconds)/60,abs(seconds)%60)).font(.caption2.weight(.semibold)).monospacedDigit()
                    }}}.foregroundStyle(.white).padding(.horizontal,10).padding(.vertical,7).background(accent,in:RoundedRectangle(cornerRadius:13))}
                    else{Image(systemName:expanded ? "chevron.down":"chevron.up").font(.caption.bold()).foregroundStyle(.secondary)}
                }
            }.foregroundStyle(.primary).padding(.horizontal,18).padding(.top,10).padding(.bottom,7).contentShape(Rectangle())}.buttonStyle(.plain)
                .gesture(DragGesture(minimumDistance:6).updating($sheetDrag){v,state,_ in state=v.translation.height}
                    .onEnded{v in withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.83)){if abs(v.predictedEndTranslation.height)>35{expanded=v.predictedEndTranslation.height<0}}})
            ScrollView(showsIndicators:false){VStack(alignment:.leading,spacing:11){
                HStack(alignment:.top,spacing:9){
                    Image(systemName:o.elapsed<112 ? "storefront.fill":"mappin.circle.fill").font(.title2).foregroundStyle(accent)
                    VStack(alignment:.leading,spacing:4){
                        Text(o.elapsed<112 ? o.restaurantAddress:o.address).font(.headline)
                        if o.elapsed<112{Text(o.restaurant).font(.caption).foregroundStyle(.secondary)}
                        else if !o.flat.isEmpty{Text(addressDetails).font(.subheadline).foregroundStyle(.secondary)}
                    }
                    Spacer()
                }
                if o.elapsed>=112{
                    HStack{Image(systemName:o.how.contains("двер") ? "door.left.hand.closed":"person");Text(o.how).font(.subheadline.weight(.medium));Spacer()}.padding(11).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:13))
                    if !o.comment.isEmpty{Text(o.comment).font(.caption).foregroundStyle(.secondary)}
                }
                if !gps.active{VeloButton(title:"Разрешить GPS",icon:"location",secondary:true){gps.requestBackgroundPermission()}}
                if let error=gps.routeError{ConnectionNotice(text:error)}
                HStack(spacing:8){
                    DeliveryAction(title:"Написать",icon:"message",unread:store.unreadCount(o.key,"courier")){chat=true}
                    DeliveryAction(title:"Позвонить",icon:"phone",disabled:o.customerPhone==nil){if let phone=o.customerPhone,let url=URL(string:"tel:"+phone){UIApplication.shared.open(url)}}
                }
                if expanded{
                    Divider()
                    Text("Состав заказа").font(.headline)
                    ForEach(o.bag){b in Text("\(b.n) × "+(store.catalog.dish(b.d)?.name ?? b.name)).font(.subheadline)}
                    Text("Оплата: "+o.pay).font(.subheadline.bold())
                    Text("Статус: "+o.status).font(.caption).foregroundStyle(.secondary)
                    VeloButton(title:gps.routing ? "Строим маршрут…":"Перестроить маршрут",icon:"arrow.triangle.turn.up.right.diamond",secondary:true,disabled:gps.routing || !gps.gpsReady){gps.rebuildRoute()}
                    if let r=gps.route{ForEach(Array(r.instructions.enumerated()),id:\.offset){idx,s in HStack(alignment:.top,spacing:7){Text("\(idx+1).").foregroundStyle(.secondary);Text(s)}.font(.caption)}}
                }
            }.padding(.horizontal,18).padding(.bottom,8)}
            VStack(spacing:5){
                if arrivalRequired && !gps.canConfirmArrival(target){Text("Подойдите к адресу на 80 м. Нужен свежий точный GPS.").font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)}
                VeloButton(title:store.busy ? "Обновляем…":stageButton,icon:o.elapsed<53 ? "location.fill":"checkmark.circle",disabled:store.busy || arrivalRequired && !gps.canConfirmArrival(target) || o.elapsed>=235){advance()}
                Button{toggleSheet()}label:{Text(expanded ? "Свернуть":"Детали заказа").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).padding(.vertical,5).frame(maxWidth:.infinity)}.buttonStyle(VeloPressStyle())
            }.padding(.horizontal,16).padding(.top,7).padding(.bottom,7)
        }
    }
    func toggleSheet(){withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.83)){expanded.toggle()}}
    func advance(){Task{await store.action{
        let result:OrderResponse=try await store.api.request("courier/advance",body:["key":o.key,"expected":Int(o.elapsed)])
        store.applyCourierOrder(result.order);withAnimation(.spring(response:0.35,dampingFraction:0.8)){follow=(result.order.elapsed>=53 && result.order.elapsed<61)||(result.order.elapsed>=112 && result.order.elapsed<208)};gps.synchronize(store);UINotificationFeedbackGenerator().notificationOccurred(.success)
    }}}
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
