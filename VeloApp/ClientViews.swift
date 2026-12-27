import SwiftUI
import CoreLocation
import UIKit

private enum CustomerTab:String,CaseIterable {case home="Главная",search="Поиск",orders="Заказы",favorite="Избранное",profile="Профиль"
    var icon:String{switch self{case .home:return "house";case .search:return "magnifyingglass";case .orders:return "list.bullet.rectangle";case .favorite:return "heart";case .profile:return "person.crop.circle"}}
}
struct CustomerRoot:View {
    @EnvironmentObject var store:VeloStore
    @State private var tab:CustomerTab = .home
    @State private var showAddress=false
    @State private var showCart=false
    @State private var active:Order?
    var body:some View {
        NavigationStack {
            Group{switch tab{
            case .home:CatalogView(searchMode:false,showAddress:$showAddress,showCart:$showCart)
            case .search:CatalogView(searchMode:true,showAddress:$showAddress,showCart:$showCart)
            case .orders:OrdersView()
            case .favorite:FavoritesView()
            case .profile:ProfileView(showAddress:$showAddress)}}
            .background(appBackground)
            .safeAreaInset(edge:.bottom,spacing:0){VStack(spacing:6){
                if let order=store.activeOrder {Button{active=order}label:{HStack{Image(systemName:"bicycle");VStack(alignment:.leading,spacing:1){Text("Заказ №\(order.id)").font(.caption);Text(order.status).font(.subheadline.bold())};Spacer();Image(systemName:"chevron.right")}.foregroundStyle(.white).padding(12).background(ink,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain).padding(.horizontal,12)}
                HStack(spacing:0){ForEach(CustomerTab.allCases,id:\.self){t in Button{withAnimation(.easeInOut(duration:0.18)){tab=t}}label:{VStack(spacing:4){Image(systemName:t.icon).font(.system(size:20,weight:tab==t ? .semibold:.regular));Text(t.rawValue).font(.system(size:10,weight:tab==t ? .semibold:.regular)).lineLimit(1)}.frame(maxWidth:.infinity).foregroundStyle(tab==t ? accent:Color.secondary)}.buttonStyle(.plain)}}
                .padding(.top,9).padding(.bottom,5)
            }.background(.regularMaterial)}
            .toolbar(.hidden,for:.navigationBar)
        }
        .sheet(isPresented:$showAddress){AddressEditor()}
        .sheet(isPresented:$showCart){CartView(onOrder:{o in showCart=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.35){active=o}})}
        .sheet(item:$active){o in NavigationStack{TrackingView(key:o.key,initial:o)}}
    }
}
struct CatalogView:View {
    @EnvironmentObject var store:VeloStore
    let searchMode:Bool
    @Binding var showAddress:Bool;@Binding var showCart:Bool
    @State private var query=""
    @State private var category=""
    @State private var filter="Все"
    @State private var slide=0
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var filtered:[Restaurant]{
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        var list=store.catalog.restaurants.filter{(category.isEmpty || $0.category==category) && (q.isEmpty || $0.name.lowercased().contains(q) || $0.category.lowercased().contains(q) || $0.menu.contains{store.catalog.dish($0)?.name.lowercased().contains(q)==true})}
        if filter=="Бесплатная доставка"{list=list.filter{$0.id==1 || $0.id%3==0}}
        if filter=="Быстрее"{list.sort{$0.minutes<$1.minutes}}
        if filter=="Рейтинг"{list.sort{$0.rating>$1.rating}}
        return list
    }
    var body:some View {
        ScrollView{LazyVStack(alignment:.leading,spacing:17){
            HStack{BrandHeader();Button{showCart=true}label:{HStack{Image(systemName:"bag");Text(rub(store.subtotal)).font(.subheadline.bold())}.padding(11).foregroundStyle(.white).background(ink,in:Capsule())}.buttonStyle(.plain)}
            Button{showAddress=true}label:{HStack(spacing:10){Image(systemName:"mappin.circle.fill").font(.title2).foregroundStyle(accent);VStack(alignment:.leading,spacing:2){Text(store.currentCity?.name ?? "Выберите город").font(.caption.weight(.medium)).foregroundStyle(.secondary);Text(store.address?.title ?? "Куда доставить?").font(.headline).foregroundStyle(.primary).lineLimit(1)};Spacer();Image(systemName:"chevron.down").font(.caption.bold()).foregroundStyle(.secondary)}.padding(14).background(surface,in:RoundedRectangle(cornerRadius:20))}.buttonStyle(.plain)
            if let error=store.connectionError{ConnectionNotice(text:error)}else if !store.catalogIsLive{Text("Каталог на устройстве · обновится при подключении").font(.caption).foregroundStyle(.secondary)}
            HStack(spacing:10){Image(systemName:"magnifyingglass").foregroundStyle(.secondary);TextField("Найти ресторан или блюдо",text:$query).submitLabel(.search);if !query.isEmpty{Button{query=""}label:{Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)}}}.padding(14).background(surface,in:RoundedRectangle(cornerRadius:17))
            if !searchMode && query.isEmpty{
                VStack(spacing:8){
                    TabView(selection:$slide){
                        ForEach(0..<4){n in
                            ZStack(alignment:.leading){ImageTile(asset:["hero.webp","d1.webp","d2.webp","d21.webp"][n])
                                LinearGradient(colors:[.black.opacity(0.82),.black.opacity(0.35),.clear],startPoint:.leading,endPoint:.trailing)
                                VStack(alignment:.leading,spacing:8){Text(["Любимое\nуже в пути","Горячая\nпицца","Свежие\nроллы","Кофейная\nпауза"][n]).font(.system(size:27,weight:.heavy)).foregroundStyle(.white)
                                    if n==0{Text("Бесплатная доставка от 1 200 ₽").font(.caption.weight(.semibold)).foregroundStyle(.white)}
                                    else if let r=store.catalog.restaurants.first(where:{$0.id==[0,1,2,9][n]}){NavigationLink{RestaurantView(restaurant:r)}label:{Label("Выбрать блюда",systemImage:"arrow.up.right").font(.caption.bold()).foregroundStyle(ink).padding(.horizontal,12).padding(.vertical,8).background(.white,in:Capsule())}.buttonStyle(VeloPressStyle())}
                                }.padding(20)
                            }.clipShape(RoundedRectangle(cornerRadius:25)).tag(n)
                        }
                    }.tabViewStyle(.page(indexDisplayMode:.never)).frame(height:175).clipShape(RoundedRectangle(cornerRadius:25))
                    HStack(spacing:6){ForEach(0..<4){n in Button{withAnimation(reduceMotion ? nil:.easeInOut(duration:0.25)){slide=n}}label:{Capsule().fill(n==slide ? accent:Color.secondary.opacity(0.25)).frame(width:n==slide ? 19:6,height:6)}.buttonStyle(.plain).accessibilityLabel("Предложение \(n+1)")}}
                }
            }
            ScrollView(.horizontal,showsIndicators:false){HStack(spacing:10){CategoryChip(title:"Все",selected:category.isEmpty,icon:"square.grid.2x2"){category=""};ForEach(store.catalog.categories,id:\.self){c in CategoryChip(title:c,selected:category==c,icon:categoryIcon(c)){withAnimation(.easeInOut(duration:0.2)){category=category==c ? "":c}}}}}
            ScrollView(.horizontal,showsIndicators:false){HStack(spacing:8){ForEach(["Все","Быстрее","Рейтинг","Бесплатная доставка"],id:\.self){f in Button{filter=f}label:{Text(f).font(.subheadline.weight(.medium)).padding(.horizontal,13).padding(.vertical,9).background(filter==f ? accent.opacity(0.13):surface,in:Capsule()).foregroundStyle(filter==f ? accent:Color.primary)}.buttonStyle(.plain)}}}
            HStack{Text(searchMode ? "Результаты":"Рестораны").font(.title2.bold());Spacer();Text("\(filtered.count)").font(.subheadline).foregroundStyle(.secondary)}
            if filtered.isEmpty {EmptyVelo(symbol:"magnifyingglass",title:"Ничего не нашли",detail:"Попробуйте другой запрос или выберите категорию.")}
            LazyVGrid(columns:[GridItem(.flexible(),spacing:12),GridItem(.flexible(),spacing:12)],spacing:14){ForEach(filtered){r in RestaurantCard(r:r)}}
        }.padding(16)}
    }
    func categoryIcon(_ c:String)->String{switch c{case "Пицца":return "takeoutbag.and.cup.and.straw";case "Кофе":return "cup.and.saucer";case "Десерты":return "birthday.cake";case "Салаты":return "leaf";default:return "fork.knife"}}
}
struct CategoryChip:View {let title:String;let selected:Bool;let icon:String;let action:()->Void
    var body:some View{Button(action:action){VStack(spacing:7){Image(systemName:icon).font(.system(size:23,weight:.medium)).frame(width:57,height:57).background(selected ? accent:surface,in:RoundedRectangle(cornerRadius:19)).foregroundStyle(selected ? Color.white:accent);Text(title).font(.caption.weight(.medium)).foregroundStyle(selected ? accent:Color.primary).lineLimit(1)}.frame(minWidth:61)}.buttonStyle(.plain)}
}
struct RestaurantCard:View {
    @EnvironmentObject var store:VeloStore
    let r:Restaurant
    var body:some View{
        ZStack(alignment:.topTrailing){
            NavigationLink{RestaurantView(restaurant:r)}label:{VStack(alignment:.leading,spacing:8){ImageTile(asset:r.image).frame(height:115).clipShape(RoundedRectangle(cornerRadius:17));Text(r.name).font(.headline).foregroundStyle(.primary).lineLimit(1);HStack(spacing:5){Image(systemName:"star.fill").foregroundStyle(accent);Text(String(format:"%.1f",r.rating));Spacer();Text("\(r.minutes)–\(r.minutes+10) мин")}.font(.caption.weight(.medium)).foregroundStyle(.secondary);Text(r.id%3==0 || r.id==1 ? "Доставка бесплатно":r.category).font(.caption.weight(.semibold)).foregroundStyle(accent).lineLimit(1)}.padding(9).background(surface,in:RoundedRectangle(cornerRadius:22))}.buttonStyle(.plain)
            Button{withAnimation{store.setFavorite(r.id)}}label:{Image(systemName:store.favorites.contains(r.id) ? "heart.fill":"heart").font(.system(size:16,weight:.semibold)).foregroundStyle(store.favorites.contains(r.id) ? accent:Color.primary).frame(width:37,height:37).background(.regularMaterial,in:Circle())}.buttonStyle(.plain).padding(15)
        }
    }
}
// Coordinates are measured in the same window, including safe-area insets.
struct VeloFrameReader:ViewModifier {
    let update:(CGRect)->Void
    func body(content:Content)->some View{content.background(GeometryReader{geo in
        let rect=geo.frame(in:.global)
        Color.clear.onAppear{update(rect)}.onChange(of:rect){v in update(v)}
    })}
}
extension View{func veloFrame(_ update:@escaping(CGRect)->Void)->some View{modifier(VeloFrameReader(update:update))}}
struct CartFlight:Identifiable {
    let id=UUID();let asset:String;let from:CGPoint;let to:CGPoint;let started=Date()
}
struct CartFlightLayer:View {
    let flights:[CartFlight]
    var body:some View{GeometryReader{geo in
        let origin=geo.frame(in:.global).origin
        TimelineView(.animation(minimumInterval:1.0/60,paused:flights.isEmpty)){timeline in
            ForEach(flights){f in
                let t=max(0,min(1,timeline.date.timeIntervalSince(f.started)/0.60))
                let u=CGFloat(t*t*(3-2*t))
                let x=f.from.x+(f.to.x-f.from.x)*u
                let y=f.from.y+(f.to.y-f.from.y)*u-110*4*u*(1-u)
                ImageTile(asset:f.asset).frame(width:68,height:68).clipShape(Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.7),lineWidth:2))
                    .shadow(color:.black.opacity(0.26),radius:9,y:5)
                    .scaleEffect(max(0.12,1.3-1.18*u))
                    .rotationEffect(.degrees(Double(sin(u*CGFloat.pi))*16))
                    .position(x:x-origin.x,y:y-origin.y)
                    .opacity(t>=1 ? 0:1)
            }
        }
    }.allowsHitTesting(false).accessibilityHidden(true)}
}
struct RestaurantView:View {
    @EnvironmentObject var store:VeloStore
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let restaurant:Restaurant
    @State private var selected:Dish?
    @State private var query=""
    @State private var section="Все"
    @State private var showCart=false
    @State private var ordered:Order?
    @State private var cartFrame:CGRect = .zero
    @State private var flights:[CartFlight]=[]
    @State private var pulse=false
    @State private var replacement:Dish?
    @State private var replacementRect:CGRect = .zero
    var displayed:[Dish]{let ids=section=="Популярное" ? Array(restaurant.main.prefix(2)):section=="Основное" ? restaurant.main:section=="Десерты" ? [8,20,7]:section=="Напитки" ? [9,21]:section=="Супы" ? [10,22]:section=="Салаты" ? [11,23,3,15]:restaurant.menu;return ids.compactMap{store.catalog.dish($0)}.filter{query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)}}
    var body:some View {
        ScrollView{LazyVStack(alignment:.leading,spacing:17){
            ImageTile(asset:restaurant.image).frame(height:220).clipShape(RoundedRectangle(cornerRadius:24))
            HStack{VStack(alignment:.leading,spacing:4){Text(restaurant.name).font(.largeTitle.bold());Text(restaurant.category+" · "+(store.currentCity?.name ?? "")).foregroundStyle(.secondary).font(.subheadline)};Spacer();Button{withAnimation(.spring(response:0.3,dampingFraction:0.6)){store.setFavorite(restaurant.id)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:store.favorites.contains(restaurant.id) ? "heart.fill":"heart").font(.title2).foregroundStyle(accent)}.buttonStyle(VeloPressStyle())}
            HStack(spacing:9){Metric(icon:"star.fill",value:String(format:"%.1f",restaurant.rating),title:"Рейтинг");Metric(icon:"clock",value:"\(restaurant.minutes) мин",title:"Приготовление");Metric(icon:"bicycle",value:restaurant.id%3==0 || restaurant.id==1 ? "0 ₽":"99 ₽",title:"Доставка")}
            TextField("Найти блюдо",text:$query).padding(13).background(surface,in:RoundedRectangle(cornerRadius:15))
            ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(["Все","Популярное","Основное","Салаты","Супы","Десерты","Напитки"],id:\.self){s in Button{withAnimation(.easeInOut(duration:0.24)){section=s}}label:{Text(s).font(.subheadline.weight(.semibold)).padding(12).background(section==s ? accent.opacity(0.15):surface,in:Capsule()).foregroundStyle(section==s ? accent:Color.primary)}.buttonStyle(VeloPressStyle())}}}
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12){ForEach(displayed){d in DishCard(dish:d,restaurant:restaurant,onAdd:{rect in quickAdd(d,rect:rect)},action:{selected=d}).transition(.opacity.combined(with:.scale(scale:0.96)))}}
        }.padding(16)}
        .background(appBackground).navigationBarTitleDisplayMode(.inline).navigationTitle("Меню")
        .safeAreaInset(edge:.bottom,spacing:0){VStack(spacing:8){
            Button{showCart=true}label:{HStack{Image(systemName:"bag.fill").font(.headline).scaleEffect(pulse ? 1.28:1);Text("Корзина").font(.headline);Spacer();Text(rub(store.subtotal)).font(.headline.monospacedDigit());Image(systemName:"chevron.right").font(.caption.bold())}.foregroundStyle(.white).padding(16).background(accent,in:RoundedRectangle(cornerRadius:19)).scaleEffect(pulse ? 1.025:1).veloFrame{cartFrame=$0}}
                .buttonStyle(VeloPressStyle()).accessibilityLabel("Корзина, "+rub(store.subtotal))
        }.padding(.horizontal,14).padding(.vertical,10).background(.regularMaterial)}
        .overlay{CartFlightLayer(flights:flights)}
        .sheet(item:$selected){d in DishDetail(dish:d,restaurant:restaurant)}
        .sheet(isPresented:$showCart){CartView(onOrder:{o in showCart=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.36){ordered=o}})}
        .sheet(item:$ordered){o in NavigationStack{TrackingView(key:o.key,initial:o)}}
        .confirmationDialog("Заменить корзину?",isPresented:Binding(get:{replacement != nil},set:{if !$0{replacement=nil}}),titleVisibility:.visible){
            Button("Заменить и добавить",role:.destructive){if let d=replacement{quickAdd(d,rect:replacementRect,force:true)};replacement=nil}
            Button("Оставить корзину",role:.cancel){replacement=nil}
        }message:{Text("Блюда из разных ресторанов оформляются отдельно.")}
    }
    func quickAdd(_ dish:Dish,rect:CGRect,force:Bool=false){
        if let r=store.bag.first?.r,r != restaurant.id,!force{replacement=dish;replacementRect=rect;return}
        let before=store.subtotal
        withAnimation(.spring(response:0.30,dampingFraction:0.72)){_ = store.add(dish,restaurant:restaurant,replace:force)}
        guard store.subtotal != before || force else{return}
        UIImpactFeedbackGenerator(style:.light).impactOccurred()
        if !reduceMotion,!cartFrame.isEmpty,!rect.isEmpty{
            let f=CartFlight(asset:dish.image,from:CGPoint(x:rect.midX,y:rect.midY),to:CGPoint(x:cartFrame.minX+26,y:cartFrame.midY))
            flights.append(f)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.60){flights.removeAll{$0.id==f.id};bounce()}
        }else{bounce()}
    }
    func bounce(){
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        guard !reduceMotion else{return}
        withAnimation(.spring(response:0.20,dampingFraction:0.42)){pulse=true}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.17){withAnimation(.spring(response:0.30,dampingFraction:0.63)){pulse=false}}
    }
}
struct DishCard:View {
    @EnvironmentObject var store:VeloStore
    let dish:Dish;let restaurant:Restaurant
    var onAdd:((CGRect)->Void)?=nil
    let action:()->Void
    @State private var photo:CGRect = .zero
    var item:BagItem?{store.bag.first{$0.d==dish.id && $0.r==restaurant.id && $0.opt.isEmpty}}
    var body:some View{
        VStack(alignment:.leading,spacing:7){
            Button(action:action){VStack(alignment:.leading,spacing:7){
                ImageTile(asset:dish.image).frame(height:123).clipShape(RoundedRectangle(cornerRadius:17)).veloFrame{photo=$0}
                Text(dish.name).font(.headline).foregroundStyle(.primary).lineLimit(2)
                Text("\(dish.weight) г").font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)}.buttonStyle(VeloPressStyle())
            HStack(spacing:4){Text(rub(dish.price+restaurant.id%4*10)).font(.subheadline.bold()).foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.72);Spacer(minLength:0)
                if let item=item,onAdd != nil{
                    Button{withAnimation(.spring(response:0.26,dampingFraction:0.8)){store.change(item,delta:-1)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:"minus").font(.system(size:12,weight:.bold)).frame(width:25,height:32)}.buttonStyle(VeloPressStyle()).accessibilityLabel("Убрать "+dish.name)
                    Text("\(item.n)").font(.caption.bold().monospacedDigit()).transition(.opacity)
                }
                Button{if let onAdd=onAdd{onAdd(photo)}else{action()}}label:{Image(systemName:"plus").font(.system(size:17,weight:.bold)).foregroundStyle(.white).frame(width:33,height:33).background(accent,in:Circle())}.buttonStyle(VeloPressStyle()).accessibilityLabel("Добавить "+dish.name)
            }
        }.padding(9).background(surface,in:RoundedRectangle(cornerRadius:20))
    }
}
struct DishDetail:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let dish:Dish;let restaurant:Restaurant
    @State private var quantity=1
    @State private var note=""
    @State private var option1=false
    @State private var option2=false
    @State private var replace=false
    @State private var adding=false
    @State private var photo:CGRect = .zero
    @State private var target:CGRect = .zero
    @State private var flights:[CartFlight]=[]
    var options:[String]{switch dish.id%12{case 9:return ["Овсяное молоко","Ванильный сироп"];case 7,8:return ["Ягоды","Карамель"];default:return ["Соус отдельно","Дополнительная порция "+(dish.id%12==2 ? "имбиря":"зелени")]}}
    var extra:Int{(option1 ? 50:0)+(option2 ? 70:0)}
    var cost:Int{dish.price+restaurant.id%4*10+extra}
    var body:some View{NavigationStack{ScrollView{VStack(alignment:.leading,spacing:18){
        ImageTile(asset:dish.image).frame(height:285).clipShape(RoundedRectangle(cornerRadius:24)).veloFrame{photo=$0}
        HStack{Text(dish.name).font(.largeTitle.bold());Spacer();Button{withAnimation(.spring(response:0.3,dampingFraction:0.55)){store.setDishFavorite(dish.id)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:store.favoriteDishes.contains(dish.id) ? "heart.fill":"heart").font(.title2).foregroundStyle(accent)}.buttonStyle(VeloPressStyle())}
        Text(dish.description).foregroundStyle(.secondary);Text("\(dish.weight) г").font(.subheadline.weight(.medium))
        VeloCard{VStack(alignment:.leading,spacing:12){Text("Добавить к блюду").font(.headline);choice(options[0],price:50,isOn:$option1);Divider();choice(options[1],price:70,isOn:$option2)}}
        VeloField(title:"Пожелания к блюду",text:$note,placeholder:"Например, без лука").onChange(of:note){v in if v.count>120{note=String(v.prefix(120))}}
        HStack{Text(rub(cost*quantity)).font(.title2.bold());Spacer();Button{withAnimation(.spring(response:0.24,dampingFraction:0.7)){quantity=max(1,quantity-1)}}label:{Image(systemName:"minus.circle.fill").font(.title2)}.buttonStyle(VeloPressStyle());Text("\(quantity)").font(.headline.monospacedDigit());Button{withAnimation(.spring(response:0.24,dampingFraction:0.7)){quantity=min(30,quantity+1)}}label:{Image(systemName:"plus.circle.fill").font(.title2)}.buttonStyle(VeloPressStyle())}
        }.padding(17)}.background(appBackground).navigationTitle("Блюдо").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Закрыть"){dismiss()}.disabled(adding)}}
        .safeAreaInset(edge:.bottom){VeloButton(title:adding ? "Добавлено":"Добавить · "+rub(cost*quantity),icon:adding ? "checkmark":"plus",disabled:adding){if !add(false){replace=true}}.veloFrame{target=$0}.padding(15).background(.regularMaterial)}
        .overlay{CartFlightLayer(flights:flights)}
        .confirmationDialog("Заменить корзину?",isPresented:$replace,titleVisibility:.visible){Button("Добавить из нового ресторана",role:.destructive){_ = add(true)};Button("Отмена",role:.cancel){}}message:{Text("В одном заказе блюда только из одного ресторана.")}}}
    func choice(_ label:String,price:Int,isOn:Binding<Bool>)->some View{
        Button{withAnimation(.spring(response:0.25,dampingFraction:0.75)){isOn.wrappedValue.toggle()}}label:{HStack{Image(systemName:isOn.wrappedValue ? "checkmark.circle.fill":"circle").foregroundStyle(accent);Text(label).foregroundStyle(.primary);Spacer();Text("+"+rub(price)).foregroundStyle(.secondary)}}.buttonStyle(VeloPressStyle())
    }
    private func add(_ force:Bool)->Bool{
        guard !adding else{return true}
        let ok=store.add(dish,restaurant:restaurant,quantity:quantity,option:[option1 ? options[0]:"",option2 ? options[1]:"",note].filter{!$0.isEmpty}.joined(separator:", "),extra:extra,replace:force)
        guard ok else{return false};adding=true;UIImpactFeedbackGenerator(style:.light).impactOccurred()
        if reduceMotion || photo.isEmpty || target.isEmpty{dismiss();return true}
        let f=CartFlight(asset:dish.image,from:CGPoint(x:photo.midX,y:photo.midY),to:CGPoint(x:target.midX,y:target.midY));flights=[f]
        DispatchQueue.main.asyncAfter(deadline:.now()+0.63){flights=[];UINotificationFeedbackGenerator().notificationOccurred(.success);dismiss()}
        return true
    }
}
struct FavoritesView:View {
    @EnvironmentObject var store:VeloStore
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var selected:Dish?
    @State private var cart=false
    @State private var ordered:Order?
    @State private var target:CGRect = .zero
    @State private var flights:[CartFlight]=[]
    @State private var pulse=false
    @State private var pending:Dish?
    @State private var pendingRect:CGRect = .zero
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:18){
        HStack{Text("Избранное").font(.largeTitle.bold());Spacer();Button{cart=true}label:{HStack{Image(systemName:"bag.fill");Text(rub(store.subtotal)).font(.subheadline.bold())}.padding(12).background(accent,in:Capsule()).foregroundStyle(.white).scaleEffect(pulse ? 1.08:1).veloFrame{target=$0}}.buttonStyle(VeloPressStyle())}
        if store.favorites.isEmpty && store.favoriteDishes.isEmpty{EmptyVelo(symbol:"heart",title:"Сохраняйте любимое",detail:"Рестораны и блюда появятся здесь.")}
        LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12){ForEach(store.catalog.restaurants.filter{store.favorites.contains($0.id)}){r in RestaurantCard(r:r)}}
        if !store.favoriteDishes.isEmpty{Text("Любимые блюда").font(.title2.bold());LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())]){ForEach(store.catalog.dishes.filter{store.favoriteDishes.contains($0.id)}){d in if let r=restaurant(d){DishCard(dish:d,restaurant:r,onAdd:{rect in add(d,rect)},action:{selected=d})}}}}
    }.padding(17)}
    .overlay{CartFlightLayer(flights:flights)}
    .sheet(item:$selected){d in if let r=restaurant(d){DishDetail(dish:d,restaurant:r)}}
    .sheet(isPresented:$cart){CartView(onOrder:{o in cart=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.36){ordered=o}})}
    .sheet(item:$ordered){o in NavigationStack{TrackingView(key:o.key,initial:o)}}
    .confirmationDialog("Заменить корзину?",isPresented:Binding(get:{pending != nil},set:{if !$0{pending=nil}}),titleVisibility:.visible){Button("Заменить и добавить",role:.destructive){if let d=pending{add(d,pendingRect,force:true)};pending=nil};Button("Отмена",role:.cancel){pending=nil}}
    }
    func restaurant(_ d:Dish)->Restaurant?{store.catalog.restaurants.first{$0.id==store.bag.first?.r && $0.menu.contains(d.id)} ?? store.catalog.restaurants.first{$0.main.contains(d.id)} ?? store.catalog.restaurants.first{$0.menu.contains(d.id)}}
    func add(_ d:Dish,_ rect:CGRect,force:Bool=false){
        guard let r=restaurant(d)else{return}
        if let prior=store.bag.first?.r,prior != r.id,!force{pending=d;pendingRect=rect;return}
        let old=store.subtotal
        withAnimation(.spring(response:0.30,dampingFraction:0.72)){_ = store.add(d,restaurant:r,replace:force)}
        guard old != store.subtotal || force else{return}
        UIImpactFeedbackGenerator(style:.light).impactOccurred()
        if !reduceMotion,!target.isEmpty,!rect.isEmpty,target.minY>=0{
            let f=CartFlight(asset:d.image,from:CGPoint(x:rect.midX,y:rect.midY),to:CGPoint(x:target.midX,y:target.midY));flights.append(f)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.6){flights.removeAll{$0.id==f.id};withAnimation(.spring(response:0.25,dampingFraction:0.5)){pulse=true};DispatchQueue.main.asyncAfter(deadline:.now()+0.18){withAnimation(.spring(response:0.24,dampingFraction:0.8)){pulse=false}}}
        }
    }
}
struct AddressEditor:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    @State private var city="moscow"
    @State private var text=""
    @State private var title=""
    @State private var flat=""
    @State private var entrance=""
    @State private var floor=""
    @State private var label="Дом"
    @State private var results:[LocationResult]=[]
    @State private var searching=false
    @State private var point:Point?;@State private var focus=UUID().uuidString;@State private var existingID:UUID?;@State private var errorText:String?
    var c:City?{store.catalog.cities[city]}
    var zone:Zone?{guard let p=point else{return nil};return store.catalog.zones.first{$0.city==city && $0.contains(p)}}
    var valid:Bool{point != nil && zone != nil && store.enabledZones[zone?.id ?? ""] != false && [title,flat,entrance,floor].allSatisfy{!$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}}
    var body:some View{NavigationStack{ScrollView{VStack(alignment:.leading,spacing:15){
        Picker("Город",selection:$city){Text("Москва").tag("moscow");Text("Казань").tag("kazan")}.pickerStyle(.segmented).onChange(of:city){_ in point=nil;title="";text="";results=[];existingID=nil;focus=UUID().uuidString}
        VeloField(title:"Улица, дом",text:$text,placeholder:"Введите адрес")
        if searching{ProgressView().frame(maxWidth:.infinity)}
        if let e=errorText{ConnectionNotice(text:e)}
        ForEach(results){r in Button{point=r.point;title=r.name;results=[];focus=UUID().uuidString}label:{VStack(alignment:.leading,spacing:3){Text(r.name).font(.headline);Text(r.caption).font(.caption).foregroundStyle(.secondary)}.frame(maxWidth:.infinity,alignment:.leading).padding(12).background(surface,in:RoundedRectangle(cornerRadius:15))}.buttonStyle(.plain)}
        if let c=c{VeloMap(center:point ?? c.center,pins:point.map{[MapPin(id:"address",title:"Адрес доставки",point:$0,symbol:"mappin")]} ?? [],focusKey:focus,pick:{p in point=p;if title.isEmpty{title=text}}).frame(height:286).clipShape(RoundedRectangle(cornerRadius:23))}
        Text("Коснитесь карты, чтобы уточнить место доставки. Метка сохраняется без смещения.").font(.caption).foregroundStyle(.secondary)
        if let z=zone{Label(store.enabledZones[z.id]==false ? "Зона временно закрыта":z.name,systemImage:store.enabledZones[z.id]==false ? "exclamationmark.triangle":"checkmark.circle.fill").foregroundStyle(store.enabledZones[z.id]==false ? Color.orange:Color.green).font(.subheadline.weight(.semibold))}
        else if point != nil{Text("Точка вне зоны доставки").foregroundStyle(.orange).font(.subheadline)}
        VeloField(title:"Адрес доставки",text:$title,placeholder:"Улица, дом")
        HStack{VeloField(title:"Квартира",text:$flat);VeloField(title:"Подъезд",text:$entrance);VeloField(title:"Этаж",text:$floor)}
        Text("Если квартира, подъезд или этаж не нужны, напишите «нет».").font(.caption).foregroundStyle(.secondary)
        VeloField(title:"Название",text:$label)
        VeloButton(title:"Доставить сюда",icon:"mappin.and.ellipse",disabled:!valid){if let p=point{store.saveAddress(Address(id:existingID ?? UUID(),city:city,title:title,point:p,flat:flat,entrance:entrance,floor:floor,label:label));dismiss()}}
        if !store.addresses.isEmpty{Text("Мои адреса").font(.title2.bold());ForEach(store.addresses){a in VeloCard{HStack{VStack(alignment:.leading){Text(a.label).font(.headline);Text(a.title).foregroundStyle(.secondary).font(.subheadline);Text(a.details).font(.caption).foregroundStyle(.secondary)};Spacer();Button{store.city=a.city;store.selectedAddressID=a.id;dismiss()}label:{Image(systemName:"checkmark.circle.fill").font(.title2)};Button{load(a)}label:{Image(systemName:"pencil")};Button(role:.destructive){store.addresses.removeAll{$0.id==a.id};if store.selectedAddressID==a.id{store.selectedAddressID=nil}}label:{Image(systemName:"trash")}}}}}
    }.padding(16)}.background(appBackground).navigationTitle("Адрес доставки").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Закрыть"){dismiss()}}}
    .onAppear{city=store.city}
    .task(id:text+"|"+city){let q=text;results=[];errorText=nil;guard q.count>=3,let c=c else{return};do{try await Task.sleep(nanoseconds:500_000_000);searching=true;defer{searching=false};let r=try await AddressSearch.find(q,city:c);if !Task.isCancelled{results=r}}catch{if !Task.isCancelled{errorText=error.localizedDescription}}}
    }}
    func load(_ a:Address){city=a.city;DispatchQueue.main.async{existingID=a.id;title=a.title;point=a.point;flat=a.flat;entrance=a.entrance;floor=a.floor;label=a.label;focus=UUID().uuidString}}
}
struct CartView:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    let onOrder:(Order)->Void
    @State private var pick=false
    @State private var how="Передать лично"
    @State private var comment=""
    @State private var pay="При получении"
    @State private var showAddress=false
    @State private var placing=false
    @State private var success:Order?
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var body:some View{NavigationStack{ScrollView{VStack(alignment:.leading,spacing:16){
        if store.bag.isEmpty{EmptyVelo(symbol:"bag",title:"Корзина пуста",detail:"Выберите ресторан и добавьте любимые блюда.")}
        else {
            ForEach(store.bag){item in VeloCard{HStack(spacing:12){ImageTile(asset:"d\(item.d).webp").frame(width:68,height:68).clipShape(RoundedRectangle(cornerRadius:14));VStack(alignment:.leading,spacing:5){Text(store.catalog.dish(item.d)?.name ?? item.name).font(.headline);if !item.opt.isEmpty{Text(item.opt).font(.caption).foregroundStyle(.secondary)};Text(rub(item.price*item.n)).font(.subheadline.bold())};Spacer();HStack(spacing:6){Button{withAnimation(.spring(response:0.28,dampingFraction:0.8)){store.change(item,delta:-1)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:"minus.circle.fill")};Text("\(item.n)").font(.subheadline.monospacedDigit());Button{withAnimation(.spring(response:0.28,dampingFraction:0.8)){store.change(item,delta:1)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:"plus.circle.fill")}}.font(.title3)}}}
            VeloCard{VStack(alignment:.leading,spacing:8){
                HStack{Image(systemName:"bicycle").foregroundStyle(accent);Text(store.delivery(pick)==0 ? "Бесплатная доставка":"До бесплатной доставки "+rub(max(0,1200-store.subtotal))).font(.subheadline.bold());Spacer()}
                GeometryReader{geo in ZStack(alignment:.leading){Capsule().fill(accent.opacity(0.12));Capsule().fill(accent).frame(width:geo.size.width*CGFloat(store.delivery(pick)==0 ? 1:min(1,Double(store.subtotal)/1200)))}}.frame(height:7).animation(.spring(response:0.35,dampingFraction:0.8),value:store.subtotal)
            }}
            Text("Получение заказа").font(.title2.bold())
            HStack(spacing:8){ForEach([false,true],id:\.self){v in Button{withAnimation(.spring(response:0.30,dampingFraction:0.8)){pick=v}}label:{HStack{Image(systemName:v ? "storefront":"bicycle");Text(v ? "Самовывоз":"Доставка").fontWeight(.semibold)}.font(.subheadline).frame(maxWidth:.infinity).padding(12).background(pick==v ? accent.opacity(0.13):surface,in:RoundedRectangle(cornerRadius:15)).foregroundStyle(pick==v ? accent:Color.primary)}.buttonStyle(VeloPressStyle())}}
            if !pick{Button{showAddress=true}label:{VeloCard{HStack{Image(systemName:"mappin.and.ellipse").foregroundStyle(accent);VStack(alignment:.leading,spacing:2){Text(store.address?.title ?? "Выбрать адрес").font(.headline);Text(store.address?.details ?? "Квартира, подъезд, этаж").foregroundStyle(.secondary).font(.caption)};Spacer();Image(systemName:"chevron.right").foregroundStyle(.secondary)}}}.buttonStyle(.plain)
                VeloCard{VStack(alignment:.leading,spacing:12){Text("Как вручить заказ").font(.headline);ForEach(["Передать лично","Оставить у двери"],id:\.self){option in Button{how=option}label:{HStack{Image(systemName:option=="Передать лично" ? "person":"door.left.hand.open");Text(option);Spacer();Image(systemName:how==option ? "checkmark.circle.fill":"circle").foregroundStyle(accent)}}.buttonStyle(.plain)};VeloField(title:"Комментарий",text:$comment,placeholder:"Код домофона, пожелания")}}}
            VeloCard{VStack(alignment:.leading,spacing:12){Text("Оплата").font(.headline);Label("При получении",systemImage:"banknote").foregroundStyle(.primary);Text("Оплата картой и СБП ещё не подключена к серверу.").font(.caption).foregroundStyle(.secondary)}}
            VeloCard{VStack(spacing:10){HStack{Text("Блюда");Spacer();Text(rub(store.subtotal))};HStack{Text("Доставка");Spacer();Text(store.delivery(pick)==0 ? "Бесплатно":rub(store.delivery(pick)))};Divider();HStack{Text("Итого").font(.title3.bold());Spacer();Text(rub(store.subtotal+store.delivery(pick))).font(.title2.bold())}}}
            if !store.signedIn{LoginCard()}else if let e=store.profileError{ConnectionNotice(text:e)}
        }
    }.padding(16)}.background(appBackground).navigationTitle("Корзина").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.navigationBarTrailing){Button("Закрыть"){dismiss()}.disabled(placing)}}
    .safeAreaInset(edge:.bottom){if !store.bag.isEmpty{VeloButton(title:placing ? "Оформляем…":"Оформить · "+rub(store.subtotal+store.delivery(pick)),disabled:placing || !store.signedIn || !store.profileReady || (!pick && store.address?.complete != true)){Task{placing=true;defer{placing=false};do{let o=try await store.checkout(pick:pick,how:how,comment:comment,pay:pay);withAnimation(reduceMotion ? nil:.spring(response:0.42,dampingFraction:0.72)){success=o};UINotificationFeedbackGenerator().notificationOccurred(.success);try? await Task.sleep(nanoseconds:reduceMotion ? 150_000_000:900_000_000);dismiss();onOrder(o)}catch{store.error=error.localizedDescription;await store.refresh()}}}.padding(14).background(.regularMaterial)}}
    .overlay{if let confirmed=success{ZStack{appBackground.ignoresSafeArea();VStack(spacing:16){Image(systemName:"checkmark.circle.fill").font(.system(size:86,weight:.medium)).foregroundStyle(accent);Text("Заказ оформлен").font(.largeTitle.bold());Text("№\(confirmed.id)").font(.headline).foregroundStyle(.secondary);Text("Открываем отслеживание…").font(.subheadline).foregroundStyle(.secondary)}.transition(.scale(scale:0.8).combined(with:.opacity))}}}
    .interactiveDismissDisabled(placing)
    .sheet(isPresented:$showAddress){AddressEditor()}}}
}
struct ProfileView:View {
    @EnvironmentObject var store:VeloStore;@Binding var showAddress:Bool
    
