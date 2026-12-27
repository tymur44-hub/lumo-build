import SwiftUI
import UIKit

struct OrderRow:View{let order:Order
    var body:some View{VeloCard{HStack(spacing:12){ImageTile(asset:"d\(order.r%12).webp").frame(width:64,height:64).clipShape(RoundedRectangle(cornerRadius:15));VStack(alignment:.leading,spacing:4){Text(order.restaurant).font(.headline).foregroundStyle(.primary);Text("№\(order.id) · "+order.status).font(.caption).foregroundStyle(order.cancelled ? Color.secondary:accent);Text(Date(timeIntervalSince1970:order.created/1000),format:.dateTime.day().month(.abbreviated).hour().minute()).font(.caption2).foregroundStyle(.secondary)};Spacer(minLength:4);Text(rub(order.total)).font(.subheadline.bold()).foregroundStyle(.primary);Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}}}
}
struct OrdersView:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    var showBack=false
    @State private var section=0;@State private var selected:Order?
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:15){
        if showBack{VeloScreenHeader(title:"Заказы",icon:"chevron.left",action:{dismiss()})}else{VeloScreenHeader(title:"Заказы")}
        if !store.signedIn{LoginCard()}else{
            VeloSegments(labels:["Текущие","История"],selection:$section)
            if let message=store.connectionError{ConnectionNotice(text:message)}
            let active=store.orders.filter{$0.active},history=store.orders.filter{!$0.active}
            if section==0{
                if active.isEmpty{EmptyVelo(symbol:"bag",title:"Нет активных заказов",detail:"Здесь можно отслеживать доставку в реальном времени.")}
                ForEach(active){o in currentCard(o)}
                if !history.isEmpty{HStack{Text("История заказов").font(.title2.bold());Spacer();Button("Все"){withAnimation{section=1}}.font(.subheadline.bold()).foregroundStyle(accent)};ForEach(Array(history.prefix(3))){o in orderButton(o)}}
            }else{if history.isEmpty{EmptyVelo(symbol:"clock",title:"История заказов пуста",detail:"Завершённые заказы появятся здесь.")};ForEach(history){o in orderButton(o)}}
        }
    }.padding(17)}.background(appBackground).toolbar(.hidden,for:.navigationBar).refreshable{await store.refresh()}.fullScreenCover(item:$selected){o in NavigationStack{TrackingView(key:o.key,initial:o)}}}
    func orderButton(_ o:Order)->some View{Button{selected=o}label:{OrderRow(order:o)}.buttonStyle(VeloPressStyle())}
    func currentCard(_ o:Order)->some View{
        var pins=[MapPin(id:"restaurant",title:"Ресторан",point:o.restaurantPoint,symbol:"fork.knife")]
        if let d=o.destination{pins.append(MapPin(id:"destination",title:"Адрес",point:d,symbol:"house.fill"))};if let gps=o.gps{pins.append(MapPin(id:"courier",title:"Курьер",point:gps.point,symbol:"bicycle",heading:gps.heading.map(Double.init),vehicle:o.vehicle ?? "bike"))}
        let route=o.gps?.route ?? (o.assigned && o.elapsed<112 ? []:o.route ?? [])
        return VStack(alignment:.leading,spacing:11){HStack{Text("Заказ №\(o.id)").font(.title2.bold());Spacer();if o.gps != nil{GPSBadge(active:Date().timeIntervalSince1970*1000-(o.gps?.recorded ?? 0)<35_000,title:"GPS")}};Text(o.status).font(.subheadline).foregroundStyle(.secondary)
            if !o.pick{VeloMap(center:o.destination ?? o.restaurantPoint,pins:pins,route:route,focusKey:o.key,threeD:true,progressPoint:o.gps?.point).frame(height:164).clipShape(RoundedRectangle(cornerRadius:17)).allowsHitTesting(false)}else{ImageTile(asset:"d\(o.r%12).webp").frame(height:145).clipShape(RoundedRectangle(cornerRadius:17))}
            VeloButton(title:o.canFinish ? "Открыть заказ":"Отследить",icon:o.pick ? "bag":"mappin.circle.fill"){selected=o}
        }.padding(12).background(surface,in:RoundedRectangle(cornerRadius:23))
    }
}
// A sheet that reaches the home-indicator area has square bottom corners.
struct TrackingSheetShape:Shape{
    func path(in rect:CGRect)->Path{Path(UIBezierPath(roundedRect:rect,byRoundingCorners:[.topLeft,.topRight],cornerRadii:CGSize(width:29,height:29)).cgPath)}
}
struct TrackingView:View {
    @EnvironmentObject var store:VeloStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let key:String;let initial:Order
    @State private var follow=false
    @State private var threeD=true
    @State private var detent=1
    @State private var dragHeight:CGFloat?
    @State private var dragStart:CGFloat?
    @State private var dragMoved=false
    @State private var chatChannel:String?
    @State private var cancel=false
    @State private var review=false
    @State private var focus="initial"
    @State private var planExpanded=false
    @State private var sceneEvent:Int?
    @State private var roadPins:[MapPin]=[]
    var o:Order{store.orders.first{$0.key==key} ?? initial}
    var gpsFresh:Bool{
        guard o.active,let gps=o.gps else{return false}
        let age=Date().timeIntervalSince1970*1000-gps.recorded
        return age>=0 && age<35_000
    }
    var route:[Point]{
        if let live=o.gps?.route,!live.isEmpty{return live}
        // While the courier approaches the restaurant, avoid rendering the delivery route as the courier's actual approach.
        if o.assigned && o.elapsed<112{return []}
        return o.route ?? []
    }
    var pins:[MapPin]{
        var list=[MapPin(id:"restaurant",title:"Ресторан",point:o.restaurantPoint,symbol:"fork.knife",orange:false,moving:o.active && o.elapsed>=86 && o.elapsed<112)]
        if let d=o.destination{list.append(MapPin(id:"destination",title:"Ваш адрес",point:d,symbol:"house.fill",moving:o.active && o.elapsed>=223))}
        if o.active,let gps=o.gps{
            list.append(MapPin(id:"courier",title:"Курьер",point:gps.point,symbol:"bicycle",heading:gps.heading.map(Double.init),vehicle:o.vehicle ?? "bike"))
        }
        return list+roadPins
    }
    var progressStage:Int{
        if o.elapsed>=112 && !o.pick || o.completed{return 3}
        if o.timeline?.readyAt != nil || o.pick && o.elapsed>=14{return 2}
        if o.timeline?.startedAt != nil || o.pick && o.elapsed>=5{return 1}
        if o.timeline==nil && o.assigned{return 1}
        return 0
    }
    var estimatedTime:String?{
        guard o.active,!o.canFinish,let eta=o.timeline?.delivery else{return nil}
        return timeLabel(eta)
    }
    func timeLabel(_ ms:Double)->String{
        let f=DateFormatter();f.locale=Locale(identifier:"ru_RU");f.timeZone=TimeZone(identifier:"Europe/Moscow");f.dateFormat="HH:mm"
        return f.string(from:Date(timeIntervalSince1970:ms/1000))
    }
    var statusTitle:String{
        if o.cancelled || o.completed || o.canFinish{return o.status}
        if o.pick{return o.status}
        if o.elapsed>=223{return "Курьер вошёл в дом"}
        if o.elapsed>=208{return "Курьер у адреса"}
        if o.elapsed>=112{return "Курьер едет к вам"}
        if o.timeline?.readyAt != nil{return "Заказ собран"}
        if o.timeline?.startedAt != nil{return "Готовим заказ"}
        return o.status
    }
    private func stops(_ h:CGFloat)->[CGFloat]{
        let low=min(148,max(118,h*0.29)),middle=min(max(low+100,h*0.51),h*0.66),full=max(middle,h*0.85)
        return [low,middle,full]
    }
    private func sheetHeight(_ h:CGFloat)->CGFloat{let values=stops(h);return min(values[2],max(values[0],dragHeight ?? values[detent]))}
    private func setDetent(_ i:Int){
        let next=max(0,min(2,i));let changed=next != detent
        withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.85)){detent=next;dragHeight=nil;dragStart=nil;if next==0{planExpanded=false}}
        if changed{if next != 2{focus=UUID().uuidString};UISelectionFeedbackGenerator().selectionChanged()}
    }
    // Global coordinates keep translation stable as the sheet itself moves. No
    // spring or implicit animation is applied while the finger is on the screen.
    private func drag(_ height:CGFloat,minimum:CGFloat=0,tap:Bool=false)->some Gesture{
        DragGesture(minimumDistance:minimum,coordinateSpace:.global)
            .onChanged{v in
                let points=stops(height)
                if dragStart==nil{dragStart=dragHeight ?? points[detent];dragMoved=false}
                if abs(v.translation.height)>4{dragMoved=true}
                var t=Transaction(animation:nil);t.disablesAnimations=true
                withTransaction(t){dragHeight=min(points[2],max(points[0],(dragStart ?? points[detent])-v.translation.height))}
            }
            .onEnded{v in
                let points=stops(height),current=dragHeight ?? points[detent]
                if tap && !dragMoved && abs(v.translation.height)<5{if detent==0{setDetent(1)}else if detent==2{setDetent(1)}else{planExpanded=true;setDetent(2)};return}
                let momentum=max(-95,min(95,v.predictedEndTranslation.height-v.translation.height))
                let projected=min(points[2],max(points[0],current-momentum*0.55))
                let next=points.indices.min(by:{abs(points[$0]-projected)<abs(points[$1]-projected)}) ?? detent
                setDetent(next)
            }
    }
    var body:some View{
        GeometryReader{geo in
            let h=sheetHeight(geo.size.height),room=geo.size.height-h
            ZStack(alignment:.bottom){
                VeloMap(center:o.destination ?? o.restaurantPoint,pins:pins,route:route,focusKey:focus,follow:follow && gpsFresh,threeD:threeD,progressPoint:gpsFresh ? o.gps?.point:nil,bottomInset:stops(geo.size.height)[min(detent,1)])
                VStack(spacing:8){
                    HStack{MapCircleButton(icon:"chevron.left",label:"Назад"){dismiss()};Spacer(minLength:8)
                        Text("Заказ №\(o.id)").font(.headline.weight(.bold)).padding(.horizontal,18).frame(height:46).background(.regularMaterial,in:Capsule());Spacer(minLength:8)
                        MapCircleButton(icon:"headphones",label:"Поддержка"){chatChannel="support"}}
                    GPSBadge(active:gpsFresh,title:gpsFresh ? "GPS онлайн":o.gps != nil ? "Последняя позиция":o.assigned ? "Ожидаем GPS":"Отслеживание")
                    Spacer(minLength:0)
                }.padding(.horizontal,14).padding(.top,10)
                if room>235{VStack(spacing:8){MapModeSwitch(threeD:$threeD);MapCircleButton(icon:follow ? "location.fill":"location",label:"Показать маршрут"){if gpsFresh{follow.toggle()}else{follow=false};focus=UUID().uuidString}}.frame(maxWidth:.infinity,alignment:.trailing).padding(.trailing,14).padding(.bottom,h+12).transition(.opacity)}
                if let event=sceneEvent,room>140,!reduceMotion{
                    DeliveryMilestone(event:event).frame(width:190,height:128).padding(.bottom,h+18).transition(.scale.combined(with:.opacity)).allowsHitTesting(false)
                }
                Rectangle().fill(surface).frame(height:geo.safeAreaInsets.bottom+2).offset(y:geo.safeAreaInsets.bottom).allowsHitTesting(false)
                sheet(total:geo.size.height,height:h)
                    .frame(height:h,alignment:.top)
                    .clipShape(TrackingSheetShape())
                    .background {
                        TrackingSheetShape().fill(surface).ignoresSafeArea(edges:.bottom)
                    }
                    .shadow(color:.black.opacity(0.13),radius:16,x:0,y:-4)

            }.background(surface.ignoresSafeArea(edges:.bottom))
        }
        .toolbar(.hidden,for:.navigationBar)
        .task(id:route){roadPins=[];let features=await RoadInfrastructure.pins(on:route);if !Task.isCancelled{roadPins=features}}
        .onChange(of:o.gps?.route){_ in if !follow{focus=UUID().uuidString}}
        .onChange(of:o.elapsed>=112){_ in focus=UUID().uuidString}
        .onChange(of:o.elapsed){old in
            guard !o.pick,!o.cancelled else{return}
            let event=Int(old)
            if [86,112,223,235].contains(event){withAnimation(.spring(response:0.35,dampingFraction:0.8)){sceneEvent=event}}
        }
        .task(id:sceneEvent){if sceneEvent != nil{try? await Task.sleep(nanoseconds:3_100_000_000);if !Task.isCancelled{withAnimation(.easeOut(duration:0.25)){sceneEvent=nil}}}}
        .sheet(isPresented:Binding(get:{chatChannel != nil},set:{if !$0{chatChannel=nil}})){if let channel=chatChannel{ChatView(key:key,channel:channel)}}
        .sheet(isPresented:$review){ReviewView(key:key,existing:o.review)}
        .confirmationDialog("Отменить заказ?",isPresented:$cancel,titleVisibility:.visible){Button("Отменить",role:.destructive){Task{await store.action{let _:OrderResponse=try await store.api.request("orders/"+key+"/cancel",body:[:])}}};Button("Оставить заказ",role:.cancel){}}
    }
    func sheet(total:CGFloat,height:CGFloat)->some View{
        let points=stops(total)
        let expand=max(0,min(1,(height-points[0])/max(1,points[1]-points[0])))
        return VStack(spacing:0){
            VStack(alignment:.leading,spacing:9){
                Capsule().fill(Color.secondary.opacity(0.34)).frame(width:42,height:5).frame(maxWidth:.infinity).padding(.vertical,4)
                HStack(alignment:.top,spacing:8){
                    if !o.cancelled{progressRing.frame(width:61,height:61)}
                    VStack(alignment:.leading,spacing:4){Text(statusTitle).font(.system(size:detent==0 ? 21:24,weight:.heavy)).lineLimit(2).minimumScaleFactor(0.70);Text(o.pick ? o.restaurantAddress:o.address).font(.subheadline).lineLimit(1).foregroundStyle(.secondary)}
                    Spacer(minLength:1)
                    if let eta=estimatedTime{VStack(spacing:1){Text("Примерно").font(.system(size:9,weight:.medium));Text(eta).font(.subheadline.bold()).monospacedDigit()}.foregroundStyle(.white).padding(.horizontal,10).padding(.vertical,7).background(accent,in:RoundedRectangle(cornerRadius:14))}
                    else{Image(systemName:detent==2 ? "chevron.down":"chevron.up").font(.caption.bold()).foregroundStyle(.secondary).padding(.top,8)}
                }
                
            }.padding(.horizontal,19).padding(.top,8).padding(.bottom,6).frame(maxWidth:.infinity,alignment:.leading).fixedSize(horizontal:false,vertical:true).contentShape(Rectangle())
                .gesture(drag(total,tap:true)).accessibilityElement(children:.combine).accessibilityAddTraits(.isButton).accessibilityLabel("\(statusTitle). Высота панели. Перетащите или измените положение.").accessibilityAdjustableAction{direction in switch direction{case .increment:setDetent(detent+1);case .decrement:setDetent(detent-1);@unknown default:break}}
            ZStack(alignment:.top){
                ScrollView(showsIndicators:false){
                VStack(alignment:.leading,spacing:13){
                    if !o.cancelled{
                        Button{withAnimation(.spring(response:0.35,dampingFraction:0.85)){planExpanded.toggle()};if planExpanded{setDetent(2)}}label:{HStack{Image(systemName:"clock");Text("Этапы и время заказа");Spacer();Image(systemName:planExpanded ? "chevron.up":"chevron.down")}.font(.subheadline.weight(.semibold)).foregroundStyle(accent).padding(.vertical,9)}.buttonStyle(.plain)
                        if planExpanded{timeline}
                        if o.timeline?.delayed==true{ConnectionNotice(text:"Извините, немного опаздываем. Обновили ожидаемое время доставки.")}
                        if let problem=o.timeline?.problem{ConnectionNotice(text:problem)}
                    }
                    if o.active && !o.canFinish && !o.pick{Divider().opacity(0.7);courierRow}
                    Divider().opacity(0.7)
                    if detent<2{
                        SheetMemoRow(title:"Состав заказа · "+rub(o.total),icon:"bag"){setDetent(2)}
                        SheetMemoRow(title:"Поддержка",icon:"headphones"){chatChannel="support"}
                    }else{details}
                }.padding(.horizontal,18).padding(.top,6).padding(.bottom,22)
                }.scrollDisabled(detent != 2 || dragStart != nil)
                    .opacity(Double(expand)).allowsHitTesting(detent != 0 || dragStart != nil)
                    .accessibilityHidden(detent==0)
                    .simultaneousGesture(drag(total,minimum:8),including:detent==2 ? .none:.all)
                Button{setDetent(1)}label:{
                    HStack(spacing:8){Image(systemName:"chevron.up").font(.caption.bold());Text("Подробнее о заказе").font(.subheadline.weight(.semibold));Spacer();Image(systemName:"arrow.up.right").font(.caption.bold())}
                        .foregroundStyle(accent).padding(.horizontal,20).frame(height:39)
                }.buttonStyle(.plain).opacity(Double(1-expand)).allowsHitTesting(detent==0 && dragStart==nil).accessibilityHidden(detent != 0)
            }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.top).clipped()
        }
        .background(surface)
    }
    var progressRing:some View{
        ZStack{
            ForEach(0..<4){i in
                Circle().trim(from:Double(i)/4+0.014,to:Double(i+1)/4-0.014)
                    .stroke(i<=progressStage ? accent:Color.secondary.opacity(0.17),style:StrokeStyle(lineWidth:5,lineCap:.round))
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName:o.completed || o.canFinish ? "checkmark": ["bag.badge.plus","flame.fill","takeoutbag.and.cup.and.straw.fill","bicycle"][progressStage])
                .font(.system(size:25,weight:.semibold)).foregroundStyle(accent).id(progressStage)
                .transition(.scale.combined(with:.opacity))
        }.animation(reduceMotion ? nil:.spring(response:0.4,dampingFraction:0.75),value:progressStage)
    }
    var timeline:some View{
        let t=o.timeline
        let rows:[(String,Double?,Double?)]=[
            ("Заказ создан",o.created,nil),("Курьер найден",t?.assignedAt,nil),
            ("Начало приготовления",t?.startedAt,t?.plannedStart),("Курьер у ресторана",t?.arrivedRestaurantAt,t?.restaurantArrival),
            ("Заказ готов",t?.readyAt,t?.plannedReady),("Заказ у курьера",t?.pickedAt,t?.pickup),
            ("Доставка",t?.deliveredAt,t?.delivery)]
        return VStack(alignment:.leading,spacing:11){
            if !o.assigned && !o.pick{Text("Сначала найдём курьера, затем ресторан начнёт готовить, чтобы заказ приехал тёплым.").font(.caption).foregroundStyle(.secondary)}
            ForEach(Array(rows.enumerated()),id:\.offset){_,row in
                HStack(spacing:9){Image(systemName:row.1 != nil ? "checkmark.circle.fill":"circle").foregroundStyle(row.1 != nil ? accent:Color.secondary)
                    Text(row.0).font(.subheadline);Spacer()
                    if let at=row.1{Text(timeLabel(at)).font(.caption.bold()).monospacedDigit()}
                    else if let at=row.2{Text("≈ "+timeLabel(at)).font(.caption).monospacedDigit().foregroundStyle(.secondary)}
                    else{Text("—").foregroundStyle(.secondary)}
                }
            }
            Text("Время приблизительное, обновляется по маршруту и готовности заказа.").font(.caption2).foregroundStyle(.secondary)
        }.padding(12).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:17))
    }
    var courierRow:some View{
        VStack(alignment:.leading,spacing:10){
            HStack(spacing:10){
                Image(systemName:o.assigned ? "person.crop.circle.fill":"bicycle").font(.system(size:42,weight:.light)).foregroundStyle(accent).frame(width:46,height:46)
                VStack(alignment:.leading,spacing:3){
                    Text(o.assigned ? (o.courier ?? "Курьер"):"Ищем курьера").font(.headline).lineLimit(1)
                    Text(o.assigned ? gpsFresh ? "Ваш курьер · GPS онлайн":"Ваш курьер · ожидаем GPS":"Сообщим, когда он найдётся").font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
            }
            HStack(spacing:8){
                DeliveryAction(title:"Написать",icon:"message",disabled:!o.assigned,unread:store.unreadCount(key,"courier")){chatChannel="courier"}
                DeliveryAction(title:"Позвонить",icon:"phone",disabled:o.courierPhone==nil){if let phone=o.courierPhone,let u=URL(string:"tel:"+phone){UIApplication.shared.open(u)}}
            }
        }
    }
    var details:some View{
        VStack(alignment:.leading,spacing:12){
            Divider()
            Label(o.restaurantAddress,systemImage:"storefront").font(.subheadline)
            Label(o.address,systemImage:"mappin.circle.fill").font(.subheadline.weight(.semibold))
            if o.flat.count>=3{Text("Кв. \(o.flat[0]) · подъезд \(o.flat[1]) · этаж \(o.flat[2])").font(.caption).foregroundStyle(.secondary)}else if !o.flat.isEmpty{Text(o.flat.joined(separator:" · ")).font(.caption).foregroundStyle(.secondary)}
            Text(o.how).font(.subheadline)
            if !o.comment.isEmpty{Text(o.comment).font(.caption).foregroundStyle(.secondary)}
            Divider()
            Text("Состав заказа").font(.title3.bold())
            ForEach(o.bag){b in HStack(spacing:10){ImageTile(asset:"d\(b.d).webp").frame(width:45,height:45).clipShape(RoundedRectangle(cornerRadius:10));VStack(alignment:.leading,spacing:2){Text(store.catalog.dish(b.d)?.name ?? b.name).fontWeight(.medium);Text("\(b.n) шт.").font(.caption).foregroundStyle(.secondary)};Spacer();Text(rub(b.n*b.price)).fontWeight(.semibold)}.font(.subheadline)}
            Divider()
            HStack{Text("Итого").font(.headline);Spacer();Text(rub(o.total)).font(.title3.bold())}
            if o.active && !o.canFinish{SheetMemoRow(title:"Поддержка",icon:"headphones"){chatChannel="support"};VeloButton(title:"Отменить заказ",secondary:true){cancel=true}}
            if o.canFinish{VeloButton(title:"Подтвердить получение",icon:"checkmark.circle"){Task{await store.action{let _:OrderResponse=try await store.api.request("orders/"+key+"/finish",body:[:])}}}}
            if o.completed{VeloButton(title:o.review==nil ? "Оценить доставку":"Ваша оценка: \(o.review?.stars ?? 0) ★",icon:"star",secondary:true){review=true}}
        }
    }
}
struct ChatView:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    let key:String;let channel:String
    @State private var messages:[Message]=[]
    @State private var value=""
    @State private var error:String?
    @State private var sending=false
    var order:Order?{store.orders.first{$0.key==key} ?? store.dashboard?.mine.first{$0.key==key}}
    var body:some View{NavigationStack{
        VStack(spacing:8){
            VeloScreenHeader(title:channel=="support" ? "Поддержка":"Переписка",icon:"xmark",action:{dismiss()}).padding(.horizontal,16)
            if let o=order{HStack(spacing:11){ImageTile(asset:"d\(o.r%12).webp").frame(width:58,height:58).clipShape(RoundedRectangle(cornerRadius:13));VStack(alignment:.leading,spacing:4){Text("Заказ №\(o.id)").font(.headline);Text(o.status).font(.subheadline).foregroundStyle(.secondary)};Spacer();Text(rub(o.total)).font(.subheadline.bold())}.padding(11).background(surface,in:RoundedRectangle(cornerRadius:20)).padding(.horizontal,16)}
            if let e=error{ConnectionNotice(text:e).padding(.horizontal,16)}
            ScrollViewReader{proxy in ScrollView{LazyVStack(spacing:12){if messages.isEmpty{EmptyVelo(symbol:channel=="support" ? "headphones":"message",title:"Начните диалог",detail:"Сообщения появятся здесь.")};ForEach(messages){m in HStack(alignment:.bottom,spacing:7){if m.mine{Spacer(minLength:40)}else{Image(systemName:channel=="support" ? "headphones":"person.crop.circle.fill").font(.system(size:20,weight:.medium)).foregroundStyle(accent).frame(width:31,height:31).background(surface,in:Circle())};VStack(alignment:.leading,spacing:5){if !m.mine{Text(m.from).font(.caption.bold()).foregroundStyle(accent)};Text(m.text).font(.body).foregroundStyle(.primary);Text(Date(timeIntervalSince1970:m.created/1000),style:.time).font(.caption2).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.trailing)}.padding(12).background(m.mine ? accent.opacity(0.17):surface,in:RoundedRectangle(cornerRadius:19));if !m.mine{Spacer(minLength:40)}}.id(m.id)}}.padding(16)}.onAppear{if let id=messages.last?.id{proxy.scrollTo(id,anchor:.bottom)}}.onChange(of:messages.count){_ in if let id=messages.last?.id{withAnimation(.easeInOut(duration:0.22)){proxy.scrollTo(id,anchor:.bottom)}}}}
            HStack(spacing:9){TextField("Сообщение",text:$value,axis:.vertical).lineLimit(1...4).padding(13).background(Color(uiColor:.tertiarySystemFill),in:Capsule());Button{Task{await send()}}label:{Image(systemName:"paperplane.fill").font(.system(size:18,weight:.bold)).foregroundStyle(.white).frame(width:46,height:46).background(accent,in:Circle())}.buttonStyle(VeloPressStyle()).disabled(value.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || sending)}.padding(12).background(surface,in:RoundedRectangle(cornerRadius:24)).padding(.horizontal,10)
        }.background(appBackground).toolbar(.hidden,for:.navigationBar)
        .task{while !Task.isCancelled{await refresh();do{try await Task.sleep(nanoseconds:2_500_000_000)}catch{break}}}
    }}
    func refresh()async{do{let r:MessagesResponse=try await store.api.request("orders/"+key+"/messages?channel="+channel);messages=r.messages;store.updateUnread(key,channel,r.unread ?? 0);if (r.unread ?? 0)>0,let last=r.messages.last?.id,!Task.isCancelled{let read:MessagesResponse=try await store.api.request("orders/"+key+"/messages",body:["channel":channel,"readThrough":last]);store.updateUnread(key,channel,read.unread ?? 0)};error=nil}catch{self.error=error.localizedDescription}}
    func send()async{guard !sending else{return};let text=value.trimmingCharacters(in:.whitespacesAndNewlines);guard !text.isEmpty else{return};sending=true;defer{sending=false};do{let r:MessagesResponse=try await store.api.request("orders/"+key+"/messages",body:["channel":channel,"text":String(text.prefix(500))]);messages=r.messages;value="";error=nil}catch{self.error=error.localizedDescription}}
}
struct ReviewView:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    let key:String;let existing:Review?
    @State private var stars=5
    @State private var text=""
    @State private var saving=false
    var body:some View{VStack(spacing:18){Text("Как прошла доставка?").font(.title2.bold());HStack{ForEach(1...5,id:\.self){i in Button{stars=i}label:{Image(systemName:i<=stars ? "star.fill":"star").font(.system(size:34)).foregroundStyle(accent)}}};VeloField(title:"Ваш отзыв",text:$text,placeholder:"Что понравилось?");VeloButton(title:"Сохранить оценку",disabled:saving){Task{saving=true;defer{saving=false};do{let _:OrderResponse=try await store.api.request("orders/"+key+"/review",body:["stars":stars,"review":String(text.prefix(500)),"tags":[]]);await store.refresh();dismiss()}catch{store.error=error.localizedDescription}}};Spacer()}.padding(20).onAppear{if let r=existing{stars=r.stars;text=r.review}}.presentationDetents([.medium,.large])}
}
