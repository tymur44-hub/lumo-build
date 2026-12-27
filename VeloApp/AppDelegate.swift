import SwiftUI
import UIKit

@main struct VeloNativeApp:App {
    @StateObject private var store=VeloStore()
    @StateObject private var courierGPS=CourierGPS()
    @Environment(\.scenePhase) private var scene
    var body:some Scene {
        WindowGroup {
            Group { if appRole=="courier"{CourierRoot()}else if appRole=="restaurant"{RestaurantRoot()}else{CustomerRoot()} }
            .environmentObject(store)
            .environmentObject(courierGPS)
            .onAppear{if appRole=="courier"{courierGPS.synchronize(store)}}
            .onChange(of:store.dashboard){_ in if appRole=="courier"{courierGPS.synchronize(store)}}
            .onChange(of:store.signedIn){_ in if appRole=="courier"{courierGPS.synchronize(store)}}
            .tint(accent)
            .preferredColorScheme(store.theme==1 ? .light:store.theme==2 ? .dark:nil)
            .alert("Velo",isPresented:Binding(get:{store.error != nil},set:{if !$0{store.error=nil}})){Button("Понятно",role:.cancel){store.error=nil}}message:{Text(store.error ?? "")}
            .task(id:scene == .active){
                guard scene == .active else{return}
                while !Task.isCancelled {
                    await store.refreshCatalog(force:true)
                    do{try await Task.sleep(nanoseconds:120_000_000_000)}catch{break}
                }
            }
            .task(id:store.signedIn && scene == .active) {
                guard store.signedIn && scene == .active else{return}
                while !Task.isCancelled {
                    await store.refresh()
                    do{try await Task.sleep(nanoseconds:store.pollDelay)}catch{break}
                }
            }
        }
    }
}
struct BrandHeader:View {
    var subtitle:String?=nil
    var body:some View {
        HStack(spacing:10){Text("Velo").font(.system(size:34,weight:.black,design:.rounded)).foregroundColor(accent);if let subtitle=subtitle{Text(subtitle).font(.system(size:13,weight:.semibold)).padding(.horizontal,10).padding(.vertical,6).background(accent.opacity(0.10),in:Capsule()).foregroundStyle(accent)};Spacer()}
    }
}
// Velo customer design primitives. They use dynamic colours and native controls.
struct VeloScreenHeader:View {
    let title:String;var icon:String?=nil;var action:(()->Void)?=nil
    var body:some View{VStack(alignment:.leading,spacing:9){
        HStack{if icon=="chevron.left",let action=action{MapCircleButton(icon:"chevron.left",label:"Назад",action:action)}else{Color.clear.frame(width:46,height:42)};Spacer();Text("Velo").font(.system(size:29,weight:.black,design:.rounded)).foregroundStyle(accent);Spacer();if let icon=icon,icon != "chevron.left",let action=action{MapCircleButton(icon:icon,label:"Закрыть",action:action)}else{Color.clear.frame(width:46,height:42)}}
        Text(title).font(.system(size:34,weight:.heavy)).lineLimit(2).minimumScaleFactor(0.75).accessibilityAddTraits(.isHeader)
    }}
}
struct VeloSegments:View {
    let labels:[String];var symbols:[String]=[];@Binding var selection:Int
    @Namespace private var ns
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body:some View{HStack(spacing:4){ForEach(labels.indices,id:\.self){i in
        Button{withAnimation(reduceMotion ? nil:.spring(response:0.31,dampingFraction:0.81)){selection=i};UISelectionFeedbackGenerator().selectionChanged()}label:{HStack(spacing:5){if symbols.indices.contains(i),!symbols[i].isEmpty{Image(systemName:symbols[i])};Text(labels[i]).lineLimit(1).minimumScaleFactor(0.68)}.font(.subheadline.weight(.semibold)).foregroundStyle(selection==i ? Color.white:Color.primary).frame(maxWidth:.infinity).padding(.vertical,12).background{if selection==i{Capsule().fill(accent).matchedGeometryEffect(id:"selected",in:ns)}}.contentShape(Rectangle())}.buttonStyle(.plain).accessibilityAddTraits(selection==i ? [.isSelected]:[])
    }}.padding(4).background(Color(uiColor:.tertiarySystemFill),in:Capsule())}
}
struct VeloLineItem:View {
    let icon:String;let title:String;var detail:String?=nil;var destructive=false;let action:()->Void
    var body:some View{Button(action:action){HStack(spacing:13){Image(systemName:icon).font(.system(size:20,weight:.medium)).frame(width:28);Text(title).font(.body.weight(.medium));Spacer();if let detail=detail{Text(detail).font(.subheadline).foregroundStyle(.secondary)};if !destructive{Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}}.foregroundStyle(destructive ? accent:Color.primary).padding(.vertical,15).padding(.horizontal,15).contentShape(Rectangle())}.buttonStyle(VeloPressStyle())}
}
struct VeloButton:View {
    var title:String;var icon:String?=nil;var secondary=false;var disabled=false;var action:()->Void
    var body:some View {Button(action:action){HStack(spacing:9){if let icon=icon{Image(systemName:icon)};Text(title).font(.system(size:16,weight:.bold))}.frame(maxWidth:.infinity).padding(.vertical,15).foregroundStyle(secondary ? Color.primary:Color.white).background(secondary ? Color(uiColor:.tertiarySystemFill):accent,in:RoundedRectangle(cornerRadius:18,style:.continuous)).opacity(disabled ? 0.45:1)}.buttonStyle(VeloPressStyle()).disabled(disabled)}
}
struct VeloPressStyle:ButtonStyle {
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    func makeBody(configuration:Configuration)->some View {
        configuration.label.scaleEffect(configuration.isPressed && !reduceMotion ? 0.96:1).opacity(configuration.isPressed ? 0.85:1)
            .animation(reduceMotion ? nil:.spring(response:0.24,dampingFraction:0.65),value:configuration.isPressed)
    }
}
struct VeloCard<Content:View>:View { let content:Content
    init(@ViewBuilder content: () -> Content){self.content=content()}
    var body:some View {content.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(surface,in:RoundedRectangle(cornerRadius:23,style:.continuous))}
}
struct VeloField:View {var title:String;@Binding var text:String;var placeholder:String="";var keyboard:UIKeyboardType = .default
    var body:some View{VStack(alignment:.leading,spacing:7){Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary);TextField(placeholder.isEmpty ? title:placeholder,text:$text).keyboardType(keyboard).padding(13).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14,style:.continuous))}}
}
enum FoodImages {
    static let tiles:[UIImage?] = {
        guard let atlas=UIImage(named:"FoodAtlas")?.cgImage else{return []}
        let w=atlas.width/6,h=atlas.height/4
        return (0..<24).map{index in atlas.cropping(to:CGRect(x:(index%6)*w,y:(index/6)*h,width:w,height:h)).map{UIImage(cgImage:$0)}}
    }()
    static func image(_ asset:String)->UIImage?{
        if asset=="hero.webp"{return UIImage(named:"HeroFood")}
        guard asset.hasPrefix("d"),asset.hasSuffix(".webp"),let n=Int(asset.dropFirst().dropLast(5)),tiles.indices.contains(n) else{return nil}
        return tiles[n]
    }
}
struct ImageTile:View {
    let asset:String
    var body:some View{GeometryReader{geo in
        Group{if let cached=FoodImages.image(asset){Image(uiImage:cached).resizable().scaledToFill()}
        else{AsyncImage(url:serviceURL.appendingPathComponent("velo/"+asset)){phase in
            if let image=phase.image{image.resizable().scaledToFill()}else{ZStack{Color(uiColor:.tertiarySystemFill);Image(systemName:"fork.knife").font(.title2).foregroundStyle(.secondary)}}
        }}}
        .frame(width:geo.size.width,height:geo.size.height).clipped()
    }.accessibilityHidden(true)}
}
struct EmptyVelo:View {
    let symbol:String;let title:String;let detail:String
    var body:some View{VStack(spacing:10){Image(systemName:symbol).font(.system(size:34,weight:.medium)).foregroundStyle(accent).padding(18).background(accent.opacity(0.12),in:Circle());Text(title).font(.title3.bold());Text(detail).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)}.frame(maxWidth:.infinity).padding(25)}
}
struct ConnectionNotice:View{
    let text:String
    var body:some View{HStack(spacing:8){Image(systemName:"wifi.exclamationmark");Text(text).font(.footnote.weight(.medium));Spacer()}.foregroundStyle(.orange).padding(12).background(accent.opacity(0.08),in:RoundedRectangle(cornerRadius:15))}
}
struct LoginCard:View {
    @EnvironmentObject var store:VeloStore
    var customer:Bool=true
    @State private var email=""
    @State private var password=""
    @State private var registering=false
    @State private var reveal=false
    @State private var confirmation=""
    var valid:Bool{email.contains("@") && password.count>=8 && password.utf8.count<=72 && (!registering || password==confirmation) && !store.signingIn}
    var body:some View {
        VeloCard{VStack(alignment:.leading,spacing:15){
            if customer{VStack(spacing:6){ZStack(alignment:.center){ImageTile(asset:"hero.webp").frame(height:166).clipShape(RoundedRectangle(cornerRadius:23));LinearGradient(colors:[.clear,.black.opacity(0.28)],startPoint:.top,endPoint:.bottom).clipShape(RoundedRectangle(cornerRadius:23));Text("Velo").font(.system(size:43,weight:.black,design:.rounded)).foregroundStyle(.white).shadow(color:.black.opacity(0.35),radius:8)};Text(registering ? "Создать аккаунт":"Войти в Velo").font(.system(size:31,weight:.heavy)).frame(maxWidth:.infinity,alignment:.leading).padding(.top,9)}}else{Label(appRole=="restaurant" ? "Вход ресторана":registering ? "Создайте аккаунт":"Вход курьера",systemImage:"person.crop.circle.badge.checkmark").font(.title2.bold())}
            Text(customer ? "Ваши адреса, корзина и заказы будут доступны в приложении и на сайте.":appRole=="restaurant" ? "Доступ выдаёт администратор Velo.":"Войдите в кабинет курьера и отправьте анкету на одобрение.").foregroundStyle(.secondary).font(.subheadline)
            VeloField(title:"Электронная почта",text:$email,placeholder:"name@example.com",keyboard:.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled().textContentType(.emailAddress)
            VStack(alignment:.leading,spacing:7){
                Text("Пароль").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                HStack{Group{if reveal{TextField("Не менее 8 символов",text:$password)}else{SecureField("Не менее 8 символов",text:$password)}}.textContentType(registering ? .newPassword:.password).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button{reveal.toggle()}label:{Image(systemName:reveal ? "eye.slash":"eye").foregroundStyle(.secondary)}.buttonStyle(.plain)
                }.padding(13).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14))
            }
            if registering{VStack(alignment:.leading,spacing:7){Text("Повторите пароль").font(.caption.weight(.semibold)).foregroundStyle(.secondary);SecureField("Повторите пароль",text:$confirmation).textContentType(.newPassword).padding(13).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14));if !confirmation.isEmpty && password != confirmation{Text("Пароли не совпадают").font(.caption).foregroundStyle(.red)}};Text("Письмо подтверждения пока не отправляется. Используйте отдельный пароль для Velo.").font(.caption).foregroundStyle(.secondary)}
            VeloButton(title:store.signingIn ? "Подключаемся…":(registering ? "Зарегистрироваться":"Войти"),icon:"arrow.right",disabled:!valid){Task{await store.login(email:email,password:password,register:registering);if store.signedIn{password="";confirmation=""}}}
            if appRole != "restaurant"{Button{withAnimation(.easeInOut(duration:0.22)){registering.toggle()}}label:{Text(registering ? "Уже есть аккаунт? Войти":"Создать аккаунт").font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity).padding(.vertical,4)}.buttonStyle(.plain).foregroundStyle(accent).disabled(store.signingIn)}
        }}
    }
}
struct Metric:View {let icon:String;let value:String;let title:String
    var body:some View{VeloCard{VStack(alignment:.leading,spacing:8){Image(systemName:icon).foregroundStyle(accent);Text(value).font(.title2.bold());Text(title).font(.caption).foregroundStyle(.secondary)}}}
}

