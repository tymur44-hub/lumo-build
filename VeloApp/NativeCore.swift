import Foundation
import SwiftUI
import CoreLocation
import CryptoKit
import Security
import UIKit

let serviceURL = URL(string:"https://velo-food-supabase.acutesorrel65.chatgpt.site")!
let appRole = Bundle.main.object(forInfoDictionaryKey:"VeloRole") as? String ?? "customer"
let accent = Color(red:1,green:0.325,blue:0.11)
let ink = Color(red:0.14,green:0.17,blue:0.15)
let surface = Color(uiColor:UIColor { t in
    if appRole == "courier" { return UIColor.secondarySystemGroupedBackground.resolvedColor(with:t) }
    return t.userInterfaceStyle == .dark ? UIColor(red:0.14,green:0.13,blue:0.13,alpha:1):UIColor(red:1,green:0.993,blue:0.982,alpha:1)
})
let appBackground = Color(uiColor:UIColor { t in
    if appRole == "courier" { return UIColor.systemGroupedBackground.resolvedColor(with:t) }
    return t.userInterfaceStyle == .dark ? UIColor(red:0.075,green:0.07,blue:0.065,alpha:1):UIColor(red:0.973,green:0.963,blue:0.95,alpha:1)
})
func rub(_ n:Int)->String { "\(n.formatted(.number.locale(Locale(identifier:"ru_RU")))) ₽" }
struct VeloError: LocalizedError { let message:String; var errorDescription:String?{message} }
struct Point: Codable, Equatable, Hashable {
    let lat:Double; let lon:Double
    init(_ lat:Double,_ lon:Double){self.lat=lat;self.lon=lon}
    init(_ p:CLLocationCoordinate2D){lat=p.latitude;lon=p.longitude}
    init(from decoder:Decoder)throws{var c=try decoder.unkeyedContainer();lat=try c.decode(Double.self);lon=try c.decode(Double.self)}
    func encode(to encoder:Encoder)throws{var c=encoder.unkeyedContainer();try c.encode(lat);try c.encode(lon)}
    var coordinate:CLLocationCoordinate2D{.init(latitude:lat,longitude:lon)}
    func distance(_ other:Point)->Double{CLLocation(latitude:lat,longitude:lon).distance(from:CLLocation(latitude:other.lat,longitude:other.lon))}
    var valid:Bool{lat.isFinite && lon.isFinite && abs(lat)<=90 && abs(lon)<=180}
}
struct Restaurant: Codable, Identifiable, Hashable {let id:Int;let name:String;let category:String;let main:[Int];let rating:Double;let minutes:Int
    var image:String{"d\(id%12).webp"}
    var menu:[Int]{var seen=Set<Int>();return (main+[11,23,3,15,10,22,8,20,7,9,21]).filter{seen.insert($0).inserted}}
}
struct Dish: Codable, Identifiable, Hashable {let id:Int;let name:String;let description:String;let price:Int;let weight:Int;var image:String{"d\(id).webp"}}
struct Hub:Codable {let name:String;let point:Point}
struct City:Codable {let name:String;let center:Point;let ring:[Point];let bbox:[Double];let hubs:[Hub]
    func includes(_ p:Point)->Bool{bbox.count==4 && p.lat>=bbox[1] && p.lat<=bbox[3] && p.lon>=bbox[0] && p.lon<=bbox[2]}
}
struct Zone:Codable,Identifiable {let id:String;let name:String;let city:String;let polygon:[Point]
    func contains(_ p:Point)->Bool{
        guard polygon.count>2 else{return false};var hit=false;var j=polygon.count-1
        for i in polygon.indices {let a=polygon[i],b=polygon[j]
            if (a.lat>p.lat) != (b.lat>p.lat), p.lon < (b.lon-a.lon)*(p.lat-a.lat)/(b.lat-a.lat)+a.lon {hit.toggle()};j=i
        };return hit
    }
}
struct Catalog:Codable {
    let restaurants:[Restaurant];let dishes:[Dish];let categories:[String];let cities:[String:City];let zones:[Zone]
    static let shared:Catalog = {
        guard let u=Bundle.main.url(forResource:"catalog",withExtension:"json"),let data=try? Data(contentsOf:u),let value=try? JSONDecoder().decode(Catalog.self,from:data) else{return Catalog(restaurants:[],dishes:[],categories:[],cities:[:],zones:[])}
        return value
    }()
    func dish(_ id:Int)->Dish?{dishes.first{$0.id==id}}
}
struct Address:Codable,Identifiable,Equatable {var id=UUID();var city:String="moscow";var title:String="";var point:Point;var flat:String="";var entrance:String="";var floor:String="";var label:String="Дом"
    var complete:Bool{!title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && [flat,entrance,floor].allSatisfy{!$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}}
    var details:String{"Кв. \(flat) · Подъезд \(entrance) · Этаж \(floor)"}
}
struct BagItem:Codable,Identifiable,Equatable {var d:Int;var r:Int;var n:Int;var price:Int;var opt:String="";var id:String{"\(r)-\(d)-\(opt)-\(price)"};var name:String{Catalog.shared.dish(d)?.name ?? "Блюдо"}}
struct DeliveryTimeline:Codable,Equatable {
    let assignedAt:Double?;let startedAt:Double?;let plannedStart:Double?;let plannedReady:Double?;let readyAt:Double?
    let restaurantArrival:Double?;let arrivedRestaurantAt:Double?;let pickup:Double?;let pickedAt:Double?
    let delivery:Double?;let deliveredAt:Double?;let arrivalAt:Double?;let enteredAt:Double?
    let delayed:Bool?;let problem:String?;let restaurantDueAt:Double?;let deliveryDueAt:Double?
}
struct GPSInfo:Codable,Equatable {let point:Point;let accuracy:Int;let heading:Int?;let recorded:Double;let route:[Point]?}
struct Review:Codable,Equatable {let stars:Int;let review:String;let tags:[String]}
struct Order:Codable,Identifiable,Equatable {
    let key:String;let id:Int;let r:Int;let bag:[BagItem];let restaurant:String;let restaurantAddress:String;let restaurantPoint:Point
    let city:String;let address:String;let destination:Point?;let route:[Point]?;let flat:[String];let status:String;let pick:Bool;let total:Int;let fee:Int?;let pay:String;let how:String;let comment:String;let created:Double
    let elapsed:Double;let stage:Int;let cancelled:Bool;let completed:Bool;let assigned:Bool;let courier:String?;let vehicle:String?;let gps:GPSInfo?;let courierPhone:String?;let customerPhone:String?;let review:Review?;let timeline:DeliveryTimeline?
    enum CodingKeys:String,CodingKey {case key,id,r,bag,restaurant,restaurantAddress,restaurantPoint,city,address,destination,route,flat,status,pick,total,pay,how,comment,created,elapsed,stage,cancelled,completed,assigned,courier,vehicle,gps,courierPhone,customerPhone,review,timeline;case fee="f"}
    var active:Bool{!cancelled && !completed}
    var canFinish:Bool{!cancelled && !completed && elapsed >= (pick ? 14 : 235)}
    var nextDestination:Point{elapsed>=112 ? (destination ?? restaurantPoint):restaurantPoint}
}
struct AvailableOrder:Codable,Identifiable,Equatable {let key:String;let id:Int;let restaurant:String;let restaurantAddress:String;let address:String;let restaurantPoint:Point;let distance:Double?;let city:String;let status:String;let destination:Point?;let route:[Point]?;let offerId:String?;let expiresAt:Double?}
struct Courier:Codable,Equatable {let id:String;let alias:String;let vehicle:String;let status:String;let online:Bool;let dispatchScore:Int?;let pausedUntil:Double?}
struct Application:Codable,Equatable {let status:String;let city:String;let documents:Bool;let reason:String?;let demo:Bool?}
struct SessionInfo:Codable {let connected:Bool;let admin:Bool;let courier:Courier?;let application:Application?}
struct Dashboard:Codable,Equatable {let courier:Courier?;let application:Application?;let available:[AvailableOrder];let mine:[Order]}
struct Event:Codable {let detail:String;let created:Double}
struct KitchenOrder:Codable,Identifiable,Equatable {
    let key:String;let id:Int;let restaurant:String;let bag:[BagItem];let city:String;let assigned:Bool;let pick:Bool;let elapsed:Double;let timeline:DeliveryTimeline?;let status:String;let created:Double
}
struct KitchenResponse:Codable {let orders:[KitchenOrder]}
struct KitchenUpdate:Codable {let order:KitchenOrder}
struct OrdersResponse:Codable {let orders:[Order]}
struct OrderResponse:Codable {let order:Order;let events:[Event]?}
struct Message:Codable,Identifiable,Equatable {let id:Int;let text:String;let created:Double;let mine:Bool;let from:String}
struct MessagesResponse:Codable {let messages:[Message];let unread:Int?}
struct ZonesResponse:Codable {let zones:[String:Bool]}
struct CatalogResponse:Codable {let catalog:Catalog;let revision:Int}
struct Person:Codable,Equatable {var name="";var email="";var phone="";var note=""}
struct AccountProfile:Decodable {
    let city:String?
    let theme:Int?
    let addresses:[Address]?
    let selectedAddressID:UUID?
    let bag:[BagItem]?
    let favorites:[Int]?
    let favoriteDishes:[Int]?
    let person:Person?
    let hasSelection:Bool
    enum CodingKeys:String,CodingKey{case city,theme,addresses,selectedAddressID,bag,favorites,favoriteDishes,person}
    init(from decoder:Decoder)throws{
        let c=try decoder.container(keyedBy:CodingKeys.self)
        city=try c.decodeIfPresent(String.self,forKey:.city);theme=try c.decodeIfPresent(Int.self,forKey:.theme)
        addresses=try c.decodeIfPresent([Address].self,forKey:.addresses);selectedAddressID=try c.decodeIfPresent(UUID.self,forKey:.selectedAddressID)
        hasSelection=c.contains(.selectedAddressID);bag=try c.decodeIfPresent([BagItem].self,forKey:.bag)
        favorites=try c.decodeIfPresent([Int].self,forKey:.favorites);favoriteDishes=try c.decodeIfPresent([Int].self,forKey:.favoriteDishes)
        person=try c.decodeIfPresent(Person.self,forKey:.person)
    }
}
struct ProfileResponse:Decodable {let profile:AccountProfile;let revision:Int}
struct TokenResponse:Codable {let token:String;let expires:Double;let email:String;let role:String}
struct AccountInfo:Decodable{let email:String;let role:String}
struct OK:Decodable{let ok:Bool?}

