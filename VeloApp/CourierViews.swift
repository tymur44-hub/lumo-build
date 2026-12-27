import SwiftUI
import CoreLocation
import UIKit

struct CourierResponse:Decodable{let courier:Courier}
struct ApplicationResponse:Decodable{let application:Application}
func vehicleName(_ s:String)->String{switch s{case "walk":return "Пешком";case "scooter":return "Самокат";default:return "Велосипед"}}

struct CourierRoot:View {
    @EnvironmentObject var store:VeloStore
    @EnvironmentObject var gps:CourierGPS
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var page=0
    @State private var locallyResolvedOffer:String?
    var pendingOffer:AvailableOrder?{
        guard store.signedIn,store.activeCourierOrder==nil,let d=store.dashboard,d.courier?.online==true,d.courier?.status=="approved",d.application?.status=="approved" else{return nil}
        return d.available.first(where:{o in (o.offerId ?? o.key) != locallyResolvedOffer})
    }
    var body:some View {
        NavigationStack {
            Group{
                if !store.signedIn{
                    VStack(spacing:0){header;ScrollView{VStack(spacing:20){Image(systemName:"bicycle").font(.system(size:72,weight:.light)).foregroundStyle(accent).padding(25);Text("Доставляйте с Velo").font(.largeTitle.bold());LoginCard(customer:false)}.padding(18)}}
                }else if let d=store.dashboard{
                    if d.courier?.status=="approved" && d.application?.status=="approved"{
                        if let order=store.activeCourierOrder,page==0{
                            CourierActive(initial:order,onBack:{withAnimation(.easeInOut(duration:0.22)){page=1}}).id(order.key)
                        }else if page==0{
                            CourierShiftMap(dashboard:d,openHistory:{withAnimation(.easeInOut(duration:0.22)){page=1}},openProfile:{withAnimation(.easeInOut(duration:0.22)){page=2}},changeOnline:changeOnline)
                        }else{
                            VStack(spacing:0){
                                header
                                ScrollView(showsIndicators:false){
                                    VStack(alignment:.leading,spacing:16){
                                        if let error=store.connectionError{ConnectionNotice(text:error)}
                                        if page==1{history(d)}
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
            .allowsHitTesting(pendingOffer==nil)
            .accessibilityHidden(pendingOffer != nil)
            .overlay{
                if let offer=pendingOffer{
                    IncomingOffer(order:offer,accept:{accept(offer)},decline:{reason in decline(offer,reason:reason)})
                        .id(offer.offerId ?? offer.key)
                        .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil:.spring(response:0.42,dampingFraction:0.86),value:pendingOffer?.offerId ?? pendingOffer?.key)
            .onChange(of:pendingOffer?.offerId ?? pendingOffer?.key){id in
                if id != nil{UINotificationFeedbackGenerator().notificationOccurred(.warning)}
            }
            .toolbar(.hidden,for:.navigationBar)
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
    func changeOnline(_ online:Bool){
        guard !store.busy else{return}
        Task{await store.action{
            let result:CourierResponse=try await store.api.request("courier/online",body:["online":online]);store.applyCourierState(result.courier);gps.synchronize(store)
            UIImpactFeedbackGenerator(style:.medium).impactOccurred()
        }}
    }
    func accept(_ o:AvailableOrder){
        guard gps.active else{gps.requestBackgroundPermission();return}
        Task{
            await store.action{
                var body:[String:Any]=["key":o.key]
                if let id=o.offerId{body["offerId"]=id}
                let r:OrderResponse=try await store.api.request("courier/accept",body:body)
                locallyResolvedOffer=o.offerId ?? o.key;store.applyCourierOrder(r.order);gps.synchronize(store)
                withAnimation(reduceMotion ? nil:.spring(response:0.38,dampingFraction:0.83)){page=0}
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            await store.refresh()
        }
    }
    func decline(_ o:AvailableOrder,reason:String){
        guard let id=o.offerId else{return}
        Task{
            await store.action{
                let r:CourierResponse=try await store.api.request("courier/decline",body:["key":o.key,"offerId":id,"reason":reason])
                locallyResolvedOffer=o.offerId ?? o.key;store.applyCourierState(r.courier,clearOffers:true);gps.synchronize(store);page=0
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
            }
            await store.refresh()
        }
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
            if let score=d.courier?.dispatchScore{Divider();HStack{Label("Баллы смены",systemImage:"star.fill").foregroundStyle(accent);Spacer();Text("\(score) / 100").font(.headline.monospacedDigit())};ProgressView(value:Double(score),total:100).tint(accent);Text("Обычный отказ — 5 баллов и 3 минуты паузы. Успешная доставка возвращает 1 балл.").font(.caption).foregroundStyle(.secondary)}
        }}
        VeloCard{VStack(alignment:.leading,spacing:12){Text("Геопозиция").font(.headline);Text("Во время рабочей смены GPS работает в фоне. Сервер получает координаты только по активному заказу. Вне смены геопозиция не передаётся.").font(.caption).foregroundStyle(.secondary);GPSBadge(active:gps.gpsReady,title:gps.status);if d.courier?.online==true{VeloButton(title:"Настроить разрешение GPS",icon:"location",secondary:true){gps.requestBackgroundPermission()}};Toggle("Голосовые подсказки",isOn:$gps.sound)}}
        VeloCard{Picker("Оформление",selection:$store.theme){Text("Системное").tag(0);Text("Светлое").tag(1);Text("Тёмное").tag(2)}}
        VeloButton(title:"Выйти из аккаунта",secondary:true,disabled:store.activeCourierOrder != nil || store.busy){
            Task{await store.action{if d.courier?.online==true{let result:CourierResponse=try await store.api.request("courier/online",body:["online":false]);store.applyCourierState(result.courier)};gps.stop();await store.logout()}}
        }
        if store.activeCourierOrder != nil{Text("Завершите доставку перед выходом.").font(.caption).foregroundStyle(.secondary)}
    }}
}
// Drag distance must be intentional: a short swipe, a tap or a vertical scroll
// never submits a server-side action.
struct CourierSlideRule{
    static let threshold=0.78
    static func progress(translation:Double,travel:Double)->Double{
        guard translation.isFinite,travel.isFinite,travel>0 else{return 0}
        return max(0,min(1,translation/travel))
    }
    static func confirms(horizontal:Double,vertical:Double,travel:Double)->Bool{
        abs(horizontal)>abs(vertical)*1.25 && progress(translation:horizontal,travel:travel)>=threshold
    }
}
struct CourierSlideAction:View{
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let title:String
    var symbol="arrow.right"
    var disabled=false
    var busy=false
    let action:()->Void
    @GestureState private var dragging=false
    @State private var offset:CGFloat=0
    @State private var latched=false
    @State private var thresholdHit=false
    private let height:CGFloat=62
    var body:some View{
        GeometryReader{geo in
            let knob:CGFloat=height-10
            let travel=max(1,geo.size.width-knob-10)
            let progress=CourierSlideRule.progress(translation:Double(offset),travel:Double(travel))
            let unavailable=disabled || busy || latched
            ZStack(alignment:.leading){
                RoundedRectangle(cornerRadius:20).fill(Color(uiColor:.tertiarySystemFill))
                RoundedRectangle(cornerRadius:20).fill(accent.opacity(0.16)).frame(width:knob+10+CGFloat(progress)*travel)
                HStack(spacing:6){
                    Spacer(minLength:knob+11)
                    VStack(spacing:2){
                        Text(busy ? "Подтверждаем…" : title).font(.system(size:16,weight:.bold)).lineLimit(1).minimumScaleFactor(0.75)
                        if !busy{Text("Проведите вправо").font(.caption2.weight(.medium)).foregroundStyle(.secondary)}
                    }.foregroundStyle(.primary)
                    Spacer(minLength:0)
                    Image(systemName:"chevron.right.2").font(.system(size:13,weight:.bold)).foregroundStyle(accent.opacity(0.8)).padding(.trailing,14)
                }.opacity(1-progress*0.65)
                RoundedRectangle(cornerRadius:16).fill(accent)
                    .overlay{if busy{ProgressView().tint(.white)}else{Image(systemName:thresholdHit || latched ? "checkmark":symbol).font(.system(size:21,weight:.semibold)).foregroundStyle(.white)}}
                    .frame(width:knob,height:knob)
                    .shadow(color:accent.opacity(0.20),radius:4,y:2)
                    .padding(5).offset(x:busy || latched ? travel:offset)
                    .gesture(DragGesture(minimumDistance:6,coordinateSpace:.global)
                        .updating($dragging){v,state,_ in if abs(v.translation.width)>abs(v.translation.height)*1.25{state=true}}
                        .onChanged{v in
                            guard !unavailable,abs(v.translation.width)>abs(v.translation.height)*1.25 else{return}
                            var t=Transaction(animation:nil);t.disablesAnimations=true
                            withTransaction(t){offset=CGFloat(CourierSlideRule.progress(translation:Double(v.translation.width),travel:Double(travel)))*travel}
                            let hit=offset/travel>=CGFloat(CourierSlideRule.threshold)
                            if hit != thresholdHit{thresholdHit=hit;if hit{UIImpactFeedbackGenerator(style:.medium).impactOccurred()}}
                        }
                        .onEnded{v in
                            guard !unavailable else{reset();return}
                            if CourierSlideRule.confirms(horizontal:Double(v.translation.width),vertical:Double(v.translation.height),travel:Double(travel)){commit()}else{reset()}
                        })
            }.clipShape(RoundedRectangle(cornerRadius:20)).opacity(disabled && !busy ? 0.47:1)
                .onChange(of:dragging){value in if !value && !latched && !busy{reset()}}
                .onChange(of:busy){value in if !value{reset();latched=false}}
                .onChange(of:disabled){value in if value && !busy{reset()}}
                .onChange(of:title){_ in latched=false;reset()}
                .accessibilityElement(children:.ignore).accessibilityLabel(title)
                .accessibilityHint("Подтверждение действия").accessibilityAddTraits(.isButton)
                .accessibilityAction{if !unavailable{commit()}}
        }.frame(height:height)
        .task(id:latched){if latched{try? await Task.sleep(nanoseconds:1_200_000_000);if !Task.isCancelled && !busy{latched=false;reset()}}}
    }
    private func reset(){withAnimation(reduceMotion ? nil:.spring(response:0.30,dampingFraction:0.72)){offset=0;thresholdHit=false}}
    private func commit(){guard !disabled,!busy,!latched else{return};withAnimation(reduceMotion ? nil:.spring(response:0.26,dampingFraction:0.83)){latched=true;thresholdHit=true};UIImpactFeedbackGenerator(style:.rigid).impactOccurred();action()}
}

struct CourierShiftMap:View{
    @EnvironmentObject var store:VeloStore
    @EnvironmentObject var gps:CourierGPS
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let dashboard:Dashboard
    let openHistory:()->Void
    let openProfile:()->Void
    let changeOnline:(Bool)->Void
    @State private var threeD=false
    @State private var focus="all"
    @State private var areaFocus:String?="all"
    @State private var selected:String?
    @State private var zonesOpen=false
    @GestureState private var sheetDrag:CGFloat=0
    var online:Bool{dashboard.courier?.online==true}
    var city:String{dashboard.application?.city ?? "moscow"}
    var cityName:String{store.catalog.cities[city]?.name ?? "Москва"}
    var zones:[Zone]{store.catalog.zones.filter{$0.city==city}}
    var activeCount:Int{zones.filter{store.enabledZones[$0.id]==true}.count}
    var knownCount:Int{zones.filter{store.enabledZones[$0.id] != nil}.count}
    var selectedZone:Zone?{zones.first{$0.id==selected}}
    var center:Point{if areaFocus==nil,let p=gps.location{ return p };return store.catalog.cities[city]?.center ?? Point(55.7558,37.6173)}
    var areas:[ServiceArea]{zones.map{ServiceArea(id:$0.id,polygon:$0.polygon,enabled:store.enabledZones[$0.id],selected:$0.id==selected)}}
    var pins:[MapPin]{
        var result:[MapPin]=[]
        if online,gps.gpsReady,let p=gps.location{result.append(MapPin(id:"me",title:"Вы",point:p,symbol:"location.fill",heading:gps.heading,vehicle:dashboard.courier?.vehicle ?? "bike",moving:gps.speed>0.6))}
        if let zone=selectedZone,!zone.polygon.isEmpty{
            let p=Point(zone.polygon.map(\.lat).reduce(0,+)/Double(zone.polygon.count),zone.polygon.map(\.lon).reduce(0,+)/Double(zone.polygon.count))
            result.append(MapPin(id:"zone-"+zone.id,title:zone.name,point:p,symbol:store.enabledZones[zone.id]==true ? "checkmark":store.enabledZones[zone.id]==false ? "lock":"questionmark",orange:store.enabledZones[zone.id]==true))
        }
        return result
    }
    var body:some View{
        GeometryReader{geo in
            ZStack(alignment:.bottom){
                VeloMap(center:center,pins:pins,focusKey:focus,pick:{point in if let zone=zones.first(where:{$0.contains(point)}){withAnimation(reduceMotion ? nil:.easeInOut(duration:0.22)){selected=zone.id}}else{selected=nil}},threeD:threeD,areas:areas,bottomInset:selectedZone==nil ? 205:240,singlePinMeters:1400,areaFocus:areaFocus)
                    .ignoresSafeArea()
                VStack(spacing:9){
                    HStack(alignment:.top,spacing:9){
                        Button(action:openProfile){HStack(spacing:9){ZStack{RoundedRectangle(cornerRadius:13).fill(accent);Image(systemName:"bicycle").font(.system(size:21,weight:.bold)).foregroundStyle(.white)}.frame(width:43,height:43)
                            VStack(alignment:.leading,spacing:2){Text("Velo").font(.system(size:22,weight:.black,design:.rounded)).foregroundStyle(accent);Text(cityName).font(.caption.weight(.medium)).foregroundStyle(.secondary)}
                        }.padding(8).padding(.trailing,7).background(surface,in:RoundedRectangle(cornerRadius:19))}.buttonStyle(VeloPressStyle()).accessibilityLabel("Профиль, "+cityName)
                        Spacer(minLength:0)
                        if let score=dashboard.courier?.dispatchScore{Button(action:openProfile){VStack(spacing:2){HStack(spacing:4){Image(systemName:"star.fill").font(.caption);Text("\(score)").font(.headline.monospacedDigit())}.foregroundStyle(accent);Text("Баллы").font(.caption2).foregroundStyle(.secondary)}.padding(.horizontal,13).frame(height:59).background(surface,in:RoundedRectangle(cornerRadius:19))}.buttonStyle(VeloPressStyle())}
                    }
                    if let error=store.connectionError{ConnectionNotice(text:error).background(surface,in:RoundedRectangle(cornerRadius:15))}
                    HStack{legend;Spacer(minLength:0)}
                    Spacer(minLength:0)
                    HStack{Spacer();VStack(spacing:8){
                        MapCircleButton(icon:"square.3.layers.3d",label:threeD ? "Плоская карта":"Объёмная карта"){threeD.toggle();focus=UUID().uuidString}
                        MapCircleButton(icon:"map",label:"Все зоны"){selected=nil;areaFocus="all";focus=UUID().uuidString}
                        MapCircleButton(icon:"location.fill",label:"Моя геопозиция"){if gps.gpsReady{areaFocus=nil;selected=nil;focus=UUID().uuidString}else if online{gps.requestBackgroundPermission()}else{areaFocus="all";focus=UUID().uuidString}}
                    }}
                }.padding(.horizontal,13).padding(.top,8).padding(.bottom,selectedZone==nil ? 207:240)
                shiftDock.padding(.horizontal,12).padding(.bottom,5)
                if zonesOpen{
                    Color.black.opacity(0.23).ignoresSafeArea().onTapGesture{closeZones()}
                    zonesPanel.frame(maxHeight:min(geo.size.height*0.72,560))
                        .background(surface.ignoresSafeArea(edges:.bottom)).clipShape(TrackingSheetShape())
                        .background(alignment:.bottom){Rectangle().fill(surface).frame(height:1).ignoresSafeArea(edges:.bottom)}
                        .offset(y:max(0,sheetDrag)).transition(.move(edge:.bottom).combined(with:.opacity))
                }
            }
        }.background(appBackground)
        .onChange(of:city){_ in selected=nil;areaFocus="all";focus=UUID().uuidString}
    }
    var legend:some View{
        HStack(spacing:10){HStack(spacing:5){Circle().fill(accent).frame(width:9,height:9);Text("Открыта")};HStack(spacing:5){Circle().fill(Color.gray).frame(width:9,height:9);Text("Закрыта")};if knownCount<zones.count{HStack(spacing:5){Circle().stroke(Color.secondary,lineWidth:1).frame(width:9,height:9);Text("Нет данных")}}}
            .font(.caption2.weight(.semibold)).padding(.horizontal,10).padding(.vertical,8).background(surface,in:Capsule())
    }
    var shiftDock:some View{
        VStack(spacing:11){
            if let z=selectedZone{HStack(spacing:7){Image(systemName:store.enabledZones[z.id]==true ? "checkmark.circle.fill":"map").foregroundStyle(store.enabledZones[z.id]==true ? accent:Color.secondary);Text(z.name).font(.subheadline.bold()).lineLimit(1);Spacer();Text(zoneStatus(z)).font(.caption.weight(.medium)).foregroundStyle(.secondary);Button{selected=nil}label:{Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)}.buttonStyle(.plain)}}
            HStack(alignment:.center,spacing:10){
                VStack(alignment:.leading,spacing:3){
                    HStack(spacing:6){Circle().fill(online ? Color.green:Color.secondary).frame(width:9,height:9);Text(online ? "На линии":"Вне линии").font(.system(size:23,weight:.heavy))}
                    if online{TimelineView(.periodic(from:.now,by:1)){t in
                        let wait=max(0,Int(ceil((dashboard.courier?.pausedUntil ?? 0)/1000-t.date.timeIntervalSince1970)))
                        Text(wait>0 ? "Пауза \(String(format:"%02d:%02d",wait/60,wait%60))":gps.gpsReady ? "Ищем заказы рядом":"Ожидаем GPS").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    }}else{Text("Выйдите на смену").font(.caption).foregroundStyle(.secondary)}
                };Spacer()
                if online && !gps.active{Button("GPS"){gps.requestBackgroundPermission()}.font(.caption.bold()).foregroundStyle(accent)}
                else if online && gps.canRequestAlways{Button("Фоновый GPS"){gps.requestBackgroundPermission()}.font(.caption.bold()).foregroundStyle(accent)}
            }
            VeloButton(title:store.busy ? "Обновляем…" : online ? "Завершить смену":"На линию",icon:online ? "pause.fill":"power",secondary:online,disabled:store.busy){changeOnline(!online)}
            HStack(spacing:9){
                Button{openZones()}label:{HStack(spacing:6){Image(systemName:"map");Text(knownCount==zones.count && !zones.isEmpty ? "Зоны · \(activeCount)/\(zones.count)":"Зоны доставки").lineLimit(1);Spacer(minLength:0);Image(systemName:"chevron.up").font(.caption2)}}.buttonStyle(VeloPressStyle()).frame(maxWidth:.infinity)
                Divider().frame(height:19)
                Button(action:openHistory){HStack(spacing:6){Image(systemName:"bag");Text("Заказы");Spacer(minLength:0);Image(systemName:"chevron.right").font(.caption2)}}.buttonStyle(VeloPressStyle()).frame(maxWidth:.infinity)
            }.font(.subheadline.weight(.semibold)).foregroundStyle(.primary).padding(.horizontal,4)
        }.padding(14).background(surface,in:RoundedRectangle(cornerRadius:25)).shadow(color:.black.opacity(0.13),radius:13,y:4)
    }
    var zonesPanel:some View{
        VStack(spacing:0){
            zoneSheetHeader
            ScrollView(showsIndicators:false){
                VStack(spacing:9){
                    ForEach(zones){zone in zoneRow(zone)}
                    if knownCount<zones.count{Text("Ожидаем актуальные данные сервера").font(.caption).foregroundStyle(.secondary)}
                }.padding(.horizontal,15).padding(.bottom,18)
            }
        }.background(surface)
    }
    var zoneSheetSubtitle:String{
        let status=knownCount==zones.count ? "\(activeCount) открыто из \(zones.count)":"Обновляем зоны"
        return cityName+" · "+status
    }
    var zoneSheetHeader:some View{
        VStack(spacing:9){
            Capsule().fill(Color.secondary.opacity(0.35)).frame(width:40,height:5)
            HStack{
                VStack(alignment:.leading,spacing:3){
                    Text("Зоны доставки").font(.title2.bold())
                    Text(zoneSheetSubtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                MapCircleButton(icon:"xmark",label:"Закрыть"){closeZones()}
            }
        }.padding(15).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:6).updating($sheetDrag){value,state,_ in state=max(0,value.translation.height)}.onEnded{value in if value.predictedEndTranslation.height>85{closeZones()}})
    }
    func zoneRow(_ z:Zone)->some View{
        let status=store.enabledZones[z.id]
        let symbol=status==true ? "checkmark.circle.fill":status==false ? "lock.fill":"questionmark.circle"
        let color:Color=status==true ? accent:.secondary
        return Button{
            selected=z.id;areaFocus=z.id;focus=UUID().uuidString;closeZones()
        }label:{
            HStack(spacing:12){
                Image(systemName:symbol).font(.system(size:20,weight:.semibold)).foregroundStyle(color)
                    .frame(width:40,height:40).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:12))
                VStack(alignment:.leading,spacing:3){
                    Text(z.name).font(.subheadline.bold()).foregroundStyle(Color.primary)
                    Text(zoneStatus(z)).font(.caption).foregroundStyle(Color.secondary)
                }
                Spacer(minLength:0)
                Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(Color.secondary)
            }.padding(10).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:15))
        }.buttonStyle(VeloPressStyle())
    }
    func zoneStatus(_ zone:Zone)->String{switch store.enabledZones[zone.id]{case true?:return "Открыта";case false?:return "Закрыта";case nil:return "Нет данных"}}
    func openZones(){withAnimation(reduceMotion ? nil:.spring(response:0.35,dampingFraction:0.86)){zonesOpen=true}}
    func closeZones(){withAnimation(reduceMotion ? nil:.spring(response:0.35,dampingFraction:0.86)){zonesOpen=false}}
}

struct IncomingOffer:View{
    @EnvironmentObject var store:VeloStore
    @EnvironmentObject var gps:CourierGPS
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let order:AvailableOrder
    let accept:()->Void
    let decline:(String)->Void
    @State private var reasoning=false
    var pins:[MapPin]{
        var result=[MapPin(id:"restaurant",title:"Ресторан",point:order.restaurantPoint,symbol:"fork.knife")]
        if let d=order.destination{result.append(MapPin(id:"destination",title:"Клиент",point:d,symbol:"house.fill",orange:false))}
        if let p=gps.location{result.append(MapPin(id:"me",title:"Вы",point:p,symbol:"bicycle"))}
        return result
    }
    var body:some View{
        GeometryReader{geo in
            let sheetHeight=reasoning ? min(geo.size.height*0.72,510):min(geo.size.height*0.55,405)
            ZStack(alignment:.bottom){
                VeloMap(center:order.restaurantPoint,pins:pins,route:order.route ?? [],focusKey:order.key,threeD:false,bottomInset:sheetHeight)
                    .ignoresSafeArea()
                VStack{HStack{Label("Маршрут доставки",systemImage:"map").font(.subheadline.bold()).padding(12).background(surface,in:Capsule());Spacer()};Spacer()}
                    .padding(13).allowsHitTesting(false)
                ScrollView(showsIndicators:false){
                    VStack(alignment:.leading,spacing:14){
                        TimelineView(.periodic(from:.now,by:1)){context in
                            let seconds=max(0,Int(ceil((order.expiresAt ?? context.date.timeIntervalSince1970*1000+90_000)/1000-context.date.timeIntervalSince1970)))
                            offerContent(seconds:seconds)
                        }
                    }.padding(17)
                }.frame(maxHeight:sheetHeight)
                    .background(surface,in:RoundedRectangle(cornerRadius:27,style:.continuous))
                    .shadow(color:.black.opacity(0.18),radius:18,x:0,y:-4)
                    .padding(.horizontal,12).padding(.bottom,5)
                    .accessibilityElement(children:.contain)
                    .transition(.move(edge:.bottom).combined(with:.opacity))
            }.background(appBackground)
        }
        // The offer remains until the courier chooses an action or it expires.
    }
    func offerContent(seconds:Int)->some View{
        VStack(alignment:.leading,spacing:12){
            HStack(alignment:.top){
                VStack(alignment:.leading,spacing:4){Text("Новый заказ").font(.system(size:29,weight:.heavy));Text("№\(order.id) · \(order.city=="kazan" ? "Казань":"Москва")").font(.subheadline).foregroundStyle(.secondary)}
                Spacer()
                if order.expiresAt != nil{ZStack{Circle().stroke(accent.opacity(0.15),lineWidth:4);Circle().trim(from:0,to:CGFloat(min(90,seconds))/90).stroke(accent,style:StrokeStyle(lineWidth:4,lineCap:.round)).rotationEffect(.degrees(-90)).animation(reduceMotion ? nil:.linear(duration:0.3),value:seconds);Text(String(format:"%02d:%02d",seconds/60,seconds%60)).font(.caption.bold()).monospacedDigit()}.frame(width:53,height:53)}
            }
            VStack(alignment:.leading,spacing:10){
                routeRow("Забрать заказ",title:order.restaurant,subtitle:order.restaurantAddress,symbol:"storefront.fill")
                HStack{Rectangle().fill(accent.opacity(0.26)).frame(width:2,height:13).padding(.leading,19);Spacer();if let d=order.distance{Text(String(format:"%.1f км от ресторана",d/1000)).font(.caption.weight(.medium)).foregroundStyle(.secondary)}}
                routeRow("Доставить",title:order.address,subtitle:"Адрес клиента",symbol:"mappin.circle.fill")
            }
            if let error=store.connectionError{ConnectionNotice(text:error)}
            if seconds==0 && order.expiresAt != nil{
                ConnectionNotice(text:"Время предложения истекло. Обновляем заказы; баллы не списываются.")
                VeloButton(title:"Обновить",icon:"arrow.clockwise",disabled:store.busy){Task{await store.refresh()}}
            }else if reasoning{
                VStack(alignment:.leading,spacing:9){
                    Text("Почему не можете принять?").font(.headline)
                    Button{decline("unavailable")}label:{reasonRow("Не могу выполнить заказ",detail:"−5 баллов · пауза 3 минуты",icon:"pause.circle")}.buttonStyle(VeloPressStyle()).disabled(store.busy)
                    Button{decline("safety")}label:{reasonRow("Небезопасно продолжать",detail:"Завершить смену без списания",icon:"shield.lefthalf.filled")}.buttonStyle(VeloPressStyle()).disabled(store.busy)
                    Button{decline("technical")}label:{reasonRow("Техническая проблема",detail:"Завершить смену без списания",icon:"wrench.and.screwdriver")}.buttonStyle(VeloPressStyle()).disabled(store.busy)
                    VeloButton(title:"Назад к заказу",secondary:true,disabled:store.busy){withAnimation(reduceMotion ? nil:.easeInOut(duration:0.2)){reasoning=false}}
                }.transition(.opacity)
            }else{
                Text("Заказ закреплён за вами. Примите его, чтобы начать доставку.").font(.caption).foregroundStyle(.secondary)
                if !gps.active{VeloButton(title:"Разрешить геопозицию",icon:"location.fill",secondary:true){gps.requestBackgroundPermission()}}
                CourierSlideAction(title:"Принять заказ",disabled:!gps.active,busy:store.busy){accept()}
                if order.offerId != nil{Button{withAnimation(reduceMotion ? nil:.spring(response:0.35,dampingFraction:0.87)){reasoning=true}}label:{Text("Не могу принять").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth:.infinity).padding(.vertical,7)}.buttonStyle(.plain).disabled(store.busy)}
            }
        }
    }
    func routeRow(_ label:String,title:String,subtitle:String,symbol:String)->some View{
        HStack(alignment:.top,spacing:11){
            Image(systemName:symbol).font(.system(size:19,weight:.semibold)).foregroundStyle(accent).frame(width:40,height:40).background(accent.opacity(0.10),in:RoundedRectangle(cornerRadius:13))
            VStack(alignment:.leading,spacing:3){Text(label).font(.caption).foregroundStyle(.secondary);Text(title).font(.subheadline.bold()).lineLimit(2);Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2)};Spacer(minLength:0)
        }
    }
    func reasonRow(_ title:String,detail:String,icon:String)->some View{
        HStack(spacing:9){Image(systemName:icon).font(.title3).foregroundStyle(accent);VStack(alignment:.leading,spacing:4){Text(title).font(.subheadline.bold());Text(detail).font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}.foregroundStyle(.primary).padding(10).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:13))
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
    @State private var detailsOpen=false
    @GestureState private var detailsDrag:CGFloat=0
    var o:Order{store.dashboard?.mine.first{$0.key==initial.key} ?? initial}
    var target:Point{o.nextDestination}
    var traveling:Bool{(o.elapsed>=53 && o.elapsed<61)||(o.elapsed>=112 && o.elapsed<208)}
    var nearTarget:Bool{gps.canConfirmArrival(target)}
    var stageButton:String{switch o.elapsed{case ..<53:return "Начать движение";case ..<61:return "Я у ресторана";case ..<86:return "Войти в ресторан";case ..<112:return "Забрал заказ";case ..<208:return "Я у дома";case ..<223:return "Войти в дом";default:return "Передал заказ"}}
    var stageTitle:String{switch o.elapsed{case ..<53:return "Маршрут до ресторана";case ..<61:return "Едем в ресторан";case ..<86:return "У ресторана";case ..<112:return "Заберите заказ";case ..<208:return "Едем к клиенту";case ..<223:return "У дома";default:return "Передайте заказ"}}
    var targetTitle:String{o.elapsed<112 ? o.restaurant:o.address}
    var targetAddress:String{o.elapsed<112 ? o.restaurantAddress:addressDetails}
    var addressDetails:String{
        guard o.flat.count>=3 else{return o.flat.joined(separator:" · ")}
        return "Подъезд \(o.flat[1]) · этаж \(o.flat[2]) · кв. \(o.flat[0])"
    }
    var routePoints:[Point]{
        if let route=gps.route?.points{return route}
        if let path=o.gps?.route,let end=path.last,end.distance(target)<100{return path}
        return []
    }
    var pins:[MapPin]{
        // During the active leg, don't clutter the map with the other destination or remote road features.
        var list:[MapPin]=[]
        if o.elapsed<112 || !traveling{
            list.append(MapPin(id:"restaurant",title:"Ресторан",point:o.restaurantPoint,symbol:"fork.knife",orange:false,moving:o.elapsed>=86 && o.elapsed<112))
        }
        if let dest=o.destination,o.elapsed>=112 || !traveling{
            list.append(MapPin(id:"destination",title:"Адрес клиента",point:dest,symbol:"house.fill",moving:o.elapsed>=223))
        }
        if let p=gps.location{
            list.append(MapPin(id:"me",title:"Вы",point:p,symbol:"bicycle",heading:gps.navigationHeading,vehicle:store.dashboard?.courier?.vehicle ?? "bike",moving:gps.speed>0.6))
            let nearby=gps.roadPins.filter{$0.point.distance(p)<240}.sorted{$0.point.distance(p)<$1.point.distance(p)}
            list.append(contentsOf:nearby.prefix(6))
        }
        return list
    }
    var legDeadline:Double?{o.elapsed<112 ? o.timeline?.restaurantDueAt:o.timeline?.deliveryDueAt}
    var routeAvailable:Bool{gps.route != nil && gps.gpsReady}
    var primaryDisabled:Bool{store.busy || o.elapsed>=235 || (traveling && !nearTarget) || (o.elapsed<53 && !routeAvailable)}
    var bottomInset:CGFloat{traveling && !nearTarget ? 132:202}
    var body:some View{
        GeometryReader{geo in
            ZStack(alignment:.bottom){
                VeloMap(center:target,pins:pins,route:routePoints,focusKey:focus,follow:follow && gps.gpsReady,threeD:threeD,progressPoint:gps.gpsReady ? gps.location:nil,bottomInset:bottomInset,followsHeading:true,navigationLookAhead:traveling ? 100:0,onUserInteraction:{if follow{follow=false}})
                    .ignoresSafeArea()
                VStack(spacing:8){
                    HStack(alignment:.top,spacing:9){
                        maneuverCard
                        VStack(spacing:8){
                            MapCircleButton(icon:gps.sound ? "speaker.wave.2.fill":"speaker.slash",label:gps.sound ? "Выключить голосовые подсказки":"Включить голосовые подсказки"){gps.sound.toggle()}
                            MapCircleButton(icon:"map",label:"Показать весь маршрут"){if follow{follow=false};focus=UUID().uuidString}
                        }
                    }
                    if !gps.gpsReady{
                        if gps.active{statusPill(icon:"location.slash",text:"Ожидаем точный GPS",warning:true)}else{Button{gps.requestBackgroundPermission()}label:{statusPill(icon:"location.slash",text:"Разрешить GPS",warning:true)}.buttonStyle(.plain)}
                    }else if gps.routing{
                        statusPill(icon:"arrow.triangle.2.circlepath",text:"Обновляем маршрут",warning:false)
                    }else if gps.routeError != nil && traveling{
                        Button{gps.rebuildRoute()}label:{statusPill(icon:"arrow.clockwise",text:"Повторить построение маршрута",warning:true)}.buttonStyle(.plain)
                    }else if let notice=gps.roadNotice,traveling{
                        statusPill(icon:"trafficlight",text:notice,warning:false)
                    }
                    if gps.route?.usesVeloMaps==false{
                        statusPill(icon:"map",text:"Резервный маршрут · OSM",warning:false)
                    }
                    Spacer(minLength:0)
                }.padding(.horizontal,13).padding(.top,8)
                VStack(alignment:.trailing,spacing:10){
                    if !detailsOpen{
                        MapCircleButton(icon:follow ? "location.fill":"location",label:"Вернуться к моей геопозиции"){
                            if gps.gpsReady{follow=true;focus=UUID().uuidString}else{gps.requestBackgroundPermission()}
                        }.padding(.trailing,14)
                    }
                    bottomDock.padding(.horizontal,12).padding(.bottom,5)
                }
                .animation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.85),value:detailsOpen)
                if detailsOpen{
                    Color.black.opacity(0.28).ignoresSafeArea().onTapGesture{closeDetails()}
                        .transition(.opacity)
                    detailsPanel
                        .frame(maxHeight:min(geo.size.height*0.84,660))
                        .background{TrackingSheetShape().fill(surface).ignoresSafeArea(edges:.bottom)}
                        .clipShape(TrackingSheetShape())
                        .background(alignment:.bottom){Rectangle().fill(surface).frame(height:1).ignoresSafeArea(edges:.bottom)}
                        .shadow(color:.black.opacity(0.18),radius:20,x:0,y:-4)
                        .offset(y:max(0,detailsDrag))
                        .transition(.move(edge:.bottom).combined(with:.opacity))
                }
            }.background(appBackground)
        }
        .toolbar(.hidden,for:.navigationBar)
        .sheet(isPresented:$chat){ChatView(key:o.key,channel:"courier").environmentObject(store)}
        .onAppear{follow=traveling;gps.synchronize(store)}
        .onChange(of:gps.route?.points){_ in if !follow{focus=UUID().uuidString}}
        .onChange(of:traveling){moving in
            withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.87)){follow=moving;detailsOpen=false}
            focus=UUID().uuidString
        }
        .onChange(of:o.elapsed>=112){_ in focus=UUID().uuidString;gps.synchronize(store)}
    }
    var maneuverCard:some View{
        let cue=traveling && gps.gpsReady ? gps.cue:nil
        let title=traveling ? (cue?.title ?? (gps.routing ? "Строим маршрут":"Ожидаем маршрут")):stageTitle
        let detail=traveling ? (cue?.detail ?? (gps.gpsReady ? "Продолжаем поиск пути":"Проверьте геопозицию")):targetTitle
        return HStack(alignment:.center,spacing:12){
            Image(systemName:cue?.symbol ?? (traveling ? "location.north.fill":o.elapsed<53 ? "arrow.triangle.turn.up.right.diamond.fill":"mappin.circle.fill"))
                .font(.system(size:32,weight:.semibold)).foregroundStyle(.white)
                .frame(width:58,height:65).background(accent,in:RoundedRectangle(cornerRadius:17))
            VStack(alignment:.leading,spacing:4){
                Text(title).font(.system(size:25,weight:.heavy)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                Text(detail).font(.subheadline.weight(.semibold)).lineLimit(3).minimumScaleFactor(0.85)
            }
            Spacer(minLength:0)
        }.padding(11).frame(maxWidth:.infinity,alignment:.leading).background(surface,in:RoundedRectangle(cornerRadius:23,style:.continuous)).shadow(color:.black.opacity(0.12),radius:12,x:0,y:4)
        .accessibilityElement(children:.combine)
    }
    func statusPill(icon:String,text:String,warning:Bool)->some View{
        HStack(spacing:6){Image(systemName:icon).foregroundStyle(warning ? accent:Color.secondary);Text(text).font(.caption.weight(.semibold))}
            .padding(.horizontal,11).padding(.vertical,8).background(surface,in:Capsule()).frame(maxWidth:.infinity,alignment:.leading)
    }
    var bottomDock:some View{
        VStack(spacing:10){
            if o.elapsed<53 || traveling{
                TimelineView(.periodic(from:.now,by:10)){context in
                    estimateRow(at:context.date)
                }
            }
            if traveling && nearTarget{
                VStack(alignment:.leading,spacing:7){
                    HStack(spacing:6){Image(systemName:"mappin.circle.fill").foregroundStyle(accent);Text(o.elapsed<112 ? "Ресторан рядом":"Адрес рядом").font(.subheadline.bold());Spacer()}
                    CourierSlideAction(title:stageButton,disabled:primaryDisabled,busy:store.busy){advance()}
                }.transition(.move(edge:.bottom).combined(with:.opacity))
            }else if !traveling{
                VStack(alignment:.leading,spacing:6){
                    Text(targetTitle).font(.headline).lineLimit(2)
                    if !targetAddress.isEmpty{Text(targetAddress).font(.caption).foregroundStyle(.secondary).lineLimit(2)}
                    if o.elapsed>=223,o.flat.count>=3,!o.flat[2].isEmpty{
                        HStack(spacing:9){Image(systemName:"stairs").foregroundStyle(accent);VStack(alignment:.leading,spacing:3){Text("Этаж "+o.flat[2]+" · квартира "+o.flat[0]).font(.subheadline.bold());Text("Следуйте указанному подъезду и инструкции клиента").font(.caption2).foregroundStyle(.secondary)};Spacer()}
                    }
                    if o.elapsed<53 && !routeAvailable{Text(gps.routing ? "Подготавливаем маршрут":"Для начала движения нужен построенный маршрут и GPS.").font(.caption).foregroundStyle(.secondary)}
                    if !gps.active{VeloButton(title:"Разрешить геопозицию",icon:"location",secondary:true){gps.requestBackgroundPermission()}}
                    if let error=gps.routeError,o.elapsed<53{ConnectionNotice(text:error);VeloButton(title:"Повторить построение",icon:"arrow.clockwise",secondary:true,disabled:gps.routing || !gps.gpsReady){gps.rebuildRoute()}}
                    CourierSlideAction(title:stageButton,symbol:o.elapsed<53 ? "location.fill":"arrow.right",disabled:primaryDisabled,busy:store.busy){advance()}
                }
            }
            HStack(spacing:9){
                Button{openDetails()}label:{
                    HStack(spacing:8){Image(systemName:"list.bullet.rectangle.portrait");Text("Детали заказа").font(.subheadline.bold()).lineLimit(1);Spacer();Image(systemName:"chevron.up").font(.caption.bold())}
                        .foregroundStyle(.primary).padding(.horizontal,12).frame(height:43).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14))
                }.buttonStyle(VeloPressStyle())
                    .simultaneousGesture(DragGesture(minimumDistance:12).onEnded{v in if v.translation.height < -25 && abs(v.translation.height)>abs(v.translation.width){openDetails()}})
                Button{chat=true}label:{
                    Image(systemName:"message").font(.system(size:20,weight:.semibold)).foregroundStyle(accent).frame(width:47,height:43).background(accent.opacity(0.11),in:RoundedRectangle(cornerRadius:14))
                        .overlay(alignment:.topTrailing){let unread=store.unreadCount(o.key,"courier");if unread>0{Text(unread>99 ? "99+":"\(unread)").font(.caption2.bold()).foregroundStyle(.white).padding(5).background(accent,in:Capsule()).offset(x:2,y:-3)}}
                }.buttonStyle(VeloPressStyle()).accessibilityLabel("Написать клиенту")
            }
        }.padding(13).frame(maxWidth:.infinity).background(surface,in:RoundedRectangle(cornerRadius:25,style:.continuous))
            .shadow(color:.black.opacity(0.15),radius:14,x:0,y:4)
            .animation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.85),value:traveling && nearTarget)
    }
    func estimateRow(at date:Date)->some View{
        let estimate=gps.routeEstimate
        let arrival=estimate.map{date.addingTimeInterval(Double($0.seconds))}
        return HStack(spacing:6){
            metric(estimate.map{$0.seconds<60 ? "< 1":"\(Int(ceil(Double($0.seconds)/60)))"} ?? "—",label:"мин осталось",highlight:true)
            Divider().frame(height:31)
            metric(arrival.map{clockTime($0)} ?? "—",label:"прибытие ≈",highlight:false)
            Divider().frame(height:31)
            metric(estimate.map{formatDistance($0.meters)} ?? "—",label:"осталось",highlight:false)
        }.padding(.vertical,4).accessibilityElement(children:.combine)
    }
    func metric(_ value:String,label:String,highlight:Bool)->some View{
        VStack(spacing:3){Text(value).font(.system(size:highlight ? 28:23,weight:.heavy)).monospacedDigit().foregroundStyle(highlight ? accent:Color.primary).lineLimit(1).minimumScaleFactor(0.65)
            Text(label).font(.caption2.weight(.medium)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
        }.frame(maxWidth:.infinity)
    }
    func clockTime(_ date:Date)->String{
        let f=DateFormatter();f.locale=Locale(identifier:"ru_RU");f.timeZone=TimeZone(identifier:"Europe/Moscow");f.dateFormat="HH:mm";return f.string(from:date)
    }
    func formatDistance(_ meters:Int)->String{
        meters>=1000 ? String(format:"%.1f км",Double(meters)/1000).replacingOccurrences(of:".",with:","):"\(meters) м"
    }
    var detailsPanel:some View{
        VStack(spacing:0){
            VStack(spacing:8){
                Capsule().fill(Color.secondary.opacity(0.35)).frame(width:42,height:5)
                HStack{VStack(alignment:.leading,spacing:3){Text("Заказ №\(o.id)").font(.title2.bold());Text(stageTitle).font(.caption).foregroundStyle(.secondary)};Spacer()
                    MapCircleButton(icon:"xmark",label:"Закрыть детали"){closeDetails()}
                }
            }.padding(.horizontal,16).padding(.top,9).padding(.bottom,10).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:6).updating($detailsDrag){v,state,_ in state=max(0,v.translation.height)}.onEnded{v in if v.predictedEndTranslation.height>85{closeDetails()}})
            ScrollView(showsIndicators:false){
                VStack(alignment:.leading,spacing:14){
                    detailAddress(title:"Забрать в ресторане",address:o.restaurantAddress,subtitle:o.restaurant,symbol:"storefront.fill")
                    detailAddress(title:"Доставить клиенту",address:o.address,subtitle:addressDetails,symbol:"mappin.circle.fill")
                    if !o.how.isEmpty{Label(o.how,systemImage:o.how.contains("двер") ? "door.left.hand.closed":"person.fill").font(.subheadline.weight(.semibold))}
                    if !o.comment.isEmpty{Text(o.comment).font(.subheadline).foregroundStyle(.secondary)}
                    HStack(spacing:8){
                        DeliveryAction(title:"Написать",icon:"message",unread:store.unreadCount(o.key,"courier")){closeDetails();chat=true}
                        DeliveryAction(title:"Позвонить",icon:"phone",disabled:o.customerPhone==nil){if let phone=o.customerPhone,let url=URL(string:"tel:"+phone){UIApplication.shared.open(url)}}
                    }
                    Divider()
                    Text("Состав заказа").font(.headline)
                    ForEach(o.bag){b in Text("\(b.n) × "+(store.catalog.dish(b.d)?.name ?? b.name)).font(.subheadline)}
                    Text("Оплата: "+o.pay).font(.subheadline.bold())
                    if let deadline=legDeadline{
                        TimelineView(.periodic(from:.now,by:1)){context in
                            let seconds=Int(ceil(deadline/1000-context.date.timeIntervalSince1970))
                            HStack{Text("Плановое прибытие").font(.subheadline);Spacer();Text(clockTime(Date(timeIntervalSince1970:deadline/1000))).font(.subheadline.bold()).monospacedDigit()}
                            if traveling{Text(seconds>=0 ? "До планового времени: "+String(format:"%02d:%02d",seconds/60,seconds%60):"Позже плана: "+String(format:"%02d:%02d",abs(seconds)/60,abs(seconds)%60)).font(.caption).foregroundStyle(seconds>=0 ? Color.secondary:accent)}
                        }
                    }
                    Divider()
                    if let error=gps.routeError{ConnectionNotice(text:error)}
                    if !gps.active{VeloButton(title:"Разрешить геопозицию",icon:"location",secondary:true){gps.requestBackgroundPermission()}}
                    Button{withAnimation(reduceMotion ? nil:.easeInOut(duration:0.24)){threeD.toggle();focus=UUID().uuidString}}label:{HStack{Label("Вид карты",systemImage:"map");Spacer();Text(threeD ? "3D":"2D").font(.subheadline.bold()).foregroundStyle(accent)}}.buttonStyle(.plain)
                    Toggle("Голосовые подсказки",isOn:$gps.sound).tint(accent)
                    VeloButton(title:gps.routing ? "Строим маршрут…":"Перестроить маршрут",icon:"arrow.triangle.turn.up.right.diamond",secondary:true,disabled:gps.routing || !gps.gpsReady){gps.rebuildRoute();closeDetails()}
                    if let r=gps.route,!r.instructions.isEmpty{
                        DisclosureGroup("Все манёвры"){
                            ForEach(Array(r.instructions.enumerated()),id:\.offset){idx,s in HStack(alignment:.top,spacing:7){Text("\(idx+1).").foregroundStyle(.secondary);Text(s)}.font(.caption).frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,5)}
                        }.font(.subheadline.weight(.semibold))
                    }
                    VeloButton(title:"К списку заказов",icon:"chevron.left",secondary:true){closeDetails();onBack()}
                    Text("GPS и доставка продолжат работать.").font(.caption2).foregroundStyle(.secondary)
                }.padding(.horizontal,16).padding(.bottom,18)
            }
        }.background(surface)
    }
    func detailAddress(title:String,address:String,subtitle:String,symbol:String)->some View{
        HStack(alignment:.top,spacing:11){Image(systemName:symbol).font(.title3).foregroundStyle(accent).frame(width:39,height:39).background(accent.opacity(0.10),in:RoundedRectangle(cornerRadius:12))
            VStack(alignment:.leading,spacing:4){Text(title).font(.caption).foregroundStyle(.secondary);Text(address).font(.headline);if !subtitle.isEmpty{Text(subtitle).font(.caption).foregroundStyle(.secondary)}};Spacer(minLength:0)
        }
    }
    func toggleFollow(){
        withAnimation(reduceMotion ? nil:.easeInOut(duration:0.25)){follow.toggle();focus=UUID().uuidString}
    }
    func openDetails(){withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.85)){detailsOpen=true}}
    func closeDetails(){withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.86)){detailsOpen=false}}
    func advance(){
        guard !primaryDisabled else{return}
        Task{await store.action{
            let result:OrderResponse=try await store.api.request("courier/advance",body:["key":o.key,"expected":Int(o.elapsed)])
            store.applyCourierOrder(result.order)
            withAnimation(reduceMotion ? nil:.spring(response:0.35,dampingFraction:0.8)){follow=(result.order.elapsed>=53 && result.order.elapsed<61)||(result.order.elapsed>=112 && result.order.elapsed<208);detailsOpen=false;focus=UUID().uuidString}
            gps.synchronize(store);UINotificationFeedbackGenerator().notificationOccurred(.success)
        }}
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
