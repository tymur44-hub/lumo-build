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
                HStack(spacing:0){ForEach(CustomerTab.allCases,id:\.self){t in Button{withAnimation(.easeInOut(duration:0.18)){tab=t}}label:{VStack(spacing:4){Image(systemName:tab==t && t != .search ? t.icon+".fill":t.icon).font(.system(size:23,weight:tab==t ? .semibold:.regular));Text(t.rawValue).font(.system(size:10,weight:tab==t ? .semibold:.regular)).lineLimit(1)}.frame(maxWidth:.infinity).foregroundStyle(tab==t ? accent:Color.secondary)}.buttonStyle(.plain)}}
                .padding(.top,10).padding(.bottom,6)
            }.background(surface).overlay(alignment:.top){Divider().opacity(0.55)}}
            .toolbar(.hidden,for:.navigationBar)
        }
        .sheet(isPresented:$showAddress){AddressEditor()}
        .sheet(isPresented:$showCart){CartView(onOrder:{o in showCart=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.35){active=o}})}
        .fullScreenCover(item:$active){o in NavigationStack{TrackingView(key:o.key,initial:o)}}
    }
}
struct SearchDishMatch:Identifiable {let dish:Dish;let restaurant:Restaurant;var id:String{"\(restaurant.id)-\(dish.id)"}}
struct CatalogView:View {
    @EnvironmentObject var store:VeloStore
    let searchMode:Bool
    @Binding var showAddress:Bool;@Binding var showCart:Bool
    @State private var query="";@State private var category="";@State private var filter="Все";@State private var slide=0
    @State private var chosen:SearchDishMatch?;@State private var replacement:SearchDishMatch?;@State private var pendingRect:CGRect = .zero
    @State private var target:CGRect = .zero;@State private var pulse=false;@State private var flights:[CartFlight]=[]
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var filtered:[Restaurant]{
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        var list=store.catalog.restaurants.filter{(category.isEmpty || $0.category==category) && (q.isEmpty || $0.name.lowercased().contains(q) || $0.category.lowercased().contains(q) || $0.menu.contains{store.catalog.dish($0)?.name.lowercased().contains(q)==true})}
        if filter=="Бесплатная доставка"{list=list.filter{$0.id==1 || $0.id%3==0}}
        if filter=="Быстрее"{list.sort{$0.minutes<$1.minutes}}
        if filter=="Рейтинг"{list.sort{$0.rating>$1.rating}}
        return list
    }
    var dishes:[SearchDishMatch]{
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines);guard !q.isEmpty else{return []}
        return store.catalog.dishes.filter{$0.name.localizedCaseInsensitiveContains(q)}.compactMap{d in
            let restaurants=filtered.filter{$0.menu.contains(d.id)}
            guard let r=restaurants.first(where:{$0.id==store.bag.first?.r}) ?? restaurants.first(where:{$0.main.contains(d.id)}) ?? restaurants.first else{return nil}
            return SearchDishMatch(dish:d,restaurant:r)
        }
    }
    var body:some View {
        ScrollView{LazyVStack(alignment:.leading,spacing:17){
            HStack{if searchMode{Text("Поиск").font(.system(size:36,weight:.heavy));Spacer()}else{BrandHeader()};cartPill}
            if !searchMode{addressRow}
            if let error=store.connectionError{ConnectionNotice(text:error)}else if !store.catalogIsLive{Text("Каталог на устройстве · обновится при подключении").font(.caption).foregroundStyle(.secondary)}
            HStack(spacing:10){Image(systemName:"magnifyingglass").foregroundStyle(.secondary);TextField("Найти ресторан или блюдо",text:$query).submitLabel(.search);if !query.isEmpty{Button{query=""}label:{Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)}}}.padding(14).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:17))
            if !searchMode && query.isEmpty{hero}
            ScrollView(.horizontal,showsIndicators:false){HStack(spacing:10){CategoryChip(title:"Все",selected:category.isEmpty,icon:"square.grid.2x2"){category=""};ForEach(store.catalog.categories,id:\.self){c in CategoryChip(title:c,selected:category==c,icon:categoryIcon(c),asset:categoryAsset(c)){withAnimation(.easeInOut(duration:0.2)){category=category==c ? "":c}}}}}
            ScrollView(.horizontal,showsIndicators:false){HStack(spacing:8){ForEach(["Все","Быстрее","Рейтинг","Бесплатная доставка"],id:\.self){f in Button{withAnimation(.easeInOut(duration:0.2)){filter=f}}label:{HStack(spacing:5){if f != "Все"{Image(systemName:f=="Быстрее" ? "bolt.fill":f=="Рейтинг" ? "star.fill":"bicycle")};Text(f).lineLimit(1)}.font(.subheadline.weight(.semibold)).padding(.horizontal,13).padding(.vertical,10).background(filter==f ? accent:Color(uiColor:.tertiarySystemFill),in:Capsule()).foregroundStyle(filter==f ? Color.white:Color.primary)}.buttonStyle(VeloPressStyle())}}}
            if !dishes.isEmpty{Text("Блюда").font(.title2.bold());ForEach(dishes){m in dishRow(m)}}
            Text(query.isEmpty ? "Рестораны":"Рестораны по запросу").font(.system(size:25,weight:.heavy))
            if filtered.isEmpty && dishes.isEmpty{EmptyVelo(symbol:"magnifyingglass",title:"Ничего не нашли",detail:"Попробуйте другой запрос или выберите категорию.")}
            ForEach(filtered){r in RestaurantCard(r:r,compact:true)}
        }.padding(16)}.scrollDismissesKeyboard(.interactively)
        .overlay{CartFlightLayer(flights:flights)}
        .sheet(item:$chosen){m in DishDetail(dish:m.dish,restaurant:m.restaurant)}
        .confirmationDialog("Заменить корзину?",isPresented:Binding(get:{replacement != nil},set:{if !$0{replacement=nil}}),titleVisibility:.visible){Button("Добавить из нового ресторана",role:.destructive){if let m=replacement{add(m,rect:pendingRect,force:true)};replacement=nil};Button("Отмена",role:.cancel){replacement=nil}}
    }
    var cartPill:some View{Button{showCart=true}label:{HStack(spacing:7){Image(systemName:"bag.fill");Text(rub(store.subtotal)).font(.subheadline.bold()).monospacedDigit()}.padding(.horizontal,14).padding(.vertical,11).foregroundStyle(.white).background(ink,in:Capsule()).scaleEffect(pulse ? 1.12:1).veloFrame{target=$0}}.buttonStyle(VeloPressStyle())}
    var addressRow:some View{Button{showAddress=true}label:{HStack(spacing:9){Image(systemName:"mappin.and.ellipse").font(.title3.weight(.semibold)).foregroundStyle(accent);Text((store.currentCity?.name ?? "Выберите город")+" · "+(store.address?.title ?? "Куда доставить?" )).font(.subheadline.weight(.semibold)).foregroundStyle(.primary).lineLimit(1);Image(systemName:"chevron.down").font(.caption.bold()).foregroundStyle(.secondary);Spacer()}.padding(.vertical,5)}.buttonStyle(VeloPressStyle())}
    var hero:some View{VStack(spacing:8){
        TabView(selection:$slide){ForEach(0..<4){n in ZStack(alignment:.leading){ImageTile(asset:["hero.webp","d1.webp","d2.webp","d21.webp"][n]);LinearGradient(colors:[n==0 ? Color(red:0.89,green:0.22,blue:0.01):Color.black.opacity(0.82),n==0 ? accent.opacity(0.85):Color.black.opacity(0.3),Color.clear],startPoint:.leading,endPoint:.trailing)
            VStack(alignment:.leading,spacing:8){Text(["Любимое\nуже в пути","Горячая\nпицца","Свежие\nроллы","Кофейная\nпауза"][n]).font(.system(size:29,weight:.heavy)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.8)
                if n==0{Text("Бесплатная доставка от 1 200 ₽").font(.caption.weight(.semibold)).foregroundStyle(.white)}else if let r=store.catalog.restaurants.first(where:{$0.id==[0,1,2,9][n]}){NavigationLink{RestaurantView(restaurant:r)}label:{Label("Выбрать блюда",systemImage:"arrow.up.right").font(.caption.bold()).foregroundStyle(ink).padding(.horizontal,12).padding(.vertical,8).background(.white,in:Capsule())}.buttonStyle(VeloPressStyle())}
            }.padding(18)
        }.clipShape(RoundedRectangle(cornerRadius:24)).tag(n)}}.tabViewStyle(.page(indexDisplayMode:.never)).frame(height:167).clipShape(RoundedRectangle(cornerRadius:24))
        HStack(spacing:6){ForEach(0..<4){n in Button{withAnimation(reduceMotion ? nil:.easeInOut(duration:0.25)){slide=n}}label:{Capsule().fill(n==slide ? accent:Color.secondary.opacity(0.25)).frame(width:n==slide ? 19:6,height:6)}.buttonStyle(.plain).accessibilityLabel("Предложение \(n+1)")}}
    }}
    func categoryAsset(_ c:String)->String?{store.catalog.restaurants.first{$0.category==c}.flatMap{$0.main.first}.map{"d\($0).webp"}}
    func categoryIcon(_ c:String)->String{switch c{case "Пицца":return "takeoutbag.and.cup.and.straw";case "Кофе":return "cup.and.saucer";case "Десерты":return "birthday.cake";case "Салаты":return "leaf";default:return "fork.knife"}}
    func dishRow(_ m:SearchDishMatch)->some View{SearchDishRow(match:m,action:{chosen=m},onAdd:{rect in add(m,rect:rect)})}
    func add(_ m:SearchDishMatch,rect:CGRect,force:Bool=false){
        if let prior=store.bag.first?.r,prior != m.restaurant.id,!force{replacement=m;pendingRect=rect;return}
        guard store.add(m.dish,restaurant:m.restaurant,replace:force)else{return};UIImpactFeedbackGenerator(style:.light).impactOccurred()
        if !reduceMotion,!rect.isEmpty,!target.isEmpty{let f=CartFlight(asset:m.dish.image,from:CGPoint(x:rect.midX,y:rect.midY),to:CGPoint(x:target.midX,y:target.midY));flights.append(f);DispatchQueue.main.asyncAfter(deadline:.now()+0.60){flights.removeAll{$0.id==f.id};withAnimation(.spring(response:0.25,dampingFraction:0.55)){pulse=true};DispatchQueue.main.asyncAfter(deadline:.now()+0.16){withAnimation(.spring(response:0.24,dampingFraction:0.8)){pulse=false}}}}
    }
}
struct SearchDishRow:View{
    let match:SearchDishMatch;let action:()->Void;let onAdd:(CGRect)->Void
    @State private var photo:CGRect = .zero
    var body:some View{HStack(spacing:12){Button(action:action){HStack(spacing:12){ImageTile(asset:match.dish.image).frame(width:82,height:82).clipShape(RoundedRectangle(cornerRadius:15)).veloFrame{photo=$0};VStack(alignment:.leading,spacing:5){Text(match.dish.name).font(.headline);Text(match.restaurant.name).font(.caption).foregroundStyle(.secondary);Text(rub(match.dish.price+match.restaurant.id%4*10)).font(.headline.bold())}.foregroundStyle(.primary).frame(maxWidth:.infinity,alignment:.leading)}}.buttonStyle(VeloPressStyle());Button{onAdd(photo)}label:{Image(systemName:"plus").font(.system(size:18,weight:.bold)).foregroundStyle(.white).frame(width:40,height:40).background(accent,in:RoundedRectangle(cornerRadius:14))}.buttonStyle(VeloPressStyle())}.padding(8).background(surface,in:RoundedRectangle(cornerRadius:19))}
}
struct CategoryChip:View {let title:String;let selected:Bool;let icon:String;var asset:String?=nil;let action:()->Void
    var body:some View{Button(action:action){VStack(spacing:5){Group{if let asset=asset{ImageTile(asset:asset).frame(width:59,height:56).clipShape(RoundedRectangle(cornerRadius:14))}else{Image(systemName:icon).font(.system(size:24,weight:.medium)).frame(width:59,height:56).foregroundStyle(selected ? .white:accent)}};Text(title).font(.caption2.weight(.bold)).foregroundStyle(selected ? Color.white:Color.primary).lineLimit(1).minimumScaleFactor(0.65)}.frame(width:71).padding(.vertical,7).background(selected ? accent:surface,in:RoundedRectangle(cornerRadius:19))}.buttonStyle(VeloPressStyle())}
}
struct RestaurantCard:View {
    @EnvironmentObject var store:VeloStore
    let r:Restaurant;var compact=false
    var body:some View{ZStack(alignment:.topTrailing){
        NavigationLink{RestaurantView(restaurant:r)}label:{Group{if compact{HStack(spacing:12){ImageTile(asset:r.image).frame(width:111,height:91).clipShape(RoundedRectangle(cornerRadius:15));information;Spacer(minLength:12)}}else{VStack(alignment:.leading,spacing:9){ImageTile(asset:r.image).frame(height:145).clipShape(RoundedRectangle(cornerRadius:16));information}}}.padding(8).background(surface,in:RoundedRectangle(cornerRadius:22))}.buttonStyle(VeloPressStyle())
        Button{withAnimation(.spring(response:0.27,dampingFraction:0.66)){store.setFavorite(r.id)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:store.favorites.contains(r.id) ? "heart.fill":"heart").font(.system(size:15,weight:.semibold)).foregroundStyle(store.favorites.contains(r.id) ? accent:Color.primary).frame(width:29,height:29).background(surface,in:Circle())}.buttonStyle(VeloPressStyle()).padding(12)
    }}
    var information:some View{VStack(alignment:.leading,spacing:6){Text(r.name).font(.system(size:18,weight:.heavy)).foregroundStyle(.primary).lineLimit(1).padding(.trailing,compact ? 12:0);HStack(spacing:5){Image(systemName:"star.fill").foregroundStyle(accent);Text(String(format:"%.1f",r.rating));Text("·");Text("\(r.minutes)–\(r.minutes+10) мин")}.font(.caption.weight(.semibold)).foregroundStyle(.secondary).lineLimit(1);Text(r.id%3==0 || r.id==1 ? "Доставка бесплатно":r.category).font(.caption.weight(.medium)).foregroundStyle(r.id%3==0 || r.id==1 ? accent:Color.secondary).lineLimit(1)}.frame(maxWidth:.infinity,alignment:.leading)}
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
    @Environment(\.dismiss) var dismiss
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
            ZStack(alignment:.top){ImageTile(asset:restaurant.image).frame(height:235).clipShape(RoundedRectangle(cornerRadius:25));HStack{MapCircleButton(icon:"chevron.left",label:"Назад"){dismiss()};Spacer();MapCircleButton(icon:store.favorites.contains(restaurant.id) ? "heart.fill":"heart",label:"Избранное"){withAnimation(.spring(response:0.3,dampingFraction:0.65)){store.setFavorite(restaurant.id)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}}.padding(12)}
            VStack(alignment:.leading,spacing:8){Text(restaurant.name).font(.system(size:36,weight:.heavy)).lineLimit(2).minimumScaleFactor(0.75);Text(restaurant.category+" · "+(store.currentCity?.name ?? "")).foregroundStyle(.secondary).font(.subheadline)
                HStack(spacing:9){Label(String(format:"%.1f",restaurant.rating),systemImage:"star.fill").foregroundStyle(accent);Text("·");Label("\(restaurant.minutes)–\(restaurant.minutes+10) мин",systemImage:"clock");Spacer(minLength:0);Label(restaurant.id%3==0 || restaurant.id==1 ? "0 ₽":"99 ₽",systemImage:"bicycle")}.font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)}
            TextField("Найти блюдо",text:$query).padding(13).background(surface,in:RoundedRectangle(cornerRadius:15))
            ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(["Все","Популярное","Основное","Салаты","Супы","Десерты","Напитки"],id:\.self){s in Button{withAnimation(.easeInOut(duration:0.24)){section=s}}label:{Text(s).font(.subheadline.weight(.semibold)).padding(12).background(section==s ? accent:Color(uiColor:.tertiarySystemFill),in:Capsule()).foregroundStyle(section==s ? Color.white:Color.primary)}.buttonStyle(VeloPressStyle())}}}
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12){ForEach(displayed){d in DishCard(dish:d,restaurant:restaurant,onAdd:{rect in quickAdd(d,rect:rect)},action:{selected=d}).transition(.opacity.combined(with:.scale(scale:0.96)))}}
        }.padding(16)}
        .background(appBackground).toolbar(.hidden,for:.navigationBar)
        .safeAreaInset(edge:.bottom,spacing:0){VStack(spacing:8){
            if store.bag.first?.r==restaurant.id{DeliveryThreshold(subtotal:store.subtotal,free:store.delivery(false)==0).transition(.move(edge:.bottom).combined(with:.opacity))}
            Button{showCart=true}label:{HStack{Image(systemName:"bag.fill").font(.headline).scaleEffect(pulse ? 1.28:1);Text("Корзина").font(.headline);Spacer();Text(rub(store.subtotal)).font(.headline.monospacedDigit());Image(systemName:"chevron.right").font(.caption.bold())}.foregroundStyle(.white).padding(16).background(accent,in:RoundedRectangle(cornerRadius:19)).scaleEffect(pulse ? 1.025:1).veloFrame{cartFrame=$0}}
                .buttonStyle(VeloPressStyle()).accessibilityLabel("Корзина, "+rub(store.subtotal))
        }.padding(.horizontal,14).padding(.vertical,10).background(.regularMaterial)}
        .overlay{CartFlightLayer(flights:flights)}
        .sheet(item:$selected){d in DishDetail(dish:d,restaurant:restaurant)}
        .sheet(isPresented:$showCart){CartView(onOrder:{o in showCart=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.36){ordered=o}})}
        .fullScreenCover(item:$ordered){o in NavigationStack{TrackingView(key:o.key,initial:o)}}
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
                ImageTile(asset:dish.image).frame(height:139).clipShape(RoundedRectangle(cornerRadius:17)).veloFrame{photo=$0}
                Text(dish.name).font(.headline).foregroundStyle(.primary).lineLimit(2)
                Text(dish.description).font(.caption).foregroundStyle(.secondary).lineLimit(2);Text("\(dish.weight) г").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)}.buttonStyle(VeloPressStyle())
            HStack(spacing:4){Text(rub(dish.price+restaurant.id%4*10)).font(.subheadline.bold()).foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.72);Spacer(minLength:0)
                if let item=item,onAdd != nil{
                    Button{withAnimation(.spring(response:0.26,dampingFraction:0.8)){store.change(item,delta:-1)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:"minus").font(.system(size:12,weight:.bold)).frame(width:25,height:32)}.buttonStyle(VeloPressStyle()).accessibilityLabel("Убрать "+dish.name)
                    Text("\(item.n)").font(.caption.bold().monospacedDigit()).transition(.opacity)
                }
                Button{if let onAdd=onAdd{onAdd(photo)}else{action()}}label:{Image(systemName:"plus").font(.system(size:17,weight:.bold)).foregroundStyle(.white).frame(width:37,height:37).background(accent,in:RoundedRectangle(cornerRadius:13))}.buttonStyle(VeloPressStyle()).accessibilityLabel("Добавить "+dish.name)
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
        ZStack(alignment:.top){ImageTile(asset:dish.image).frame(height:305).clipShape(RoundedRectangle(cornerRadius:25)).veloFrame{photo=$0};HStack{MapCircleButton(icon:"chevron.left",label:"Закрыть"){if !adding{dismiss()}};Spacer();Button{withAnimation(.spring(response:0.3,dampingFraction:0.55)){store.setDishFavorite(dish.id)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:store.favoriteDishes.contains(dish.id) ? "heart.fill":"heart").font(.title2).foregroundStyle(accent).frame(width:46,height:46).background(surface,in:Circle())}.buttonStyle(VeloPressStyle())}.padding(12)}
        Text(dish.name).font(.system(size:34,weight:.heavy));Text("\(dish.weight) г").font(.subheadline.weight(.medium)).foregroundStyle(.secondary);Text(dish.description).font(.body)
        VeloCard{VStack(alignment:.leading,spacing:12){Text("Добавить к блюду").font(.headline);choice(options[0],price:50,isOn:$option1);Divider();choice(options[1],price:70,isOn:$option2)}}
        VeloField(title:"Пожелания к блюду",text:$note,placeholder:"Например, без лука").onChange(of:note){v in if v.count>120{note=String(v.prefix(120))}}
        HStack{Text(rub(cost*quantity)).font(.title2.bold());Spacer();Button{withAnimation(.spring(response:0.24,dampingFraction:0.7)){quantity=max(1,quantity-1)}}label:{Image(systemName:"minus.circle.fill").font(.title2)}.buttonStyle(VeloPressStyle());Text("\(quantity)").font(.headline.monospacedDigit());Button{withAnimation(.spring(response:0.24,dampingFraction:0.7)){quantity=min(30,quantity+1)}}label:{Image(systemName:"plus.circle.fill").font(.title2)}.buttonStyle(VeloPressStyle())}
        }.padding(17)}.background(appBackground).toolbar(.hidden,for:.navigationBar)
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
    @State private var favoriteMode=0
    @State private var cart=false
    @State private var ordered:Order?
    @State private var target:CGRect = .zero
    @State private var flights:[CartFlight]=[]
    @State private var pulse=false
    @State private var pending:Dish?
    @State private var pendingRect:CGRect = .zero
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:16){
        HStack{Text("Избранное").font(.system(size:34,weight:.heavy));Spacer();Button{cart=true}label:{HStack{Image(systemName:"bag.fill");Text(rub(store.subtotal)).font(.subheadline.bold())}.padding(12).background(ink,in:Capsule()).foregroundStyle(.white).scaleEffect(pulse ? 1.08:1).veloFrame{target=$0}}.buttonStyle(VeloPressStyle())}
        VeloSegments(labels:["Рестораны","Блюда"],symbols:["fork.knife","takeoutbag.and.cup.and.straw"],selection:$favoriteMode)
        if favoriteMode==0{let restaurants=store.catalog.restaurants.filter{store.favorites.contains($0.id)};if restaurants.isEmpty{EmptyVelo(symbol:"heart",title:"Любимые рестораны",detail:"Нажмите на сердечко, чтобы сохранить ресторан.")};ForEach(restaurants){r in RestaurantCard(r:r)}}
        else{let dishes=store.catalog.dishes.filter{store.favoriteDishes.contains($0.id)};if dishes.isEmpty{EmptyVelo(symbol:"heart",title:"Любимые блюда",detail:"Сохраните блюдо сердечком в его карточке.")};LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12){ForEach(dishes){d in if let r=restaurant(d){DishCard(dish:d,restaurant:r,onAdd:{rect in add(d,rect)},action:{selected=d})}}}}
    }.padding(17)}
    .overlay{CartFlightLayer(flights:flights)}
    .sheet(item:$selected){d in if let r=restaurant(d){DishDetail(dish:d,restaurant:r)}}
    .sheet(isPresented:$cart){CartView(onOrder:{o in cart=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.36){ordered=o}})}
    .fullScreenCover(item:$ordered){o in NavigationStack{TrackingView(key:o.key,initial:o)}}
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
    @State private var removing:Address?
    var sorted:[Address]{store.addresses.sorted{($0.id==store.selectedAddressID ? 0:1)<($1.id==store.selectedAddressID ? 0:1)}}
    var body:some View{NavigationStack{
        ScrollView{VStack(alignment:.leading,spacing:16){
            VeloScreenHeader(title:"Мои адреса",icon:"xmark",action:{dismiss()})
            if let error=store.profileError{ConnectionNotice(text:error)}
            if sorted.isEmpty{EmptyVelo(symbol:"mappin.and.ellipse",title:"Куда доставить?",detail:"Добавьте адрес дома или работы, чтобы выбирать его в заказе.")}
            ForEach(sorted){a in addressRow(a)}
            NavigationLink{AddressForm(existing:nil,defaultCity:store.city){a in store.saveAddress(a);dismiss()}}label:{HStack{Image(systemName:"plus.circle.fill").font(.title2);Text("Добавить адрес").font(.headline);Spacer();Image(systemName:"chevron.right").font(.caption.bold())}.foregroundStyle(accent).padding(16).frame(maxWidth:.infinity).background(surface,in:RoundedRectangle(cornerRadius:20))}.buttonStyle(VeloPressStyle())
        }.padding(16)}.background(appBackground)
        .toolbar(.hidden,for:.navigationBar)
        .confirmationDialog("Удалить адрес?",isPresented:Binding(get:{removing != nil},set:{if !$0{removing=nil}}),titleVisibility:.visible){Button("Удалить",role:.destructive){if let a=removing{withAnimation(.easeInOut(duration:0.22)){store.removeAddress(a)}};removing=nil};Button("Отмена",role:.cancel){removing=nil}}
    }}
    func addressRow(_ a:Address)->some View{
        let selected=store.selectedAddressID==a.id
        return VStack(spacing:0){
            Button{store.selectAddress(a);UISelectionFeedbackGenerator().selectionChanged();dismiss()}label:{HStack(alignment:.top,spacing:12){
                Image(systemName:a.label.lowercased().contains("работ") ? "briefcase.fill":"house.fill").font(.system(size:20,weight:.semibold)).foregroundStyle(accent).frame(width:44,height:44).background(accent.opacity(0.10),in:RoundedRectangle(cornerRadius:14))
                VStack(alignment:.leading,spacing:5){HStack(spacing:6){Text(a.label.isEmpty ? "Адрес":a.label).font(.headline);if selected{Text("Выбран").font(.caption2.bold()).foregroundStyle(accent)}};Text(a.title).font(.subheadline.weight(.medium));Text(a.details).font(.caption).foregroundStyle(.secondary);Text(store.catalog.cities[a.city]?.name ?? a.city).font(.caption2).foregroundStyle(.secondary)}.foregroundStyle(Color.primary).frame(maxWidth:.infinity,alignment:.leading)
                Image(systemName:selected ? "checkmark.circle.fill":"circle").font(.title2).foregroundStyle(selected ? accent:Color.secondary.opacity(0.5))
            }.padding(15).contentShape(Rectangle())}.buttonStyle(VeloPressStyle())
            Divider().padding(.horizontal,15)
            HStack{NavigationLink{AddressForm(existing:a,defaultCity:a.city){edited in store.saveAddress(edited);dismiss()}}label:{Label("Изменить",systemImage:"pencil").font(.subheadline.weight(.semibold)).foregroundStyle(accent)}.buttonStyle(VeloPressStyle());Spacer();Button{removing=a}label:{Image(systemName:"trash").font(.system(size:17,weight:.medium)).foregroundStyle(.secondary).frame(width:44,height:40)}.buttonStyle(VeloPressStyle()).accessibilityLabel("Удалить адрес")}.padding(.horizontal,15)
        }.background(surface,in:RoundedRectangle(cornerRadius:21)).overlay(RoundedRectangle(cornerRadius:21).strokeBorder(selected ? accent.opacity(0.4):Color.secondary.opacity(0.11),lineWidth:1))
    }
}
struct AddressForm:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    @FocusState private var searchingField:Bool
    let existing:Address?;let onSave:(Address)->Void
    @State private var city:String;@State private var query:String
    @State private var title:String;@State private var flat:String;@State private var entrance:String;@State private var floor:String;@State private var label:String
    @State private var results:[LocationResult]=[];@State private var loading=false;@State private var errorText:String?
    @State private var point:Point?;@State private var focus=UUID().uuidString;@State private var confirmedQuery:String?;@State private var manualPin=false
    @State private var nonce=0;@State private var explicit=false;@State private var reverseTask:Task<Void,Never>?
    init(existing:Address?,defaultCity:String,onSave:@escaping(Address)->Void){self.existing=existing;self.onSave=onSave
        _city=State(initialValue:existing?.city ?? defaultCity);_query=State(initialValue:existing?.title ?? "");_title=State(initialValue:existing?.title ?? "");_flat=State(initialValue:existing?.flat ?? "");_entrance=State(initialValue:existing?.entrance ?? "");_floor=State(initialValue:existing?.floor ?? "");_label=State(initialValue:existing?.label ?? "Дом");_point=State(initialValue:existing?.point);_confirmedQuery=State(initialValue:existing?.title)
    }
    var c:City?{store.catalog.cities[city]}
    var zone:Zone?{guard let p=point else{return nil};return store.catalog.zones.first{$0.city==city && $0.contains(p)}}
    var allowed:Bool{zone.map{store.enabledZones[$0.id] != false}==true}
    var valid:Bool{point != nil && allowed && (!manualPin || AddressSearch.queryParts(title) != nil) && [title,flat,entrance,floor].allSatisfy{!$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}}
    var searchID:String{"\(city)|\(query)|\(nonce)"}
    var body:some View{
        ScrollView{VStack(alignment:.leading,spacing:15){
            VeloScreenHeader(title:existing==nil ? "Добавить адрес":"Изменить адрес",icon:"chevron.left",action:{dismiss()})
            VeloSegments(labels:["Москва","Казань"],symbols:["mappin","mappin"],selection:Binding(get:{city=="kazan" ? 1:0},set:{changeCity($0==1 ? "kazan":"moscow")}))
            searchBox
            if loading{HStack(spacing:8){ProgressView().tint(accent);Text("Ищем адрес…").font(.subheadline).foregroundStyle(.secondary)}.padding(.horizontal,6)}
            if let e=errorText{ConnectionNotice(text:e)}
            if !results.isEmpty{VStack(spacing:0){ForEach(results){r in resultRow(r);if r.id != results.last?.id{Divider().padding(.leading,50)}}}.background(surface,in:RoundedRectangle(cornerRadius:19))}
            if let c=c{map(c)}
            if point != nil{addressSummary;details}else{Text("Введите улицу и номер дома или выберите точку на карте.").font(.subheadline).foregroundStyle(.secondary)}
            Text("Поиск адресов: OpenStreetMap · Photon, при ручном поиске — Nominatim.").font(.caption2).foregroundStyle(.secondary)
        }.padding(16)}.scrollDismissesKeyboard(.interactively).background(appBackground).toolbar(.hidden,for:.navigationBar)
        .safeAreaInset(edge:.bottom,spacing:0){VeloButton(title:"Сохранить адрес",icon:"checkmark",disabled:!valid){save()}.padding(14).background(surface)}
        .task(id:searchID){await runSearch()}
        .onDisappear{reverseTask?.cancel()}
    }
    var searchBox:some View{
        HStack(spacing:10){Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
            TextField("Улица, дом",text:Binding(get:{query},set:{new in editQuery(String(new.prefix(160)))})).focused($searchingField).submitLabel(.search).autocorrectionDisabled().onSubmit{explicit=true;nonce+=1;searchingField=false}
            if !query.isEmpty{Button{editQuery("");searchingField=true}label:{Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)}}
            Button{explicit=true;nonce+=1;searchingField=false}label:{Text("Найти").font(.subheadline.bold()).foregroundStyle(.white).padding(.horizontal,12).padding(.vertical,9).background(accent,in:Capsule())}.disabled(query.trimmingCharacters(in:.whitespacesAndNewlines).count<3).buttonStyle(VeloPressStyle())
        }.padding(11).background(surface,in:RoundedRectangle(cornerRadius:17)).overlay(RoundedRectangle(cornerRadius:17).strokeBorder(Color.secondary.opacity(0.13),lineWidth:1))
    }
    func resultRow(_ r:LocationResult)->some View{
        Button{if r.isHouse{choose(r)}else{editQuery(r.name+", ");searchingField=true}}label:{HStack(spacing:12){Image(systemName:r.isHouse ? "mappin.circle.fill":"road.lanes").foregroundStyle(accent).font(.title3);VStack(alignment:.leading,spacing:4){Text(r.name).font(.subheadline.bold()).foregroundStyle(.primary);Text(r.isHouse ? r.caption:"Укажите номер дома · "+r.caption).font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}.padding(13).contentShape(Rectangle())}.buttonStyle(VeloPressStyle())
    }
    func map(_ c:City)->some View{
        ZStack(alignment:.bottomTrailing){
            VeloMap(center:point ?? c.center,pins:point.map{[MapPin(id:"address",title:title.isEmpty ? "Адрес доставки":title,point:$0,symbol:"mappin")] } ?? [],focusKey:focus,pick:{p in placePin(p)},threeD:false,areas:[],singlePinMeters:point==nil ? 4800:330).frame(height:255)
            MapCircleButton(icon:"scope",label:"Показать выбранный адрес"){focus=UUID().uuidString}.padding(9)
        }.clipShape(RoundedRectangle(cornerRadius:23))
    }
    var addressSummary:some View{
        VStack(alignment:.leading,spacing:6){HStack(alignment:.top,spacing:8){Text(title.isEmpty ? "Выбранная точка":title).font(.title2.bold());Spacer();if allowed{Label("В зоне доставки",systemImage:"checkmark.circle.fill").font(.caption.bold()).foregroundStyle(.green).lineLimit(2)}}
            if !allowed{Label(zone==nil ? "Точка вне зоны доставки":"Зона временно закрыта",systemImage:"exclamationmark.triangle").font(.subheadline).foregroundStyle(accent)}
            Text(manualPin ? "Метка поставлена вручную. Координаты сохранятся точно в выбранной точке.":"Можно уточнить вход касанием карты.").font(.caption).foregroundStyle(.secondary)
        }
    }
    var details:some View{
        VStack(alignment:.leading,spacing:13){
            if manualPin{VeloField(title:"Улица и дом",text:$title,placeholder:"Уточните адрес");if AddressSearch.queryParts(title)==nil{Text("Укажите улицу и номер дома.").font(.caption).foregroundStyle(accent)}}
            HStack(spacing:8){VeloField(title:"Квартира",text:$flat);VeloField(title:"Подъезд",text:$entrance);VeloField(title:"Этаж",text:$floor)}
            Text("Если квартира, подъезд или этаж не нужны, укажите «нет».").font(.caption).foregroundStyle(.secondary)
            HStack(spacing:8){ForEach(["Дом","Работа","Другое"],id:\.self){name in Button{label=name=="Другое" ? "":name}label:{Text(name).font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity).padding(.vertical,10).background(label==name || (name=="Другое" && label != "Дом" && label != "Работа") ? accent:Color(uiColor:.tertiarySystemFill),in:Capsule()).foregroundStyle(label==name || (name=="Другое" && label != "Дом" && label != "Работа") ? Color.white:Color.primary)}.buttonStyle(VeloPressStyle())}}
            if label != "Дом" && label != "Работа"{VeloField(title:"Название адреса",text:$label,placeholder:"Например, офис")}
        }.padding(14).background(surface,in:RoundedRectangle(cornerRadius:22))
    }
    func editQuery(_ value:String){
        guard value != query else{return};reverseTask?.cancel();query=value;explicit=false;confirmedQuery=nil;point=nil;title="";manualPin=false;results=[];errorText=nil;loading=false
    }
    func changeCity(_ value:String){guard city != value else{return};reverseTask?.cancel();city=value;query="";title="";point=nil;confirmedQuery=nil;manualPin=false;results=[];errorText=nil;loading=false;explicit=false;focus=UUID().uuidString}
    func choose(_ r:LocationResult){
        reverseTask?.cancel();confirmedQuery=r.name;query=r.name;title=r.name;point=r.point;manualPin=false;results=[];errorText=nil;loading=false;explicit=false;focus=UUID().uuidString;searchingField=false;UISelectionFeedbackGenerator().selectionChanged()
    }
    func placePin(_ p:Point){
        guard p.valid else{return};reverseTask?.cancel();point=p;manualPin=true;results=[];loading=false;explicit=false;confirmedQuery=query;searchingField=false
        // The coordinate never changes during reverse geocoding. The returned name is editable.
        if title.isEmpty{title=query}
        guard let c=c else{return};let original=title
        reverseTask=Task{if let r=try? await AddressSearch.shared.reverse(p,city:c),!Task.isCancelled,point==p,manualPin,title==original{title=r.name;confirmedQuery=r.name;query=r.name}}
    }
    func runSearch()async{
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines),id=searchID,manual=explicit
        guard q.count>=3,let c=c,confirmedQuery != query,!manualPin else{loading=false;explicit=false;return}
        do{if !manual{try await Task.sleep(nanoseconds:750_000_000)};guard searchID==id,!Task.isCancelled else{return};loading=true;errorText=nil
            let found=try await AddressSearch.shared.find(q,city:c,explicit:manual)
            guard !Task.isCancelled,searchID==id,confirmedQuery != query,!manualPin else{return};loading=false;explicit=false
            if let exact=AddressSearch.uniqueExact(q,found){choose(exact)}else{results=found;if found.isEmpty{errorText="Адрес не найден. Уточните улицу и дом или поставьте метку вручную."}}
        }catch{if !Task.isCancelled,searchID==id{loading=false;explicit=false;errorText="Не удалось найти адрес. Повторите поиск или поставьте метку вручную."}}
    }
    func save(){guard valid,let p=point else{return};let a=Address(id:existing?.id ?? UUID(),city:city,title:String(title.trimmingCharacters(in:.whitespacesAndNewlines).prefix(160)),point:p,flat:String(flat.trimmingCharacters(in:.whitespacesAndNewlines).prefix(32)),entrance:String(entrance.trimmingCharacters(in:.whitespacesAndNewlines).prefix(32)),floor:String(floor.trimmingCharacters(in:.whitespacesAndNewlines).prefix(32)),label:String((label.isEmpty ? "Адрес":label).prefix(50)));UIImpactFeedbackGenerator(style:.medium).impactOccurred();onSave(a)}
}
struct CartView:View {
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    let onOrder:(Order)->Void
    @State private var step=0;@State private var pick=false;@State private var how="Передать лично";@State private var comment="";@State private var showAddress=false;@State private var placing=false;@State private var success:Order?;@State private var clear=false
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var restaurant:Restaurant?{store.catalog.restaurants.first{$0.id==store.bag.first?.r}}
    var addressAllowed:Bool{guard let a=store.address,a.complete,let z=store.catalog.zones.first(where:{$0.city==a.city && $0.contains(a.point)})else{return false};return store.enabledZones[z.id] != false}
    var total:Int{store.subtotal+store.delivery(pick)}
    var body:some View{NavigationStack{
        ScrollView{VStack(alignment:.leading,spacing:16){
            VeloScreenHeader(title:step==0 ? "Корзина":"Оформление заказа",icon:step==0 ? "xmark":"chevron.left",action:{if step==0{dismiss()}else{changeStep(0)}})
            if store.bag.isEmpty{EmptyVelo(symbol:"bag",title:"Корзина пуста",detail:"Выберите ресторан и добавьте любимые блюда.")}
            else if step==0{cartContent}else{checkoutContent}
        }.padding(16)}.scrollDismissesKeyboard(.interactively).background(appBackground).toolbar(.hidden,for:.navigationBar)
        .safeAreaInset(edge:.bottom,spacing:0){if !store.bag.isEmpty{VeloButton(title:step==0 ? "Оформить заказ · "+rub(total):placing ? "Оформляем…":"Заказать · "+rub(total),disabled:step==1 && (placing || !store.signedIn || !store.profileReady || (!pick && !addressAllowed))){if step==0{changeStep(1)}else{place()}}.padding(14).background(surface)}}
        .overlay{if let confirmed=success{ZStack{appBackground.ignoresSafeArea();VStack(spacing:16){Image(systemName:"checkmark.circle.fill").font(.system(size:86,weight:.medium)).foregroundStyle(accent);Text("Заказ оформлен").font(.largeTitle.bold());Text("№\(confirmed.id)").font(.headline).foregroundStyle(.secondary);Text("Открываем отслеживание…").font(.subheadline).foregroundStyle(.secondary)}.transition(.scale(scale:0.8).combined(with:.opacity))}}}
        .interactiveDismissDisabled(placing)
        .sheet(isPresented:$showAddress){AddressEditor()}
        .confirmationDialog("Очистить корзину?",isPresented:$clear,titleVisibility:.visible){Button("Очистить",role:.destructive){withAnimation(.easeInOut(duration:0.2)){store.bag=[];step=0}};Button("Отмена",role:.cancel){}}
    }}
    var cartContent:some View{
        VStack(alignment:.leading,spacing:16){
            if let r=restaurant{HStack(spacing:12){ImageTile(asset:r.image).frame(width:64,height:64).clipShape(RoundedRectangle(cornerRadius:14));VStack(alignment:.leading,spacing:3){Text(r.name).font(.title2.bold());Text(r.category).font(.subheadline).foregroundStyle(.secondary)};Spacer();Button{clear=true}label:{Image(systemName:"trash").font(.system(size:20,weight:.medium)).frame(width:44,height:44).background(surface,in:Circle()).foregroundStyle(.secondary)}.buttonStyle(VeloPressStyle()).accessibilityLabel("Очистить корзину")}}
            VStack(spacing:0){ForEach(store.bag){item in cartRow(item);if item.id != store.bag.last?.id{Divider().padding(.horizontal,12)}}}.background(surface,in:RoundedRectangle(cornerRadius:21))
            if let r=restaurant{let extra=r.menu.compactMap{store.catalog.dish($0)}.filter{d in !store.bag.contains(where:{$0.d==d.id})}.prefix(4)
                if !extra.isEmpty{Text("Рекомендуем ещё").font(.title2.bold());ScrollView(.horizontal,showsIndicators:false){HStack(spacing:10){ForEach(Array(extra)){d in VStack(alignment:.leading,spacing:7){ImageTile(asset:d.image).frame(height:88).clipShape(RoundedRectangle(cornerRadius:13));Text(d.name).font(.caption.bold()).lineLimit(2);HStack{Text(rub(d.price+r.id%4*10)).font(.caption.bold());Spacer();Button{withAnimation(.spring(response:0.27,dampingFraction:0.8)){_ = store.add(d,restaurant:r)};UIImpactFeedbackGenerator(style:.light).impactOccurred()}label:{Image(systemName:"plus").font(.caption.bold()).foregroundStyle(.white).frame(width:28,height:28).background(accent,in:Circle())}.buttonStyle(VeloPressStyle())}}.padding(8).frame(width:123).background(surface,in:RoundedRectangle(cornerRadius:17))}}}}
            }
            VeloCard{VStack(alignment:.leading,spacing:10){HStack{Image(systemName:"bicycle").foregroundStyle(accent);Text(pick ? "Самовывоз без платы за доставку":store.delivery(pick)==0 ? "Бесплатная доставка":"Добавьте ещё "+rub(max(0,1200-store.subtotal))+" до бесплатной доставки").font(.subheadline.bold());Spacer()};GeometryReader{geo in ZStack(alignment:.leading){Capsule().fill(accent.opacity(0.12));Capsule().fill(accent).frame(width:geo.size.width*CGFloat(store.delivery(pick)==0 ? 1:min(1,Double(store.subtotal)/1200)))}}.frame(height:7).animation(.spring(response:0.35,dampingFraction:0.8),value:store.subtotal)}}
            totals
        }
    }
    func cartRow(_ item:BagItem)->some View{HStack(spacing:11){ImageTile(asset:"d\(item.d).webp").frame(width:74,height:74).clipShape(RoundedRectangle(cornerRadius:14));VStack(alignment:.leading,spacing:5){Text(store.catalog.dish(item.d)?.name ?? item.name).font(.headline);if !item.opt.isEmpty{Text(item.opt).font(.caption).foregroundStyle(.secondary).lineLimit(2)};Text(rub(item.price*item.n)).font(.subheadline.bold())};Spacer(minLength:2);HStack(spacing:4){Button{withAnimation(.spring(response:0.28,dampingFraction:0.8)){store.change(item,delta:-1)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:"minus").frame(width:30,height:38)}.buttonStyle(VeloPressStyle());Text("\(item.n)").font(.subheadline.bold()).monospacedDigit();Button{withAnimation(.spring(response:0.28,dampingFraction:0.8)){store.change(item,delta:1)};UIImpactFeedbackGenerator(style:.soft).impactOccurred()}label:{Image(systemName:"plus").foregroundStyle(accent).frame(width:30,height:38)}.buttonStyle(VeloPressStyle())}.font(.system(size:15,weight:.bold)).background(Color(uiColor:.tertiarySystemFill),in:Capsule())}.padding(12)}
    var checkoutContent:some View{VStack(alignment:.leading,spacing:15){
        VeloSegments(labels:["Доставка","Самовывоз"],symbols:["bicycle","bag"],selection:Binding(get:{pick ? 1:0},set:{pick=$0==1}))
        if !pick{
            Button{showAddress=true}label:{HStack(alignment:.center,spacing:11){Image(systemName:"mappin.circle.fill").foregroundStyle(accent).font(.title2);VStack(alignment:.leading,spacing:4){Text(store.address?.title ?? "Выбрать адрес").font(.headline);Text(store.address?.details ?? "Квартира, подъезд, этаж").font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}.foregroundStyle(Color.primary).padding(16).background(surface,in:RoundedRectangle(cornerRadius:21))}.buttonStyle(VeloPressStyle())
            if store.address != nil && !addressAllowed{ConnectionNotice(text:"Уточните полный адрес в доступной зоне доставки.")}
            VStack(spacing:0){ForEach(["Передать лично","Оставить у двери"],id:\.self){option in Button{withAnimation(.easeInOut(duration:0.2)){how=option};UISelectionFeedbackGenerator().selectionChanged()}label:{HStack(spacing:12){Image(systemName:how==option ? "checkmark.circle.fill":"circle").font(.title2).foregroundStyle(how==option ? accent:Color.secondary.opacity(0.6));Text(option).font(.body.weight(.medium));Spacer()}.foregroundStyle(.primary).padding(16).contentShape(Rectangle())}.buttonStyle(VeloPressStyle());if option=="Передать лично"{Divider().padding(.horizontal,16)}}}.background(surface,in:RoundedRectangle(cornerRadius:21))
            VeloCard{VStack(alignment:.leading,spacing:9){Label("Комментарий к заказу",systemImage:"bubble.left").font(.headline);TextField("Код домофона, пожелания",text:$comment,axis:.vertical).lineLimit(1...4).onChange(of:comment){v in if v.count>160{comment=String(v.prefix(160))}}}}
        }else if let r=restaurant,let c=store.currentCity,!c.hubs.isEmpty{VeloCard{VStack(alignment:.leading,spacing:5){Label("Самовывоз",systemImage:"bag.fill").font(.headline);Text(r.name).font(.subheadline.bold());Text(c.hubs[r.id%c.hubs.count].name).foregroundStyle(.secondary).font(.subheadline)}}}
        VeloCard{HStack{Image(systemName:"banknote").font(.title2).foregroundStyle(accent);VStack(alignment:.leading,spacing:4){Text("Оплата при получении").font(.headline);Text("Доступный способ оплаты").font(.caption).foregroundStyle(.secondary)};Spacer();Image(systemName:"checkmark.circle.fill").foregroundStyle(accent)}}
        totals
        if !store.signedIn{LoginCard()}else if let e=store.profileError{ConnectionNotice(text:e)}
    }}
    var totals:some View{VeloCard{VStack(spacing:11){HStack{Text("Блюда");Spacer();Text(rub(store.subtotal))};HStack{Text("Доставка");Spacer();Text(store.delivery(pick)==0 ? "Бесплатно":rub(store.delivery(pick)))};Divider();HStack{Text("Итого").font(.title2.bold());Spacer();Text(rub(total)).font(.title2.bold()).monospacedDigit()}}}}
    func changeStep(_ value:Int){withAnimation(reduceMotion ? nil:.easeInOut(duration:0.23)){step=value};UISelectionFeedbackGenerator().selectionChanged()}
    func place(){guard !placing else{return};Task{placing=true;defer{placing=false};do{let o=try await store.checkout(pick:pick,how:how,comment:comment,pay:"При получении");withAnimation(reduceMotion ? nil:.spring(response:0.42,dampingFraction:0.72)){success=o};UINotificationFeedbackGenerator().notificationOccurred(.success);try? await Task.sleep(nanoseconds:reduceMotion ? 150_000_000:900_000_000);dismiss();onOrder(o)}catch{store.error=error.localizedDescription;await store.refresh()}}}
}
struct ProfileView:View {
    @EnvironmentObject var store:VeloStore;@Binding var showAddress:Bool
    @State private var confirm=false;@State private var personal=false;@State private var history=false;@State private var support=false;@State private var noOrders=false
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:17){
        VeloScreenHeader(title:"Профиль")
        if !store.signedIn{LoginCard()}else{
            Button{personal=true}label:{HStack(spacing:13){ZStack{Circle().fill(accent);Text(String(store.person.name.isEmpty ? "V":String(store.person.name.prefix(1)).uppercased())).font(.system(size:32,weight:.bold)).foregroundStyle(.white)}.frame(width:66,height:66);VStack(alignment:.leading,spacing:6){Text(store.person.name.isEmpty ? "Аккаунт Velo":store.person.name).font(.title2.bold()).lineLimit(1);Text(store.accountEmail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)};Spacer(minLength:2);Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(.secondary)}.foregroundStyle(.primary)}.buttonStyle(VeloPressStyle())
            if let error=store.profileError{ConnectionNotice(text:error)}
        }
        VStack(spacing:0){if store.signedIn{VeloLineItem(icon:"person",title:"Личные данные"){personal=true};Divider().padding(.leading,55)};VeloLineItem(icon:"mappin.and.ellipse",title:"Мои адреса",detail:store.addresses.isEmpty ? nil:String(store.addresses.count)){showAddress=true};Divider().padding(.leading,55);VeloLineItem(icon:"bag",title:"История заказов"){history=true};Divider().padding(.leading,55);VeloLineItem(icon:"headphones",title:"Поддержка"){if store.orders.isEmpty{noOrders=true}else{support=true}}}.background(surface,in:RoundedRectangle(cornerRadius:23))
        Text("Тема приложения").font(.headline)
        VeloSegments(labels:["Системная","Светлая","Тёмная"],symbols:["circle.lefthalf.filled","sun.max","moon"],selection:$store.theme)
        if store.signedIn{VeloLineItem(icon:"rectangle.portrait.and.arrow.right",title:"Выйти из аккаунта",destructive:true){confirm=true}.background(surface,in:RoundedRectangle(cornerRadius:20))}
        Text("Velo 5.7").font(.caption).foregroundStyle(.secondary).frame(maxWidth:.infinity)
    }.padding(17)}.confirmationDialog("Выйти из Velo?",isPresented:$confirm){Button("Выйти",role:.destructive){Task{await store.logout()}};Button("Отмена",role:.cancel){}}
    .sheet(isPresented:$personal){PersonalDataView()}
    .fullScreenCover(isPresented:$history){NavigationStack{OrdersView(showBack:true)}}
    .sheet(isPresented:$support){if let o=store.activeOrder ?? store.orders.first{ChatView(key:o.key,channel:"support")}}
    .alert("Поддержка",isPresented:$noOrders){Button("Понятно",role:.cancel){}}message:{Text("Написать в поддержку можно из карточки заказа.")}
    }
}
struct PersonalDataView:View{
    @EnvironmentObject var store:VeloStore;@Environment(\.dismiss) var dismiss
    var body:some View{NavigationStack{ScrollView{VStack(alignment:.leading,spacing:16){VeloScreenHeader(title:"Личные данные",icon:"xmark",action:{dismiss()});VeloCard{VStack(alignment:.leading,spacing:13){VeloField(title:"Имя",text:$store.person.name);VeloField(title:"Телефон",text:$store.person.phone,keyboard:.phonePad);VeloField(title:"Комментарий",text:$store.person.note);Label(store.accountEmail,systemImage:"envelope").font(.subheadline).foregroundStyle(.secondary)}};if let e=store.profileError{ConnectionNotice(text:e)}}.padding(16)}.background(appBackground).toolbar(.hidden,for:.navigationBar).safeAreaInset(edge:.bottom){VeloButton(title:"Готово"){dismiss()}.padding(15).background(surface)}}}
}

struct DeliveryThreshold:View{
    let subtotal:Int
    let free:Bool
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var body:some View{VStack(alignment:.leading,spacing:5){
        HStack(spacing:5){Image(systemName:free ? "checkmark.circle.fill":"bicycle").foregroundStyle(free ? Color.green:accent);Text(free ? "Доставка бесплатно":"Ещё "+rub(max(0,1200-subtotal))+" до бесплатной доставки").font(.caption.weight(.semibold));Spacer(minLength:0)}
        GeometryReader{g in ZStack(alignment:.leading){Capsule().fill(accent.opacity(0.13));Capsule().fill(free ? Color.green:accent).frame(width:g.size.width*CGFloat(free ? 1:min(1,Double(subtotal)/1200)))}}.frame(height:5)
    }.padding(.horizontal,4).animation(reduceMotion ? nil:.spring(response:0.38,dampingFraction:0.82),value:subtotal)}
}