enum SecureToken {
    static let service="app.velo.native.session.password"
    static var query:[String:Any]{[kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:service,kSecAttrAccount as String:appRole]}
    static func read()->String?{var q=query;q[kSecReturnData as String]=true;q[kSecMatchLimit as String]=kSecMatchLimitOne;var item:CFTypeRef?;guard SecItemCopyMatching(q as CFDictionary,&item)==errSecSuccess,let d=item as? Data else{return nil};return String(data:d,encoding:.utf8)}
    static func save(_ token:String)->Bool{clear();var q=query;q[kSecValueData as String]=Data(token.utf8);q[kSecAttrAccessible as String]=appRole=="courier" ? kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly:kSecAttrAccessibleWhenUnlockedThisDeviceOnly;return SecItemAdd(q as CFDictionary,nil)==errSecSuccess}
    static func clear(){SecItemDelete(query as CFDictionary)}
}
@MainActor final class API:ObservableObject {
    @Published private(set) var token=SecureToken.read()
    @Published var signingIn=false
    @Published private(set) var email:String?
    private let session:URLSession = {let c=URLSessionConfiguration.ephemeral;c.timeoutIntervalForRequest=20;c.timeoutIntervalForResource=35;c.httpShouldSetCookies=false;c.urlCache=nil;return URLSession(configuration:c)}()
    var signedIn:Bool{token != nil}
    func request<T:Decodable>(_ path:String,body:[String:Any]?=nil,multipart:Data?=nil,boundary:String?=nil,authorized:Bool=true)async throws->T{
        guard let url=URL(string:"/api/velo/"+path,relativeTo:serviceURL),url.host==serviceURL.host else{throw VeloError(message:"Некорректный адрес сервера")}
        var req=URLRequest(url:url);req.cachePolicy = .reloadIgnoringLocalCacheData
        let sentToken=authorized ? token:nil
        if let tok=sentToken{req.setValue(tok,forHTTPHeaderField:"X-Velo-Session")}
        if let body=body {req.httpMethod="POST";req.setValue("application/json",forHTTPHeaderField:"Content-Type");req.httpBody=try JSONSerialization.data(withJSONObject:body)}
        if let multipart=multipart,let boundary=boundary{req.httpMethod="POST";req.setValue("multipart/form-data; boundary="+boundary,forHTTPHeaderField:"Content-Type");req.httpBody=multipart;req.timeoutInterval=60}
        let (data,response)=try await session.data(for:req)
        guard let http=response as? HTTPURLResponse else{throw VeloError(message:"Сервер недоступен")}
        if http.statusCode==401 && authorized && token==sentToken{token=nil;email=nil;SecureToken.clear()}
        guard (200..<300).contains(http.statusCode)else{let e=(try? JSONSerialization.jsonObject(with:data)) as? [String:Any];throw VeloError(message:e?["error"] as? String ?? "Ошибка сервера (\(http.statusCode))")}
        do {return try JSONDecoder().decode(T.self,from:data)}catch{throw VeloError(message:"Сервер вернул неожиданные данные")}
    }
    func signIn(email:String,password:String,register:Bool)async throws {
        if signingIn{return};signingIn=true;defer{signingIn=false}
        let result:TokenResponse=try await request("auth/native/"+(register ? "register":"login"),body:["email":email.trimmingCharacters(in:.whitespacesAndNewlines),"password":password,"role":appRole],authorized:false)
        guard result.role==appRole else{throw VeloError(message:"Выбран другой кабинет Velo")}
        guard SecureToken.save(result.token) else{throw VeloError(message:"Не удалось сохранить защищённый вход")}
        token=result.token;self.email=result.email
    }
    func loadAccount()async throws {if email==nil{let a:AccountInfo=try await request("account");email=a.email}}
    func logout()async{if signedIn{let _:OK?=try? await request("auth/native/logout",body:[:])};SecureToken.clear();token=nil;email=nil}
}
// Only activate our own map/routing service when a real HTTPS deployment is configured.
enum VeloMapsConfig {
    static let base:URL? = {
        guard let raw=Bundle.main.object(forInfoDictionaryKey:"VeloMapsURL") as? String,
              let u=URL(string:raw),u.scheme=="https",u.host != nil else{return nil}
        return u
    }()
    static func city(_ p:Point)->String? {
        if p.lon>=36.68 && p.lon<=38.10 && p.lat>=55.07 && p.lat<=56.04{return "moscow"}
        if p.lon>=48.70 && p.lon<=49.52 && p.lat>=55.53 && p.lat<=56.08{return "kazan"}
        return nil
    }
    static func url(_ path:String,_ items:[URLQueryItem]=[])->URL? {
        guard let base=base,var c=URLComponents(url:base.appendingPathComponent(path),resolvingAgainstBaseURL:false)else{return nil}
        c.queryItems=items.isEmpty ? nil:items;return c.url
    }
    private struct Health:Decodable{let ready:Bool;let regions:[String:Region];struct Region:Decodable{let map:Bool;let routing:Bool}}
    struct Unavailable:LocalizedError{var errorDescription:String?{"Карты Velo временно недоступны"}}
    // Protect the free server during startup and failures. Re-attempt automatically after a short cooldown.
    private actor Availability{
        private var retryAfter=Date.distantPast
        func allowsRequest()->Bool{Date()>=retryAfter}
        func failed(){retryAfter=Date().addingTimeInterval(25)}
        func succeeded(){retryAfter=Date.distantPast}
    }
    private static let availability=Availability()
    static func transientStatus(_ status:Int)->Bool{[404,408,429,500,502,503,504].contains(status)}
    static func transientError(_ error:Error)->Bool{
        guard let e=error as? URLError else{return false}
        return [.timedOut,.networkConnectionLost,.cannotConnectToHost,.cannotFindHost,.dnsLookupFailed,.notConnectedToInternet,.resourceUnavailable].contains(e.code)
    }
    static func ready()async->Bool{
        guard let u=url("health")else{return false}
        var req=URLRequest(url:u);req.timeoutInterval=6;req.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data,res)=try? await request(req),(res as? HTTPURLResponse)?.statusCode==200,
              let health=try? JSONDecoder().decode(Health.self,from:data)else{return false}
        return health.ready && ["moscow","kazan"].allSatisfy{health.regions[$0]?.map==true && health.regions[$0]?.routing==true}
    }
    // Only transport failures and transient server errors permit an external real-route fallback.
    // A genuine 400/422 (invalid location or no accessible route) must not be bypassed.
    static func request(_ req:URLRequest)async throws->(Data,URLResponse){
        try Task.checkCancellation()
        guard await availability.allowsRequest()else{throw Unavailable()}
        var own=req;own.timeoutInterval=min(6,req.timeoutInterval)
        do{
            let result=try await URLSession.shared.data(for:own)
            if transientStatus((result.1 as? HTTPURLResponse)?.statusCode ?? 503){
                await availability.failed();throw Unavailable()
            }
            await availability.succeeded();return result
        }catch{
            try Task.checkCancellation()
            if transientError(error){await availability.failed();throw Unavailable()}
            throw error
        }
    }
    static func fetch<T:Decodable>(_ path:String,_ items:[URLQueryItem]=[])async throws->T{
        guard let u=url(path,items)else{throw VeloError(message:"Карты Velo не настроены")}
        var req=URLRequest(url:u);req.timeoutInterval=18
        let (data,response)=try await request(req)
        guard (response as? HTTPURLResponse)?.statusCode==200 else{throw VeloError(message:"Карты Velo временно недоступны. Повторите попытку.")}
        return try JSONDecoder().decode(T.self,from:data)
    }
}
struct MappedEntrance:Codable,Identifiable,Equatable {let id:String;let point:Point;let kind:String;let ref:String?;let level:String?;let access:String?
    var title:String{ref.map{"Подъезд "+$0} ?? (kind=="main" ? "Главный вход":"Вход")}
}
struct EntranceReply:Decodable{let entrances:[MappedEntrance]}
struct RouteStep:Equatable {
    let point:Point
    let along:Double
    let text:String
    let symbol:String
}
struct RouteResult:Equatable {
    let points:[Point];let distance:Int;let duration:Int;let instructions:[String]
    let steps:[RouteStep]
    let usesVeloMaps:Bool
    func progress(_ p:Point?)->RouteProgress?{guard let p=p else{return nil};return RouteProgress.locate(p,on:points)}
}
enum Router {
    private struct Result:Decodable {let code:String;let routes:[Route];let waypoints:[Waypoint]}
    private struct Waypoint:Decodable {let distance:Double}
    private struct Route:Decodable {let distance:Double;let duration:Double;let geometry:Geometry;let legs:[Leg]?}
    private struct Geometry:Decodable {let coordinates:[[Double]]}
    private struct Leg:Decodable {let steps:[Step]}
    private struct Step:Decodable {let name:String?;let distance:Double;let instruction:String?;let maneuver:Maneuver}
    private struct Maneuver:Decodable {let type:String;let modifier:String?;let location:[Double]?}
    static func get(_ from:Point,_ to:Point,vehicle:String="walk")async throws->RouteResult{
        let mode=vehicle=="walk" ? "foot":vehicle=="car" ? "car":"bike"
        guard from.valid,to.valid,let startCity=VeloMapsConfig.city(from),startCity==VeloMapsConfig.city(to) else{throw VeloError(message:"Точки маршрута должны быть в одном городе доставки")}
        var ownsRoute=false
        var reply:(Data,URLResponse)?
        if let u=VeloMapsConfig.url("v1/route",[
            .init(name:"from_lat",value:String(from.lat)),.init(name:"from_lon",value:String(from.lon)),
            .init(name:"to_lat",value:String(to.lat)),.init(name:"to_lon",value:String(to.lon)),.init(name:"mode",value:mode)]){
            var req=URLRequest(url:u);req.timeoutInterval=6;req.setValue("VeloNative/5.13",forHTTPHeaderField:"User-Agent")
            do{reply=try await VeloMapsConfig.request(req);ownsRoute=true}
            catch is VeloMapsConfig.Unavailable{try Task.checkCancellation()}
        }
        if reply==nil{
            let endpoint="https://routing.openstreetmap.de/routed-\(mode)/route/v1/driving/\(from.lon),\(from.lat);\(to.lon),\(to.lat)?overview=full&geometries=geojson&steps=true&alternatives=false"
            guard let u=URL(string:endpoint)else{throw VeloError(message:"Не удалось построить маршрут")}
            var req=URLRequest(url:u);req.timeoutInterval=18;req.setValue("VeloNative/5.13",forHTTPHeaderField:"User-Agent")
            reply=try await URLSession.shared.data(for:req)
        }
        guard let (data,res)=reply else{throw VeloError(message:"Сервис маршрутов недоступен")}
        guard (res as? HTTPURLResponse)?.statusCode==200 else{throw VeloError(message:(res as? HTTPURLResponse)?.statusCode==422 ? "Нет разрешённого маршрута к точке. Уточните вход в здание.":"Сервис маршрутов недоступен")}
        let result=try JSONDecoder().decode(Result.self,from:data)
        guard result.code=="Ok",let route=result.routes.first,result.waypoints.count>=2,result.waypoints[0].distance<=(ownsRoute ? 65:200),result.waypoints[1].distance<=(ownsRoute ? 35:150),route.distance<=25000 else{throw VeloError(message:"Маршрут не найден. Проверьте точку у входа")}
        let points=route.geometry.coordinates.compactMap{$0.count==2 ? Point($0[1],$0[0]):nil}
        guard points.count>=2,points.count<=5000,points.allSatisfy({$0.valid}) else{throw VeloError(message:"Маршрут некорректен")}
        let turns=["left":"Налево","right":"Направо","slight left":"Плавно налево","slight right":"Плавно направо","sharp left":"Резко налево","sharp right":"Резко направо","straight":"Прямо","uturn":"Разворот"]
        let raw=(route.legs ?? []).flatMap{$0.steps}
        func instruction(_ step:Step)->String{
            if let text=step.instruction,!text.isEmpty{return text}
            let t=step.maneuver.type=="arrive" ? "Вы на месте":step.maneuver.type=="depart" ? "Начните движение":(turns[step.maneuver.modifier ?? ""] ?? "Продолжайте путь")
            return t+(step.name?.isEmpty==false ? " · "+(step.name ?? ""):"")
        }
        let instructions=raw.map{step in instruction(step)+(step.distance>=1 ? " · \(Int(step.distance)) м":"")}
        let steps:[RouteStep]=raw.compactMap{step in
            guard let l=step.maneuver.location,l.count==2 else{return nil}
            let point=Point(l[1],l[0])
            guard let progress=RouteProgress.locate(point,on:points)else{return nil}
            let symbol:String
            if step.maneuver.type=="arrive"{symbol="mappin.circle.fill"}
            else if step.maneuver.modifier?.contains("right")==true{symbol="arrow.turn.up.right"}
            else if step.maneuver.modifier?.contains("left")==true{symbol="arrow.turn.up.left"}
            else if step.maneuver.modifier=="uturn"{symbol="arrow.uturn.down"}
            else{symbol="arrow.up"}
            return RouteStep(point:point,along:progress.along,text:instruction(step),symbol:symbol)
        }.sorted{$0.along<$1.along}
        return RouteResult(points:points,distance:Int(route.distance),duration:Int(route.duration),instructions:instructions,steps:steps,usesVeloMaps:ownsRoute)
    }
}
struct LocationResult:Identifiable,Equatable,Codable {
    var id:String{"\(name)|\(point.lat)|\(point.lon)"}
    let name:String;let caption:String;let point:Point;let street:String?;let house:String?
    var isHouse:Bool{house?.isEmpty==false}
}
// Autocomplete uses OpenStreetMap/Photon. The public Nominatim endpoint is only
// used for an explicit Search submission, never on every keystroke.
actor AddressSearch {
    static let shared=AddressSearch()
    private var cache:[String:[LocationResult]]=[:]
    private var cacheKeys:[String]=[]
    private var lastManual=Date.distantPast
    private struct VeloSearchReply:Decodable{let results:[LocationResult]}
    private struct VeloReverseReply:Decodable{let result:LocationResult?}
    private struct Response:Decodable{let features:[Feature]}
    private struct Feature:Decodable{let geometry:Geometry;let properties:Properties}
    private struct Geometry:Decodable{let coordinates:[Double]}
    private struct Properties:Decodable{let name:String?;let street:String?;let housenumber:String?;let city:String?;let district:String?;let state:String?;let countrycode:String?;let type:String?}
    private struct Nom:Decodable{let lat:String;let lon:String;let display_name:String;let address:[String:String]?}
    static func normalize(_ value:String)->String{
        value.lowercased().replacingOccurrences(of:"ё",with:"е").replacingOccurrences(of:#"[^а-яa-z0-9/]+"#,with:" ",options:.regularExpression).trimmingCharacters(in:.whitespacesAndNewlines)
    }
    static func streetKey(_ value:String)->String{
        let stop:Set<String>=["ул","улица","пер","переулок","проспект","пр","бульвар","бул","площадь","пл","наб","набережная","город","г","дом","д","москва","казань"]
        return normalize(value).split(separator:" ").map(String.init).filter{!stop.contains($0)}.joined(separator:" ")
    }
    static func queryParts(_ value:String)->(String,String)?{
        let text=value.trimmingCharacters(in:.whitespacesAndNewlines)
        // A trailing house number may contain a slash, letter, корпус or строение.
        guard let range=text.range(of:#"(?:[,\s]+(?:д(?:ом)?\.?\s*)?)(\d+[а-яa-z]?(?:/\d+[а-яa-z]?)?(?:\s*(?:к(?:орпус)?\.?|с(?:тр(?:оение)?)?\.?)\s*\d+[а-яa-z]?)?)\s*$"#,options:[.regularExpression,.caseInsensitive])else{return nil}
        let street=streetKey(String(text[..<range.lowerBound]));let raw=String(text[range]).trimmingCharacters(in:CharacterSet(charactersIn:" ,"))
        let house=raw.replacingOccurrences(of:#"^д(?:ом)?\.?\s*"#,with:"",options:[.regularExpression,.caseInsensitive])
        return street.isEmpty ? nil:(street,houseKey(house))
    }
    static func houseKey(_ value:String)->String{
        normalize(value).replacingOccurrences(of:"корпус",with:"к").replacingOccurrences(of:"строение",with:"с").replacingOccurrences(of:"стр",with:"с").replacingOccurrences(of:" ",with:"")
    }
    static func exact(_ q:String,_ r:LocationResult)->Bool{
        guard let parts=queryParts(q),let s=r.street,let h=r.house,houseKey(h)==parts.1 else{return false}
        return streetKey(s)==parts.0
    }
    static func uniqueExact(_ q:String,_ values:[LocationResult])->LocationResult?{
        let matched=values.filter{exact(q,$0)}
        guard let first=matched.first,matched.allSatisfy({$0.point.distance(first.point)<35})else{return nil}
        return first
    }
    private func request(_ base:String,_ params:[URLQueryItem])async throws->Data{
        guard var c=URLComponents(string:base)else{throw VeloError(message:"Поиск адресов недоступен")};c.queryItems=params
        guard let url=c.url else{throw VeloError(message:"Проверьте адрес")}
        var req=URLRequest(url:url);req.timeoutInterval=10;req.setValue("VeloNative/5.7 (address search)",forHTTPHeaderField:"User-Agent");req.setValue("ru",forHTTPHeaderField:"Accept-Language")
        let (data,res)=try await URLSession.shared.data(for:req)
        guard (res as? HTTPURLResponse)?.statusCode==200 else{throw VeloError(message:"Сервис поиска адресов временно недоступен")};return data
    }
    private func decodePhoton(_ data:Data,city:City)throws->[LocationResult]{
        let response=try JSONDecoder().decode(Response.self,from:data)
        return response.features.compactMap{f in
            let props=f.properties,coord=f.geometry.coordinates
            guard coord.count>=2 else{return nil};let p=Point(coord[1],coord[0]);guard p.valid,city.includes(p)else{return nil}
            if let cc=props.countrycode,!cc.isEmpty,cc.uppercased() != "RU"{return nil}
            let street=props.street ?? ((props.type=="street" || props.housenumber != nil) ? props.name:nil)
            let h=props.housenumber;let title=[street,h].compactMap{$0}.filter{!$0.isEmpty}.joined(separator:", ")
            guard !title.isEmpty || props.name?.isEmpty==false else{return nil}
            return LocationResult(name:title.isEmpty ? props.name! : title,caption:[props.district,props.city ?? props.state ?? city.name].compactMap{$0}.joined(separator:" · "),point:p,street:street,house:h)
        }
    }
    private func dedupe(_ a:[LocationResult],query:String)->[LocationResult]{
        let sorted=a.sorted{lhs,rhs in let l=Self.exact(query,lhs),r=Self.exact(query,rhs);if l != r{return l};if lhs.isHouse != rhs.isHouse{return lhs.isHouse};return false}
        var result:[LocationResult]=[]
        for v in sorted where !result.contains(where:{Self.normalize($0.name)==Self.normalize(v.name) && $0.point.distance(v.point)<35}){result.append(v)}
        return Array(result.prefix(8))
    }
    private func remember(_ key:String,_ items:[LocationResult]){
        if cache[key]==nil{cacheKeys.append(key)};cache[key]=items
        if cacheKeys.count>80{cache.removeValue(forKey:cacheKeys.removeFirst())}
    }
    func find(_ text:String,city:City,explicit:Bool=false)async throws->[LocationResult]{
        let q=text.trimmingCharacters(in:.whitespacesAndNewlines);guard q.count>=3,city.bbox.count==4 else{return []}
        let key=city.name+"|"+Self.normalize(q)+(explicit ? "|manual":"")
        if VeloMapsConfig.base != nil,let cityID=VeloMapsConfig.city(city.center){
            let ownKey=key+"|velo"
            if let found=cache[ownKey],!found.isEmpty{return found}
            do{
                let response:VeloSearchReply=try await VeloMapsConfig.fetch("v1/search",[.init(name:"city",value:cityID),.init(name:"q",value:q)])
                let answer=dedupe(response.results.filter{city.includes($0.point)},query:q)
                if !answer.isEmpty{remember(ownKey,answer)}
                return answer
            }catch is VeloMapsConfig.Unavailable{try Task.checkCancellation()}
        }
        if let found=cache[key],!found.isEmpty{return found}
        let full=Self.normalize(q).contains(Self.normalize(city.name)) ? q:q+", "+city.name
        let bounds=city.bbox.map{String($0)}.joined(separator:",")
        var collected:[LocationResult]=[];var primaryError:Error?
        do{
            let data=try await request("https://photon.komoot.io/api/",[.init(name:"q",value:full),.init(name:"lang",value:"ru"),.init(name:"limit",value:"10"),.init(name:"bbox",value:bounds),.init(name:"lat",value:String(city.center.lat)),.init(name:"lon",value:String(city.center.lon))]);collected=try decodePhoton(data,city:city)
        }catch{primaryError=error}
        try Task.checkCancellation()
        if explicit,Self.uniqueExact(q,collected)==nil,(collected.isEmpty || Self.queryParts(q) != nil){
            // Explicit search button only, with local rate limiting and cache.
            let delay=1.1-Date().timeIntervalSince(lastManual);if delay>0{try await Task.sleep(nanoseconds:UInt64(delay*1_000_000_000))};try Task.checkCancellation();lastManual=Date()
            do{
                let box="\(city.bbox[0]),\(city.bbox[3]),\(city.bbox[2]),\(city.bbox[1])"
                let data=try await request("https://nominatim.openstreetmap.org/search",[.init(name:"q",value:full),.init(name:"format",value:"jsonv2"),.init(name:"addressdetails",value:"1"),.init(name:"countrycodes",value:"ru"),.init(name:"viewbox",value:box),.init(name:"bounded",value:"1"),.init(name:"limit",value:"8")])
                let records=try JSONDecoder().decode([Nom].self,from:data)
                collected += records.compactMap{r in
                    guard let lat=Double(r.lat),let lon=Double(r.lon)else{return nil};let p=Point(lat,lon);guard p.valid,city.includes(p)else{return nil}
                    let a=r.address ?? [:],street=a["road"] ?? a["pedestrian"] ?? a["residential"] ?? a["footway"],house=a["house_number"]
                    let title=[street,house].compactMap{$0}.joined(separator:", ")
                    return LocationResult(name:title.isEmpty ? (r.display_name.components(separatedBy:",").first ?? r.display_name):title,caption:[a["suburb"],a["city"] ?? city.name].compactMap{$0}.joined(separator:" · "),point:p,street:street,house:house)
                }
            }catch{if collected.isEmpty{primaryError=error}}
        }
        try Task.checkCancellation();let answer=dedupe(collected,query:q)
        if answer.isEmpty,let error=primaryError{throw error};if !answer.isEmpty{remember(key,answer)};return answer
    }
    func reverse(_ point:Point,city:City)async throws->LocationResult?{
        guard city.includes(point)else{return nil}
        if VeloMapsConfig.base != nil,let cityID=VeloMapsConfig.city(city.center){
            do{
                let response:VeloReverseReply=try await VeloMapsConfig.fetch("v1/reverse",[.init(name:"city",value:cityID),.init(name:"lat",value:String(point.lat)),.init(name:"lon",value:String(point.lon))])
                return response.result
            }catch is VeloMapsConfig.Unavailable{try Task.checkCancellation()}
        }
        let data=try await request("https://photon.komoot.io/reverse",[.init(name:"lat",value:String(point.lat)),.init(name:"lon",value:String(point.lon)),.init(name:"lang",value:"ru"),.init(name:"limit",value:"3")]);return try decodePhoton(data,city:city).first(where:{$0.isHouse})
    }
}
private struct GuestAddressDraft:Codable {let addresses:[Address];let selected:UUID?}
@MainActor final class VeloStore:ObservableObject {
    let api=API()
    @Published var signedIn=false
    @Published var signingIn=false
    @Published var city="moscow"{didSet{defaults.set(city,forKey:"city");profileChanged("city")}}
    @Published var addresses:[Address]=[]{didSet{persist(addresses,"addresses");profileChanged("addresses")}}
    @Published var selectedAddressID:UUID?{didSet{defaults.set(selectedAddressID?.uuidString,forKey:"selected-address");profileChanged("selectedAddressID")}}
    @Published var bag:[BagItem]=[]{didSet{persist(bag,"bag");profileChanged("bag")}}
    @Published var favorites:Set<Int> = []{didSet{persist(Array(favorites),"favorites");profileChanged("favorites")}}
    @Published var favoriteDishes:Set<Int> = []{didSet{persist(Array(favoriteDishes),"favorite-dishes");profileChanged("favoriteDishes")}}
    @Published var orders:[Order]=[]
    @Published var unread:[String:Int]=[:]
    func unreadCount(_ key:String,_ channel:String)->Int{unread[key+"|"+channel] ?? 0}
    func updateUnread(_ key:String,_ channel:String,_ count:Int){let k=key+"|"+channel;if unread[k] != count{unread[k]=count}}
    @Published var dashboard:Dashboard?
    @Published var kitchen:[KitchenOrder]=[]
    @Published var enabledZones:[String:Bool]=[:]
    @Published var error:String?
    @Published var connectionError:String?
    @Published var busy=false
    @Published var theme:Int=0{didSet{defaults.set(theme,forKey:"theme");profileChanged("theme")}}
    private let defaults=UserDefaults(suiteName:"app.velo.supabase.password") ?? UserDefaults.standard
    private var polling=false
    @Published private(set) var catalog=Catalog.shared
    @Published private(set) var catalogIsLive=false
    @Published private(set) var profileError:String?
    private var catalogRevision:Int?
    private var lastCatalogAttempt=Date.distantPast
    private var catalogLoading=false
    @Published private(set) var profileReady=false
    @Published var person=Person(){didSet{persist(person,"person");profileChanged("person")}}
    var accountEmail:String{api.email ?? ""}
    private var profileDebounce:Task<Void,Never>?
    private var loggingOut=false
    private var profileSyncing=false
    private var suppressProfileChanges=false
    private var dirtyProfile:Set<String>=[]
    private var lastProfileRead=Date.distantPast
    private var failures=0
    var pollDelay:UInt64 {
        if failures>0{return UInt64(min(30,3*(1 << min(failures,3))))*1_000_000_000}
        return (activeOrder != nil || activeCourierOrder != nil || dashboard?.courier?.online==true) ? 3_000_000_000:8_000_000_000
    }
    private var pendingProfileKey:String? {
        guard let token=api.token else{return nil}
        let hash=SHA256.hash(data:Data(token.utf8)).map{String(format:"%02x",$0)}.joined()
        return "profile-pending-"+hash
    }
    private func profileChanged(_ field:String){
        guard signedIn,!suppressProfileChanges,!loggingOut,(appRole=="customer" || field=="theme") else{return}
        dirtyProfile.insert(field)
        recordDirty()
        scheduleProfile()
    }
    private func scheduleProfile(){
        profileDebounce?.cancel()
        profileDebounce=Task{[weak self] in
            do{try await Task.sleep(nanoseconds:500_000_000)}catch{return}
            self?.profileDebounce=nil
            await self?.syncProfile()
        }
    }
    private func recordDirty(){
        if let key=pendingProfileKey{defaults.set(Array(dirtyProfile),forKey:key)}
    }
    func refreshCatalog(force:Bool=false)async {
        guard !catalogLoading,force || Date().timeIntervalSince(lastCatalogAttempt)>120 else{return}
        catalogLoading=true;lastCatalogAttempt=Date();defer{catalogLoading=false}
        do{
            let live:CatalogResponse=try await api.request("catalog",authorized:false)
            guard !Task.isCancelled,
                  Set(Catalog.shared.restaurants.map{$0.id})==Set(live.catalog.restaurants.map{$0.id}),
                  live.catalog.restaurants.count==Catalog.shared.restaurants.count,
                  Set(Catalog.shared.dishes.map{$0.id})==Set(live.catalog.dishes.map{$0.id}),
                  live.catalog.dishes.count==Catalog.shared.dishes.count,
                  live.catalog.cities[city]?.hubs.isEmpty==false,
                  !live.catalog.zones.isEmpty else{catalogIsLive=false;return}
            if catalogRevision != live.revision{
                catalog=live.catalog;catalogRevision=live.revision
                persist(live,"server-catalog")
            }
            catalogIsLive=true
        }catch{if !Task.isCancelled{catalogIsLive=false}}
    }
    private func applyProfile(_ p:AccountProfile){
        suppressProfileChanges=true;defer{suppressProfileChanges=false}
        if !dirtyProfile.contains("theme"),let v=p.theme,(0...2).contains(v){theme=v}
        guard appRole=="customer" else{return}
        if !dirtyProfile.contains("city"),let v=p.city,catalog.cities[v] != nil{city=v}
        if !dirtyProfile.contains("addresses"),let v=p.addresses{addresses=v}
        if !dirtyProfile.contains("selectedAddressID"),p.hasSelection{selectedAddressID=p.selectedAddressID}
        if !dirtyProfile.contains("bag"),let v=p.bag{bag=v}
        if !dirtyProfile.contains("favorites"),let v=p.favorites{favorites=Set(v)}
        if !dirtyProfile.contains("favoriteDishes"),let v=p.favoriteDishes{favoriteDishes=Set(v)}
        if !dirtyProfile.contains("person"),let v=p.person{person=v}
    }
    private func profileValue(_ field:String)->Any? {
        func encoded<T:Encodable>(_ value:T)->Any?{
            guard let data=try? JSONEncoder().encode(value)else{return nil}
            return try? JSONSerialization.jsonObject(with:data,options:[.fragmentsAllowed])
        }
        switch field{
        case "city":return city
        case "theme":return theme
        case "selectedAddressID":return selectedAddressID.map{$0.uuidString as Any} ?? NSNull()
        case "addresses":return encoded(addresses)
        case "bag":return encoded(bag)
        case "favorites":return Array(favorites).sorted()
        case "favoriteDishes":return Array(favoriteDishes).sorted()
        case "person":return encoded(Person(name:String(person.name.prefix(100)),email:String(person.email.prefix(120)),phone:String(person.phone.prefix(40)),note:String(person.note.prefix(160))))
        default:return nil
        }
    }
    private func syncProfile()async {
        guard appRole != "restaurant",signedIn,!profileSyncing,!loggingOut,let token=api.token else{return}
        profileSyncing=true;defer{profileSyncing=false}
        do{
            if !profileReady || (dirtyProfile.isEmpty && Date().timeIntervalSince(lastProfileRead)>10){
                let remote:ProfileResponse=try await api.request("profile")
                guard !Task.isCancelled,api.token==token else{return}
                if !profileReady && remote.revision==0{
                    dirtyProfile.formUnion(appRole=="customer" ? ["city","theme","addresses","selectedAddressID","bag","favorites","favoriteDishes","person"]:["theme"]);recordDirty()
                }
                applyProfile(remote.profile);profileReady=true;lastProfileRead=Date();mergeGuestAddresses()
            }
            let sending=dirtyProfile
            guard !sending.isEmpty else{profileError=nil;return}
            var changes:[String:Any]=[:]
            for field in sending{if let v=profileValue(field){changes[field]=v}}
            guard !changes.isEmpty else{return}
            let remote:ProfileResponse=try await api.request("profile",body:["changes":changes])
            guard !Task.isCancelled,api.token==token else{return}
            for (field,previous) in changes{
                if let current=profileValue(field),
                   try JSONSerialization.data(withJSONObject:[current],options:[.sortedKeys])==JSONSerialization.data(withJSONObject:[previous],options:[.sortedKeys]){
                    dirtyProfile.remove(field)
                }
            }
            recordDirty()

            applyProfile(remote.profile);lastProfileRead=Date();profileError=nil
        }catch{if !Task.isCancelled,api.token==token{profileError="Профиль пока не синхронизирован: "+error.localizedDescription}}
    }
    init(){
        city=defaults.string(forKey:"city") ?? "moscow";addresses=read([Address].self,"addresses") ?? []
        selectedAddressID=defaults.string(forKey:"selected-address").flatMap(UUID.init(uuidString:))
        bag=read([BagItem].self,"bag") ?? [];favorites=Set(read([Int].self,"favorites") ?? []);favoriteDishes=Set(read([Int].self,"favorite-dishes") ?? [])
        theme=defaults.integer(forKey:"theme");person=read(Person.self,"person") ?? Person();signedIn=api.signedIn
        if let cached=read(CatalogResponse.self,"server-catalog"){catalog=cached.catalog;catalogRevision=cached.revision}
        if let key=pendingProfileKey{dirtyProfile=Set(defaults.stringArray(forKey:key) ?? []).intersection(appRole=="customer" ? ["city","theme","addresses","selectedAddressID","bag","favorites","favoriteDishes","person"]:["theme"])}
    }
    // A guest may enter an address before signing in to checkout. Merge it with
    // the authenticated address book instead of replacing that book or losing
    // the locally chosen delivery point. The draft is scoped to the new session.
    private func mergeGuestAddresses(){
        guard appRole=="customer",let key=pendingProfileKey.map({$0+"-guest-addresses"}),let draft=read(GuestAddressDraft.self,key)else{return}
        var merged=addresses,chosen:Address?
        for a in draft.addresses{
            let known=merged.first{$0.id==a.id || ($0.city==a.city && $0.point.distance(a.point)<3 && $0.flat==a.flat && $0.entrance==a.entrance && $0.floor==a.floor && AddressSearch.normalize($0.title)==AddressSearch.normalize(a.title))}
            if let known=known{if draft.selected==a.id{chosen=known}}else{merged.append(a);if draft.selected==a.id{chosen=a}}
        }
        if merged != addresses{addresses=merged}
        if let chosen=chosen{selectAddress(chosen)}
        defaults.removeObject(forKey:key)
    }
    private func persist<T:Encodable>(_ v:T,_ k:String){if let d=try? JSONEncoder().encode(v){defaults.set(d,forKey:k)}}
    private func read<T:Decodable>(_ t:T.Type,_ k:String)->T?{defaults.data(forKey:k).flatMap{try? JSONDecoder().decode(t,from:$0)}}
    var address:Address?{addresses.first{$0.id==selectedAddressID && $0.city==city}}
    var currentCity:City?{catalog.cities[city]}
    var subtotal:Int{bag.reduce(0){$0+$1.price*$1.n}}
    var bagCount:Int{bag.reduce(0){$0+$1.n}}
    var activeOrder:Order?{orders.first{$0.active && !$0.canFinish} ?? orders.first{$0.canFinish}}
    var activeCourierOrder:Order?{dashboard?.mine.first{$0.active && $0.elapsed<235}}
    func saveAddress(_ a:Address){if let i=addresses.firstIndex(where:{$0.id==a.id}){addresses[i]=a}else{addresses.append(a)};selectAddress(a)}
    func selectAddress(_ a:Address){city=a.city;selectedAddressID=a.id}
    func removeAddress(_ a:Address){addresses.removeAll{$0.id==a.id};if selectedAddressID==a.id{if let next=addresses.first{selectAddress(next)}else{selectedAddressID=nil}}}
    func setFavorite(_ id:Int){if favorites.contains(id){favorites.remove(id)}else{favorites.insert(id)}}
    func setDishFavorite(_ id:Int){if favoriteDishes.contains(id){favoriteDishes.remove(id)}else{favoriteDishes.insert(id)}}
    func add(_ dish:Dish,restaurant:Restaurant,quantity:Int=1,option:String="",extra:Int=0,replace:Bool=false)->Bool{
        if let r=bag.first?.r,r != restaurant.id{guard replace else{return false};bag=[]}
        let item=BagItem(d:dish.id,r:restaurant.id,n:quantity,price:dish.price+restaurant.id%4*10+extra,opt:option)
        if let i=bag.firstIndex(where:{$0.id==item.id}){bag[i].n=min(30,bag[i].n+quantity)}else{guard bag.count<40 else{error="В корзине не больше 40 позиций";return false};bag.append(item)};return true
    }
    func change(_ item:BagItem,delta:Int){guard let i=bag.firstIndex(where:{$0.id==item.id})else{return};bag[i].n=min(30,bag[i].n+delta);if bag[i].n<=0{bag.remove(at:i)}}
    func delivery(_ pick:Bool)->Int{guard let r=bag.first?.r,!pick,subtotal<CatalogSearch.freeDeliveryMinimum,!CatalogSearch.freeDelivery(r) else{return 0};return 99}
    func login(email:String,password:String,register:Bool)async{
        guard !signingIn else{return};let guest=GuestAddressDraft(addresses:signedIn ? []:addresses,selected:selectedAddressID)
        signingIn=true;defer{signingIn=false};do{
            try await api.signIn(email:email,password:password,register:register);signedIn=api.signedIn;profileReady=false;dirtyProfile=[];lastProfileRead = .distantPast
            if appRole=="customer",!guest.addresses.isEmpty,let key=pendingProfileKey{persist(guest,key+"-guest-addresses")}
            await refresh()
        }catch{self.error=error.localizedDescription}
    }
    func logout()async{
        if signedIn,!profileSyncing{await syncProfile()}
        if let key=pendingProfileKey{defaults.removeObject(forKey:key);defaults.removeObject(forKey:key+"-guest-addresses")}
        loggingOut=true;defer{loggingOut=false};profileDebounce?.cancel();await api.logout();clearAccountState()
    }
    private func clearAccountState(){
        profileDebounce?.cancel();signedIn=false;orders=[];unread=[:];dashboard=nil;kitchen=[];enabledZones=[:];profileReady=false;dirtyProfile=[];profileError=nil;connectionError=nil;failures=0
        suppressProfileChanges=true;addresses=[];selectedAddressID=nil;bag=[];favorites=[];favoriteDishes=[];person=Person();suppressProfileChanges=false
    }
    func refresh()async {
        guard signedIn,!polling,!loggingOut else{return};polling=true;defer{polling=false}
        let token=api.token
        do{
            try await api.loadAccount()
            if appRole=="restaurant"{
                let response:KitchenResponse=try await api.request("restaurant/dashboard")
                guard api.token==token,!Task.isCancelled else{return}
                if kitchen != response.orders{kitchen=response.orders}
                connectionError=nil;failures=0;return
            }
            async let zonesRequest:ZonesResponse=api.request("zones")
            if appRole=="courier"{
                let value:Dashboard=try await api.request("courier/dashboard")
                guard api.token==token,!Task.isCancelled else{return}
                if dashboard != value{dashboard=value}
            }else{
                let response:OrdersResponse=try await api.request("orders")
                guard api.token==token,!Task.isCancelled else{return}
                if orders != response.orders{orders=response.orders}
            }
            let zones=try await zonesRequest
            guard api.token==token,!Task.isCancelled else{return}
            if enabledZones != zones.zones{enabledZones=zones.zones}
            connectionError=nil;failures=0
            let current=appRole=="courier" ? activeCourierOrder:activeOrder
            if let order=current{
                let channels=appRole=="courier" ? ["courier"]:(order.assigned ? ["courier","support"]:["support"])
                for channel in channels{
                    if let response:MessagesResponse=try? await api.request("orders/"+order.key+"/messages?channel="+channel),api.token==token{
                        updateUnread(order.key,channel,response.unread ?? 0)
                    }
                }
            }
            await syncProfile()
        }catch{
            if Task.isCancelled{return}
            if !api.signedIn{clearAccountState();return}
            if api.token==token{connectionError=error.localizedDescription;failures=min(4,failures+1)}
        }
    }
    func applyCourierOrder(_ order:Order){
        guard let d=dashboard else{return}
        var mine=d.mine.filter{$0.key != order.key};mine.insert(order,at:0)
        dashboard=Dashboard(courier:d.courier,application:d.application,available:d.available.filter{$0.key != order.key},mine:mine)
    }
    func applyCourierState(_ courier:Courier,clearOffers:Bool=false){
        guard let d=dashboard else{return}
        dashboard=Dashboard(courier:courier,application:d.application,available:courier.online && !clearOffers ? d.available:[],mine:d.mine)
    }
    func action(_ work:()async throws->Void)async {guard !busy else{return};busy=true;defer{busy=false};do{try await work();await refresh()}catch{self.error=error.localizedDescription;if !api.signedIn{clearAccountState()}}}
    func checkout(pick:Bool,how:String,comment:String,pay:String)async throws->Order{
        guard signedIn,profileReady,let restaurant=bag.first?.r,let c=currentCity,c.hubs.count>0 else{throw VeloError(message:"Войдите и добавьте блюда")}
        let h=c.hubs[restaurant%c.hubs.count],a=address,cart=bag,chosenCity=city
        let checkoutToken=api.token
        var route:[Point]?=nil
        if !pick{guard let a=a,a.complete,let z=catalog.zones.first(where:{$0.city==city && $0.contains(a.point)}),enabledZones[z.id] != false else{throw VeloError(message:"Укажите полный адрес внутри доступной зоны")};route=try await Router.get(h.point,a.point).points}
        guard api.token==checkoutToken,bag==cart,city==chosenCity,(pick || address==a) else{throw VeloError(message:"Корзина или адрес изменились. Проверьте заказ.")}
        let items=cart.map{["d":$0.d,"r":$0.r,"n":$0.n,"price":$0.price,"opt":$0.opt] as [String:Any]}
        var payload:[String:Any]=["r":restaurant,"bag":items,"pick":pick,"city":chosenCity,"address":a?.title ?? h.name,"flat":a.map{[$0.flat,$0.entrance,$0.floor]} ?? [],"how":how,"comment":comment,"pay":pay,"off":0,"use":0]
        if let a=a,!pick{payload["destination"]=[a.point.lat,a.point.lon]}
        // Reuse the same order ID across a retry of the same checkout.
        let fingerprint=SHA256.hash(data:try JSONSerialization.data(withJSONObject:payload,options:[.sortedKeys])).map{String(format:"%02x",$0)}.joined()
        let slot=(pendingProfileKey ?? "guest")+"-checkout"
        let pending=defaults.dictionary(forKey:slot)
        let key=(pending?["fingerprint"] as? String)==fingerprint ? (pending?["key"] as? String ?? UUID().uuidString.lowercased()):UUID().uuidString.lowercased()
        defaults.set(["fingerprint":fingerprint,"key":key],forKey:slot);payload["key"]=key
        if let route=route{payload["route"]=route.map{[$0.lat,$0.lon]}}
        let result:OrderResponse=try await api.request("orders",body:payload)
        defaults.removeObject(forKey:slot)
        guard api.token==checkoutToken else{throw VeloError(message:"Сеанс изменился. Откройте историю заказов.")}
        orders.removeAll{$0.key==result.order.key};orders.insert(result.order,at:0)
        if bag==cart{bag=[]};await syncProfile()
        return result.order
    }
}
