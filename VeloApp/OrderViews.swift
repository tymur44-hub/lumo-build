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
        var list=[MapPin(id:"restaurant",title:"Ресторан",point:o.restaurantPoint,symbol:"fork.knife",orange:false,moving:o.active && o.elapsed>=53 && o.elapsed<112)]
        if let d=o.destination{list.append(MapPin(id:"destination",title:"Ваш адрес",point:d,symbol:"house.fill",moving:o.active && o.elapsed>=208))}
        if o.active,let gps=o.gps{
            list.append(MapPin(id:"courier",title:"Курьер",point:gps.point,symbol:"bicycle",heading:gps.heading.map(Double.init),vehicle:o.vehicle ?? "bike"))
        }
        return list
    }
    var progressStage:Int{
        if o.completed || o.canFinish{return 3}
        if o.elapsed>=112{return 2}
        if o.elapsed>=5 || o.assigned{return 1}
        return 0
    }
    var estimatedTime:String?{
        guard gpsFresh,o.elapsed>=112,let p=o.gps?.point,let live=o.gps?.route,let projection=RouteProgress.locate(p,on:live),projection.offset<=70 else{return nil}
        let metersPerMinute:Double=o.vehicle=="walk" ? 75:(o.vehicle=="scooter" ? 210:190)
        return "~ \(max(1,Int(ceil(projection.remaining/metersPerMinute)))) мин"
    }
    var statusTitle:String{
        if o.cancelled || o.completed || o.canFinish{return o.status}
        if o.pick{return o.status}
        if o.elapsed>=208{return "Курьер у адреса"}
        if o.elapsed>=112{return "Курьер едет к вам"}
        if o.assigned{return o.status}
        return o.status
    }
    private func stops(_ h:CGFloat)->[CGFloat]{
        let low=min(max(180,h*0.25),h*0.39),middle=min(max(low+52,h*0.51),h*0.66),full=max(middle,h*0.85)
        return [low,middle,full]
    }
    private func sheetHeight(_ h:CGFloat)->CGFloat{let values=stops(h);return min(values[2],max(values[0],dragHeight ?? values[detent]))}
    private func setDetent(_ i:Int){
        let next=max(0,min(2,i));let changed=next != detent
        withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.85)){detent=next;dragHeight=nil;dragStart=nil}
        if changed{UISelectionFeedbackGenerator().selectionChanged()}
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
                if tap && !dragMoved && abs(v.translation.height)<5{setDetent(detent==2 ? 1:detent+1);return}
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
                VeloMap(center:o.destination ?? o.restaurantPoint,pins:pins,route:route,focusKey:focus,follow:follow && gpsFresh,threeD:threeD,progressPoint:gpsFresh ? o.gps?.point:nil,bottomInset:stops(geo.size.height)[1])
                    .ignoresSafeArea(edges:.bottom)
                VStack(spacing:8){
                    HStack{MapCircleButton(icon:"chevron.left",label:"Назад"){dismiss()};Spacer(minLength:8)
                        Text("Заказ №\(o.id)").font(.headline.weight(.bold)).padding(.horizontal,18).frame(height:46).background(.regularMaterial,in:Capsule());Spacer(minLength:8)
                        MapCircleButton(icon:"headphones",label:"Поддержка"){chatChannel="support"}}
                    GPSBadge(active:gpsFresh,title:gpsFresh ? "GPS онлайн":o.gps != nil ? "Последняя позиция":o.assigned ? "Ожидаем GPS":"Отслеживание")
                    Spacer(minLength:0)
                }.padding(.horizontal,14).padding(.top,10)
                if room>235{VStack(spacing:8){MapModeSwitch(threeD:$threeD);MapCircleButton(icon:follow ? "location.fill":"location",label:"Показать маршрут"){if gpsFresh{follow.toggle()}else{follow=false};focus=UUID().uuidString}}.frame(maxWidth:.infinity,alignment:.trailing).padding(.trailing,14).padding(.bottom,h+12).transition(.opacity)}
                sheet(total:geo.size.height).frame(height:h).background(surface,in:RoundedRectangle(cornerRadius:30,style:.continuous)).clipShape(RoundedRectangle(cornerRadius:30,style:.continuous)).shadow(color:.black.opacity(0.13),radius:16,x:0,y:-4)
            }.background(appBackground)
        }
        .toolbar(.hidden,for:.navigationBar)
        .onChange(of:o.gps?.route){_ in if !follow{focus=UUID().uuidString}}
        .onChange(of:o.elapsed>=112){_ in focus=UUID().uuidString}
        .sheet(isPresented:Binding(get:{chatChannel != nil},set:{if !$0{chatChannel=nil}})){if let channel=chatChannel{ChatView(key:key,channel:channel)}}
        .sheet(isPresented:$review){ReviewView(key:key,existing:o.review)}
        .confirmationDialog("Отменить заказ?",isPresented:$cancel,titleVisibility:.visible){Button("Отменить",role:.destructive){Task{await store.action{let _:OrderResponse=try await store.api.request("orders/"+key+"/cancel",body:[:])}}};Button("Оставить заказ",role:.cancel){}}
    }
    func sheet(total:CGFloat)->some View{
        VStack(spacing:0){
            VStack(alignment:.leading,spacing:9){
                Capsule().fill(Color.secondary.opacity(0.34)).frame(width:42,height:5).frame(maxWidth:.infinity).padding(.vertical,4)
                HStack(alignment:.top,spacing:8){
                    VStack(alignment:.leading,spacing:4){Text(statusTitle).font(.system(size:24,weight:.heavy)).lineLimit(2).minimumScaleFactor(0.70);Text(o.pick ? o.restaurantAddress:o.address).font(.subheadline).lineLimit(1).foregroundStyle(.secondary)}
                    Spacer(minLength:1)
                    if let eta=estimatedTime{Text(eta).font(.subheadline.bold()).monospacedDigit().foregroundStyle(.white).padding(.horizontal,10).padding(.vertical,9).background(accent,in:Capsule())}
                    else{Image(systemName:detent==2 ? "chevron.down":"chevron.up").font(.caption.bold()).foregroundStyle(.secondary).padding(.top,8)}
                }
                if !o.cancelled{timeline.padding(.vertical,6)}
            }.padding(.horizontal,19).padding(.top,8).padding(.bottom,6).frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
                .gesture(drag(total,tap:true)).accessibilityElement(children:.combine).accessibilityAddTraits(.isButton).accessibilityLabel("\(statusTitle). Высота панели. Перетащите или измените положение.").accessibilityAdjustableAction{direction in switch direction{case .increment:setDetent(detent+1);case .decrement:setDetent(detent-1);@unknown default:break}}
            ScrollView(showsIndicators:false){
                VStack(alignment:.leading,spacing:13){
                    if o.active && !o.canFinish && !o.pick{Divider().opacity(0.7);courierRow}
                    Divider().opacity(0.7)
                    if detent<2{SheetMemoRow(title:"Состав заказа",icon:"bag"){setDetent(2)};SheetMemoRow(title:"Поддержка",icon:"headphones"){chatChannel="support"}}
                    details
                }.padding(.horizontal,18).padding(.top,6).padding(.bottom,22)
            }.scrollDisabled(detent != 2 || dragStart != nil)
                .simultaneousGesture(drag(total,minimum:8),including:detent==2 ? .none:.all)
        }
    }
    var timeline:some View{
        let titles=["Принят","Готовим","В пути","Доставка"]
        return VStack(spacing:5){
            HStack(spacing:0){
                ForEach(0..<4){i in
                    VStack(spacing:0){
                        HStack(spacing:0){
                            if i>0{Capsule().fill(i<=progressStage ? accent:Color.secondary.opacity(0.18)).frame(height:3)}
                            else{Color.clear.frame(height:3)}
                            ZStack{
                                Circle().fill(i<=progressStage ? accent:Color(uiColor:.tertiarySystemFill)).frame(width:23,height:23)
                                Image(systemName:i<=progressStage ? "checkmark":"circle").font(.system(size:i<=progressStage ? 11:10,weight:.bold)).foregroundStyle(i<=progressStage ? Color.white:Color.secondary)
                            }
                            if i<3{Capsule().fill(i<progressStage ? accent:Color.secondary.opacity(0.18)).frame(height:3)}
                            else{Color.clear.frame(height:3)}
                        }
                        Text(titles[i]).font(.caption2.weight(i==progressStage ? .bold:.medium)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(i==progressStage ? Color.primary:Color.secondary).padding(.top,5)
                    }.frame(maxWidth:.infinity)
                }
            }
        }.animation(reduceMotion ? nil:.easeInOut(duration:0.35),value:progressStage)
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
                DeliveryAction(title:"Написать",icon:"message",disabled:!o.assigned){chatChannel="courier"}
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
    func refresh()async{do{let r:MessagesResponse=try await store.api.request("orders/"+key+"/messages?channel="+channel);messages=r.messages;error=nil}catch{self.error=error.localizedDescription}}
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