struct RestaurantRoot:View {
    @EnvironmentObject var store:VeloStore
    var body:some View{NavigationStack{
        ScrollView{VStack(alignment:.leading,spacing:15){
            HStack{VeloScreenHeader(title:"Velo Ресторан");if store.signedIn{Button{Task{await store.logout()}}label:{Image(systemName:"rectangle.portrait.and.arrow.right").font(.title2).foregroundStyle(accent).padding(10)}}}
            if !store.signedIn{LoginCard(customer:false)}
            else{
                HStack{Metric(icon:"bag",value:"\(store.kitchen.count)",title:"Заказы");Metric(icon:"flame",value:"\(store.kitchen.filter{$0.timeline?.startedAt != nil && $0.timeline?.readyAt == nil}.count)",title:"Готовятся")}
                if let error=store.connectionError{ConnectionNotice(text:error)}
                if store.kitchen.isEmpty{EmptyVelo(symbol:"takeoutbag.and.cup.and.straw",title:"Нет заказов",detail:"Новые заказы будут появляться здесь.")}
                ForEach(store.kitchen){order in kitchenCard(order)}
            }
        }.padding(16)}.background(appBackground).toolbar(.hidden,for:.navigationBar).refreshable{await store.refresh()}
    }}
    func kitchenCard(_ o:KitchenOrder)->some View{
        VeloCard{VStack(alignment:.leading,spacing:12){
            HStack{VStack(alignment:.leading,spacing:4){Text("Заказ №\(o.id)").font(.title2.bold());Text(o.restaurant).font(.subheadline).foregroundStyle(.secondary)};Spacer();Text(o.status).font(.caption.bold()).foregroundStyle(accent)}
            ForEach(o.bag){b in HStack{Text("\(b.n) × "+(store.catalog.dish(b.d)?.name ?? b.name)).font(.subheadline);Spacer()}}
            if let arrival=o.timeline?.restaurantArrival{Label("Курьер около "+Date(timeIntervalSince1970:arrival/1000).formatted(date:.omitted,time:.shortened),systemImage:"bicycle").font(.caption).foregroundStyle(.secondary)}
            if let ready=o.timeline?.plannedReady,o.timeline?.readyAt==nil{Label("Готовность около "+Date(timeIntervalSince1970:ready/1000).formatted(date:.omitted,time:.shortened),systemImage:"clock").font(.caption).foregroundStyle(.secondary)}
            if o.timeline?.readyAt != nil{Label("Готов к выдаче",systemImage:"checkmark.circle.fill").font(.headline).foregroundStyle(accent)}
            else if !o.assigned{Label("Ожидаем курьера · пока не готовим",systemImage:"hourglass").font(.subheadline).foregroundStyle(.secondary)}
            else{
                VeloButton(title:o.timeline?.startedAt==nil ? "Начать приготовление":"Заказ готов",icon:o.timeline?.startedAt==nil ? "flame":"checkmark.circle",disabled:store.busy){update(o,o.timeline?.startedAt==nil ? "start":"ready")}
                VeloButton(title:"Нужно ещё 5 минут",icon:"clock",secondary:true,disabled:store.busy){update(o,"delay")}
            }
        }}
    }
    func update(_ o:KitchenOrder,_ action:String){Task{await store.action{
        let r:KitchenUpdate=try await store.api.request("restaurant/update",body:["key":o.key,"action":action,"minutes":5])
        if let i=store.kitchen.firstIndex(where:{$0.key==r.order.key}){store.kitchen[i]=r.order}
    }}}
}