    @State private var confirm=false
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:17){Text("Профиль").font(.largeTitle.bold())
        if !store.signedIn{LoginCard()}else{VeloCard{HStack{Image(systemName:"person.crop.circle.fill").font(.system(size:50)).foregroundStyle(accent);VStack(alignment:.leading){Text(store.person.name.isEmpty ? "Аккаунт Velo":store.person.name).font(.title2.bold());Text(store.accountEmail).font(.subheadline).foregroundStyle(.secondary);Text(store.profileReady && store.profileError==nil ? "Синхронизировано с Velo":"Синхронизация…").font(.caption).foregroundStyle(store.profileReady ? Color.green:Color.secondary)};Spacer()}};VeloCard{VStack(alignment:.leading,spacing:12){VeloField(title:"Имя",text:$store.person.name);VeloField(title:"Телефон",text:$store.person.phone,keyboard:.phonePad);VeloField(title:"Комментарий",text:$store.person.note);if let e=store.profileError{ConnectionNotice(text:e)}}}}
        Button{showAddress=true}label:{VeloCard{HStack{Label("Мои адреса",systemImage:"mappin.and.ellipse");Spacer();Text("\(store.addresses.count)").foregroundStyle(.secondary);Image(systemName:"chevron.right")}}}.buttonStyle(.plain)
        VeloCard{VStack(alignment:.leading,spacing:10){Text("Оформление").font(.headline);Picker("Тема",selection:$store.theme){Text("Системная").tag(0);Text("Светлая").tag(1);Text("Тёмная").tag(2)}.pickerStyle(.segmented)}}
        if store.signedIn{VeloCard{VStack(alignment:.leading,spacing:8){Label("История",systemImage:"receipt").font(.headline);Text("Заказов в аккаунте: \(store.orders.count)").foregroundStyle(.secondary)} };VeloButton(title:"Выйти из аккаунта",icon:"rectangle.portrait.and.arrow.right",secondary:true){confirm=true}}
        Text("Velo 5.6 · нативное приложение").font(.caption).foregroundStyle(.secondary)
    }.padding(17)}.confirmationDialog("Выйти из Velo?",isPresented:$confirm){Button("Выйти",role:.destructive){Task{await store.logout()}};Button("Отмена",role:.cancel){}}}
}
