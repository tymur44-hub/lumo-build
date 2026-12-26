import SwiftUI
import CoreLocation
import PhotosUI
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
                    }else if d.application?.status=="pending"{ScrollView{VStack(spacing:18){EmptyVelo(symbol:"doc.text.magnifyingglass",title:"Анкета на проверке",detail:"Администратор проверит фотографии и данные. После одобрения сможете выйти на линию.");VeloButton(title:"Обновить статус",icon:"arrow.clockwise"){Task{await store.refresh()}};VeloButton(title:"Выйти",secondary:true){Task{await store.logout()}}}.padding(16)}}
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
    func profile(_ d:Dashboard)->some View{VStack(alignment:.leading,spacing:16){Text("Профиль").font(.largeTitle.bold());VeloCard{VStack(alignment:.leading,spacing:14){Label(d.courier?.alias ?? "Курьер",systemImage:"person.crop.circle.fill").font(.title2.bold());Label("Документы одобрены",systemImage:"checkmark.seal.fill").foregroundStyle(.green);Label(vehicleName(d.courier?.vehicle ?? ""),systemImage:"bicycle");Label(store.catalog.cities[d.application?.city ?? "moscow"]?.name ?? "Москва",systemImage:"location")}};VeloCard{Picker("Оформление",selection:$store.theme){Text("Системное").tag(0);Text("Светлое").tag(1);Text("Тёмное").tag(2)}};VeloButton(title:"Выйти из аккаунта",secondary:true,disabled:store.activeCourierOrder != nil || store.busy){Task{await store.action{if d.courier?.online==true{let _:CourierResponse=try await store.api.request("courier/online",body:["online":false])};await store.logout()}}};if store.activeCourierOrder != nil{Text("Завершите доставку перед выходом.").font(.caption).foregroundStyle(.secondary)}}}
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
enum PhotoTarget:String,Identifiable {case passport,selfie;var id:String{rawValue}}
struct RegisterCourier:View {
    @EnvironmentObject var store:VeloStore
    let reason:String?
    @State private var fullName=""
    @State private var phone="+7"
    @State private var city="moscow"
    @State private var vehicle="bike"
    @State private var birth=Calendar.current.date(byAdding:.year,value:-18,to:Date()) ?? Date()
    @State private var consent=false
    @State private var sharePhone=false
    @State private var passport:Data?
    @State private var selfie:Data?
    @State private var passportItem:PhotosPickerItem?
    @State private var selfieItem:PhotosPickerItem?
    @State private var capture:PhotoTarget?
    @State private var uploading=false
    var adultDate:Date{Calendar.current.date(byAdding:.year,value:-18,to:Date()) ?? Date()}
    var valid:Bool{fullName.split(separator:" ").count>=2 && phone.filter(\.isNumber).count>=10 && passport != nil && selfie != nil && consent && sharePhone && !uploading}
    var body:some View{
        ScrollView{VStack(alignment:.leading,spacing:16){
            Text("Стать курьером").font(.largeTitle.bold());Text("Заполните анкету для проверки администратором.").foregroundStyle(.secondary)
            if let reason=reason{ConnectionNotice(text:"Анкету вернули: "+reason)}
            VeloCard{VStack(alignment:.leading,spacing:13){VeloField(title:"Фамилия, имя, отчество",text:$fullName);VeloField(title:"Телефон",text:$phone,keyboard:.phonePad);DatePicker("Дата рождения",selection:$birth,in:Date(timeIntervalSince1970:-2208988800)...adultDate,displayedComponents:.date);Picker("Город",selection:$city){Text("Москва").tag("moscow");Text("Казань").tag("kazan")};Picker("Транспорт",selection:$vehicle){Text("Велосипед").tag("bike");Text("Пешком").tag("walk");Text("Самокат").tag("scooter")}}}
            Text("Документы").font(.title2.bold())
            Text("Используйте тестовые документы до утверждения политики обработки персональных данных Velo. Не отправляйте реальные паспортные данные в тестовой среде.").font(.footnote).foregroundStyle(.secondary)
            photoBox(title:"Фото паспорта",data:passport,target:.passport,item:$passportItem)
            photoBox(title:"Селфи с паспортом",data:selfie,target:.selfie,item:$selfieItem)
            VeloCard{VStack(alignment:.leading,spacing:14){Toggle("Согласен на передачу документов администратору для ручной проверки",isOn:$consent);Divider();Toggle("Разрешаю показывать телефон клиенту только во время активной доставки",isOn:$sharePhone)}.font(.subheadline)}
            VeloButton(title:uploading ? "Отправляем…":"Отправить анкету",icon:"paperplane.fill",disabled:!valid){Task{await submit()}}
            VeloButton(title:"Выйти из аккаунта",secondary:true,disabled:uploading){Task{await store.logout()}}
        }.padding(16)}.onChange(of:passportItem){value in Task{await load(value,target:.passport)}}.onChange(of:selfieItem){value in Task{await load(value,target:.selfie)}}.sheet(item:$capture){t in CameraPicker(front:t == .selfie,onImage:{i in capture=nil;process(i,target:t)},onCancel:{capture=nil}).ignoresSafeArea()}
    }
    func photoBox(title:String,data:Data?,target:PhotoTarget,item:Binding<PhotosPickerItem?>)->some View{
        VeloCard{VStack(alignment:.leading,spacing:12){HStack{Image(systemName:data==nil ? "doc.viewfinder":"checkmark.seal.fill").font(.title2).foregroundStyle(data==nil ? accent:Color.green);Text(title).font(.headline);Spacer();if data != nil{Button("Удалить"){if target == .passport{passport=nil;passportItem=nil}else{selfie=nil;selfieItem=nil}}.font(.caption)}}
            if let data=data,let im=UIImage(data:data){Image(uiImage:im).resizable().scaledToFit().frame(maxHeight:130).frame(maxWidth:.infinity).clipped()}
            HStack{Button{if UIImagePickerController.isSourceTypeAvailable(.camera){capture=target}else{store.error="Камера недоступна"}}label:{Label("Камера",systemImage:"camera.fill").frame(maxWidth:.infinity).padding(11).background(accent.opacity(0.10),in:RoundedRectangle(cornerRadius:13))};PhotosPicker(selection:item,matching:.images){Label("Фото",systemImage:"photo").frame(maxWidth:.infinity).padding(11).background(accent.opacity(0.10),in:RoundedRectangle(cornerRadius:13))}}.font(.subheadline.bold())
        }}
    }
    func load(_ item:PhotosPickerItem?,target:PhotoTarget)async{if let item=item,let d=try? await item.loadTransferable(type:Data.self),let i=UIImage(data:d){process(i,target:target)}}
    func process(_ i:UIImage,target:PhotoTarget){
        let w=i.size.width*i.scale,h=i.size.height*i.scale
        guard min(w,h)>=600 else{store.error="Фото должно быть не менее 600 пикселей по короткой стороне";return}
        let ratio=min(1,1800/max(w,h)),size=CGSize(width:w*ratio,height:h*ratio)
        let format=UIGraphicsImageRendererFormat();format.scale=1
        let image=UIGraphicsImageRenderer(size:size,format:format).image{_ in i.draw(in:CGRect(origin:.zero,size:size))}
        guard let data=image.jpegData(compressionQuality:0.84),data.count>=1000,data.count<=3_000_000,min(size.width,size.height)>=600 else{store.error="Не удалось подготовить фотографию. Сделайте более чёткий снимок.";return}
        if target == .passport{passport=data}else{selfie=data}
    }
    func submit()async{guard valid,let passport=passport,let selfie=selfie else{return};uploading=true;defer{uploading=false}
        let formatter=DateFormatter();formatter.dateFormat="yyyy-MM-dd";formatter.locale=Locale(identifier:"en_US_POSIX")
        let fields=["fullName":fullName,"phone":phone,"city":city,"vehicle":vehicle,"birth":formatter.string(from:birth),"consent":"yes","sharePhone":"yes"]
        let b="Velo-"+UUID().uuidString;var data=Data()
        func append(_ s:String){data.append(Data(s.utf8))}
        for (k,v) in fields{append("--"+b+"\r\nContent-Disposition: form-data; name=\""+k+"\"\r\n\r\n"+v+"\r\n")}
        for (k,v) in [("passport",passport),("selfie",selfie)]{append("--"+b+"\r\nContent-Disposition: form-data; name=\""+k+"\"; filename=\""+k+".jpg\"\r\nContent-Type: image/jpeg\r\n\r\n");data.append(v);append("\r\n")}
        append("--"+b+"--\r\n")
        do{let _:ApplicationResponse=try await store.api.request("courier/register",multipart:data,boundary:b);self.passport=nil;self.selfie=nil;passportItem=nil;selfieItem=nil;await store.refresh()}catch{store.error=error.localizedDescription}
    }
}
struct CameraPicker:UIViewControllerRepresentable{
    let front:Bool;let onImage:(UIImage)->Void;let onCancel:()->Void
    func makeCoordinator()->Coordinator{Coordinator(self)}
    func makeUIViewController(context:Context)->UIImagePickerController{let c=UIImagePickerController();c.sourceType = .camera;if front,UIImagePickerController.isCameraDeviceAvailable(.front){c.cameraDevice = .front};c.delegate=context.coordinator;return c}
    func updateUIViewController(_ uiViewController:UIImagePickerController,context:Context){}
    final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate{let parent:CameraPicker;init(_ parent:CameraPicker){self.parent=parent};func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]){if let image=info[.originalImage] as? UIImage{parent.onImage(image)}else{parent.onCancel()}};func imagePickerControllerDidCancel(_ picker:UIImagePickerController){parent.onCancel()}}
}
