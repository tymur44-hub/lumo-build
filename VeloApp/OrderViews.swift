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
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    let key:String;let initial:Order
    @State private var follow=false
    @State private var threeD=false
    @State private var expanded=false
    @GestureState private var sheetDrag:CGFloat=0
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var chatChannel:String?
    @State private var cancel=false
    @State private var review=false
    @State private var focus="initial"
    var o:Order{store.orders.first{$0.key==key} ?? initial}
    var gpsFresh:Bool{
        guard let gps=o.gps else{return false}
        let age=Date().timeIntervalSince1970*1000-gps.recorded
        return age>=0 && age<120_000
    }
    var pins:[MapPin]{var list=[MapPin(id:"restaurant",title:o.restaurant,point:o.restaurantPoint,symbol:"fork.knife",orange:false)]
        if let d=o.destination{list.append(MapPin(id:"destination",title:"Ваш адрес",point:d,symbol:"house.fill"))};if let gps=o.gps{list.append(MapPin(id:"courier",title:o.courier ?? "Курьер",point:gps.point,symbol:"bicycle"))};return list}
    var stage:Int{if o.cancelled{return 0};if o.canFinish || o.completed{return 5};if o.elapsed>=112{return 4};if o.elapsed>=86{return 3};if o.assigned{return 2};if o.elapsed>=5{return 1};return 0}
    var body:some View{
        GeometryReader{geo in
            ZStack(alignment:.bottom){
                VeloMap(center:o.destination ?? o.restaurantPoint,pins:pins,route:o.gps?.route ?? o.route ?? [],focusKey:focus,follow:follow && gpsFresh,threeD:threeD).ignoresSafeArea(edges:.bottom)
                VStack{HStack{Label(gpsFresh ? "GPS онлайн":o.gps != nil ? "Последняя позиция":"№\(o.id)",systemImage:gpsFresh ? "location.fill":"shippingbox").font(.subheadline.weight(.semibold)).padding(11).background(.regularMaterial,in:Capsule());Spacer();Button{threeD.toggle()}label:{Text(threeD ? "2D":"3D").font(.subheadline.bold()).frame(width:44,height:44).background(.regularMaterial,in:Circle())}.accessibilityLabel(threeD ? "Плоская карта":"Объёмная карта");Button{follow.toggle();focus=UUID().uuidString}label:{Image(systemName:follow ? "location.fill":"location").frame(width:44,height:44).background(.regularMaterial,in:Circle())}}.padding(14);Spacer()}
                VStack(spacing:0){
                    Button{withAnimation(.spring(response:0.35,dampingFraction:0.86)){expanded.toggle()}}label:{VStack(spacing:8){Capsule().fill(Color.secondary.opacity(0.35)).frame(width:41,height:5);HStack{VStack(alignment:.leading,spacing:4){Text(o.status).font(.system(size:25,weight:.bold));Text(o.address).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)};Spacer();Image(systemName:expanded ? "chevron.down":"chevron.up").foregroundStyle(.secondary)}}.padding(16).foregroundStyle(.primary)}.buttonStyle(.plain).gesture(DragGesture(minimumDistance:8).updating($sheetDrag){v,state,_ in state=v.translation.height}.onEnded{v in withAnimation(reduceMotion ? nil:.spring(response:0.35,dampingFraction:0.85)){if abs(v.predictedEndTranslation.height)>35{expanded=v.predictedEndTranslation.height<0}}})
                    ScrollView{VStack(alignment:.leading,spacing:15){
                        if !o.cancelled{HStack(spacing:4){ForEach(0..<6){i in Capsule().fill(i<=stage ? accent:Color.secondary.opacity(0.18)).frame(height:5)}}.animation(reduceMotion ? nil:.easeInOut(duration:0.35),value:stage)}
                        HStack(alignment:.top){Image(systemName:o.assigned ? "bicycle":"clock").font(.title2).foregroundStyle(accent);VStack(alignment:.leading,spacing:5){Text(o.assigned ? (o.courier ?? "Курьер"):"Ожидаем курьера").font(.headline);Text(gpsFresh ? "GPS · точность \(o.gps?.accuracy ?? 0) м":o.gps != nil ? "Показана последняя известная позиция":o.pick ? "Самовывоз":"Местоположение появится, когда курьер включит GPS").foregroundStyle(.secondary).font(.caption)};Spacer()}
                        if expanded && o.assigned && o.active{
                            CourierModelPreview(vehicle:o.vehicle ?? "bike").frame(height:132).background(surface,in:RoundedRectangle(cornerRadius:20)).accessibilityLabel("Объёмная модель транспорта курьера")
                        }
                        if o.active && !o.canFinish{HStack{VeloButton(title:"Написать",icon:"message",secondary:true,disabled:!o.assigned){chatChannel="courier"};VeloButton(title:"Позвонить",icon:"phone",secondary:true,disabled:o.courierPhone==nil){if let phone=o.courierPhone,let u=URL(string:"tel:"+phone){UIApplication.shared.open(u)}}}}
                        VeloCard{VStack(alignment:.leading,spacing:11){Label(o.restaurantAddress,systemImage:"storefront");Divider();Label(o.address,systemImage:"mappin.circle.fill");if !o.flat.isEmpty{Text(o.flat.joined(separator:" · ")).font(.caption).foregroundStyle(.secondary)};Text(o.how).font(.subheadline);if !o.comment.isEmpty{Text(o.comment).font(.caption).foregroundStyle(.secondary)}}}
                        Text("Состав заказа").font(.title3.bold());ForEach(o.bag){b in HStack{Text("\(b.n) × "+(store.catalog.dish(b.d)?.name ?? b.name));Spacer();Text(rub(b.n*b.price)).fontWeight(.semibold)}.font(.subheadline)}
                        Divider();HStack{Text("Итого").font(.headline);Spacer();Text(rub(o.total)).font(.title3.bold())}
                        if o.active && !o.canFinish{VeloButton(title:"Поддержка",icon:"headphones",secondary:true){chatChannel="support"};VeloButton(title:"Отменить заказ",secondary:true){cancel=true}}
                        if o.canFinish{VeloButton(title:"Подтвердить получение",icon:"checkmark.circle"){Task{await store.action{let _:OrderResponse=try await store.api.request("orders/"+key+"/finish",body:[:])}}}}
                        if o.completed{VeloButton(title:o.review==nil ? "Оценить доставку":"Ваша оценка: \(o.review?.stars ?? 0) ★",icon:"star",secondary:true){review=true}}
                    }.padding(.horizontal,16).padding(.bottom,25)}
                }.frame(height:max(min(300,geo.size.height*0.43),min(max(300,geo.size.height*0.84),(expanded ? max(300,geo.size.height*0.84):min(300,geo.size.height*0.43))-sheetDrag))).background(.regularMaterial,in:RoundedRectangle(cornerRadius:30,style:.continuous)).shadow(color:.black.opacity(0.16),radius:14,y:-3)
            }
        }.navigationTitle("Доставка").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Готово"){dismiss()}}}
        .sheet(isPresented:Binding(get:{chatChannel != nil},set:{if !$0{chatChannel=nil}})){if let channel=chatChannel{ChatView(key:key,channel:channel)}}
        .sheet(isPresented:$review){ReviewView(key:key,existing:o.review)}
        .confirmationDialog("Отменить заказ?",isPresented:$cancel,titleVisibility:.visible){Button("Отменить",role:.destructive){Task{await store.action{let _:OrderResponse=try await store.api.request("orders/"+key+"/cancel",body:[:])}}};Button("Оставить заказ",role:.cancel){}}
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
