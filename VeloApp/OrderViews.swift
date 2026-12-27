import SwiftUI
import UIKit

struct OrderRow:View{let order:Order
    var body:some View{VeloCard{HStack(spacing:12){ImageTile(asset:"d\(order.r%12).webp").frame(width:66,height:66).clipShape(RoundedRectangle(cornerRadius:15));VStack(alignment:.leading,spacing:4){Text(order.restaurant).font(.headline);Text("№\(order.id) · "+order.status).font(.subheadline).foregroundStyle(order.cancelled ? Color.secondary:accent);Text(rub(order.total)).font(.subheadline.bold())};Spacer();Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}}}
}
struct OrdersView:View {
    @EnvironmentObject var store:VeloStore
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:15){Text("Заказы").font(.largeTitle.bold());if !store.signedIn{LoginCard()}else{
        if store.orders.isEmpty{EmptyVelo(symbol:"receipt",title:"Заказов пока нет",detail:"Здесь будут текущие и завершённые заказы.")}
        if let message=store.connectionError{ConnectionNotice(text:message)}
        let active=store.orders.filter{$0.active};let history=store.orders.filter{!$0.active}
        if !active.isEmpty{Text("Сейчас").font(.title2.bold());ForEach(active){o in NavigationLink{TrackingView(key:o.key,initial:o)}label:{OrderRow(order:o)}.buttonStyle(.plain)}}
        if !history.isEmpty{Text("История").font(.title2.bold());ForEach(history){o in NavigationLink{TrackingView(key:o.key,initial:o)}label:{OrderRow(order:o)}.buttonStyle(.plain)}}
    }}.padding(17)}.refreshable{await store.refresh()}}
}
struct TrackingView:View {
    @EnvironmentObject var store:VeloStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let key:String;let initial:Order
    @State private var follow=false
    @State private var threeD=true
    @State private var expanded=false
    @GestureState private var sheetDrag:CGFloat=0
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
    private func sheetHeight(_ height:CGFloat)->CGFloat{
        let collapsed=min(height*0.52,405)
        let full=max(collapsed,height*0.87)
        return max(collapsed,min(full,(expanded ? full:collapsed)-sheetDrag))
    }
    var body:some View{
        GeometryReader{geo in
            let h=sheetHeight(geo.size.height)
            ZStack(alignment:.bottom){
                VeloMap(center:o.destination ?? o.restaurantPoint,pins:pins,route:route,focusKey:focus,follow:follow && gpsFresh,threeD:threeD,progressPoint:gpsFresh ? o.gps?.point:nil,bottomInset:h)
                    .ignoresSafeArea(edges:.bottom)
                VStack(spacing:9){
                    HStack{
                        MapCircleButton(icon:"chevron.left",label:"Назад"){dismiss()}
                        Spacer(minLength:8)
                        Text("Заказ №\(o.id)").font(.headline.weight(.bold)).padding(.horizontal,18).frame(height:46).background(.regularMaterial,in:Capsule())
                        Spacer(minLength:8)
                        MapCircleButton(icon:"headphones",label:"Поддержка"){chatChannel="support"}
                    }
                    GPSBadge(active:gpsFresh,title:gpsFresh ? "GPS онлайн":o.gps != nil ? "Последняя позиция":o.assigned ? "Ожидаем GPS":"Отслеживание")
                    Spacer()
                    HStack{Spacer();VStack(spacing:8){MapModeSwitch(threeD:$threeD);MapCircleButton(icon:follow ? "location.fill":"location",label:"Показать маршрут"){if gpsFresh{follow.toggle()}else{follow=false};focus=UUID().uuidString}}}
                    .padding(.bottom,h+10)
                }.padding(.horizontal,14).padding(.top,10)
                sheet
                    .frame(height:h)
                    .background(surface,in:RoundedRectangle(cornerRadius:30,style:.continuous))
                    .shadow(color:.black.opacity(0.13),radius:16,x:0,y:-4)
            }.background(appBackground)
        }
        .toolbar(.hidden,for:.navigationBar)
        .onChange(of:o.gps?.route){_ in if !follow{focus=UUID().uuidString}}
        .onChange(of:o.elapsed>=112){_ in focus=UUID().uuidString}
        .sheet(isPresented:Binding(get:{chatChannel != nil},set:{if !$0{chatChannel=nil}})){if let channel=chatChannel{ChatView(key:key,channel:channel)}}
        .sheet(isPresented:$review){ReviewView(key:key,existing:o.review)}
        .confirmationDialog("Отменить заказ?",isPresented:$cancel,titleVisibility:.visible){Button("Отменить",role:.destructive){Task{await store.action{let _:OrderResponse=try await store.api.request("orders/"+key+"/cancel",body:[:])}}};Button("Оставить заказ",role:.cancel){}}
    }
    var sheet:some View{
        VStack(spacing:0){
            Button{toggleSheet()}label:{
                VStack(spacing:10){
                    Capsule().fill(Color.secondary.opacity(0.35)).frame(width:42,height:5)
                    HStack(alignment:.top,spacing:9){
                        VStack(alignment:.leading,spacing:4){
                            Text(statusTitle).font(.system(size:24,weight:.heavy)).lineLimit(2).minimumScaleFactor(0.75)
                            Text(o.pick ? o.restaurantAddress:o.address).font(.subheadline).lineLimit(1).foregroundStyle(.secondary)
                        }
                        Spacer(minLength:1)
                        if let eta=estimatedTime{Text(eta).font(.subheadline.bold()).monospacedDigit().foregroundStyle(.white).padding(.horizontal,10).padding(.vertical,9).background(accent,in:Capsule())}
                        else{Image(systemName:expanded ? "chevron.down":"chevron.up").font(.caption.bold()).foregroundStyle(.secondary).padding(.top,8)}
                    }
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal,19).padding(.top,11).padding(.bottom,9).contentShape(Rectangle())
            }.buttonStyle(.plain)
                .gesture(DragGesture(minimumDistance:6).updating($sheetDrag){v,state,_ in state=v.translation.height}
                    .onEnded{v in withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.83)){if abs(v.predictedEndTranslation.height)>35{expanded=v.predictedEndTranslation.height<0}}})
            ScrollView(showsIndicators:false){
                VStack(alignment:.leading,spacing:12){
                    if !o.cancelled{timeline}
                    if o.active && !o.canFinish && !o.pick{
                        Divider().opacity(0.7)
                        courierRow
                    }
                    if !expanded{
                        Divider().opacity(0.7)
                        SheetMemoRow(title:"Состав заказа",icon:"bag"){toggleSheet()}
                        Divider().opacity(0.6)
                        SheetMemoRow(title:"Поддержка",icon:"headphones"){chatChannel="support"}
                    }
                    if expanded || o.canFinish || o.completed{
                        details
                    }
                }.padding(.horizontal,18).padding(.top,6).padding(.bottom,18)
            }
        }
    }
    func toggleSheet(){withAnimation(reduceMotion ? nil:.spring(response:0.36,dampingFraction:0.83)){expanded.toggle()}}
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
            if !o.flat.isEmpty{Text(o.flat.joined(separator:" · ")).font(.caption).foregroundStyle(.secondary)}
            Text(o.how).font(.subheadline)
            if !o.comment.isEmpty{Text(o.comment).font(.caption).foregroundStyle(.secondary)}
            Divider()
            Text("Состав заказа").font(.title3.bold())
            ForEach(o.bag){b in HStack{Text("\(b.n) × "+(store.catalog.dish(b.d)?.name ?? b.name));Spacer();Text(rub(b.n*b.price)).fontWeight(.semibold)}.font(.subheadline)}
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
    var body:some View{NavigationStack{
        VStack(spacing:0){if let e=error{ConnectionNotice(text:e).padding(10)}
            ScrollViewReader{proxy in ScrollView{LazyVStack(spacing:12){if messages.isEmpty{EmptyVelo(symbol:"message",title:"Начните диалог",detail:"Сообщения появятся здесь.")};ForEach(messages){m in HStack{if m.mine{Spacer(minLength:40)};VStack(alignment:.leading,spacing:5){if !m.mine{Text(m.from).font(.caption.bold()).foregroundStyle(accent)};Text(m.text).font(.body).foregroundStyle(m.mine ? Color.white:Color.primary);Text(Date(timeIntervalSince1970:m.created/1000),style:.time).font(.caption2).foregroundStyle(m.mine ? Color.white.opacity(0.72):Color.secondary)}.padding(12).background(m.mine ? accent:surface,in:RoundedRectangle(cornerRadius:18));if !m.mine{Spacer(minLength:40)}}.id(m.id)}}.padding(16)}.onChange(of:messages.count){_ in if let id=messages.last?.id{withAnimation{proxy.scrollTo(id,anchor:.bottom)}}}}
            HStack{TextField("Сообщение",text:$value,axis:.vertical).lineLimit(1...4).padding(13).background(surface,in:RoundedRectangle(cornerRadius:18));Button{Task{await send()}}label:{Image(systemName:"arrow.up").font(.system(size:18,weight:.bold)).foregroundStyle(.white).frame(width:46,height:46).background(accent,in:Circle())}.disabled(value.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || sending)}.padding(13).background(.regularMaterial)
        }.background(appBackground).navigationTitle(channel=="support" ? "Поддержка":"Переписка").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Закрыть"){dismiss()}}}
        .task{while !Task.isCancelled{await refresh();try? await Task.sleep(nanoseconds:2_500_000_000)}}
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
