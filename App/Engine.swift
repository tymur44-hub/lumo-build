import SwiftUI
import CoreLocation
import AVFoundation
import UserNotifications
import ActivityKit
import Network
import MapKit

extension Point {
    var coord:CLLocationCoordinate2D { .init(latitude:lat,longitude:lon) }
}
func km(_ meters:Double)->String {meters<1000 ? "\(Int(max(0,meters))) м":String(format:"%.1f км",meters/1000)}
func clock(_ seconds:Double)->String {String(format:"%d:%02d:%02d",Int(seconds)/3600,Int(seconds)/60%60,Int(seconds)%60)}
enum Panel:String,Identifiable {
    case search="Куда поедем?",origin="Откуда?",station="Станция",plan="Маршруты",trains="Поезда",history="Мои поездки",profile="Профиль",layers="Карта",stops="Станции по пути",stats="Поездка",alarm="Разбудить",near="Рядом",favorites="Избранное",report="Итоги поездки"
    var id:String { rawValue }
}
final class Engine:NSObject,ObservableObject,CLLocationManagerDelegate,UNUserNotificationCenterDelegate {
    let gps=CLLocationManager(), speech=AVSpeechSynthesizer(), net=NWPathMonitor()
    let center=UNUserNotificationCenter.current()
    @Published var stations=[Station]()
    @Published var route:Route?
    @Published var origin:Station?
    @Published var dest:Station?
    @Published var selected:Station?
    @Published var panel:Panel?
    @Published var history=[Trip]()
    @Published var report:Trip?
    @Published var trip:Trip?
    @Published var active=false
    @Published var demo=false
    @Published var busy=false
    @Published var offline=false
    @Published var follow=false
    @Published var wake=false
    @Published var position:Point?
    @Published var raw:Point?
    @Published var speed:Double?
    @Published var accuracy:Double?
    @Published var m=0.0
    @Published var bearing=0.0
    @Published var rate=10.0
    @Published var alarm=0.0
    @Published var status="Ожидание GPS"
    @Published var error:String?
    @Published var camera=0
    @Published var zoom=1.0
    @Published var pitch=true
    @Published var overview=false
    @Published var favorites=Set(UserDefaults.standard.stringArray(forKey:"stars") ?? [])
    @Published var now=Date()
    var switching=false
    var last:Date?, matched:Date?, stationary:Date?, liveDate=Date.distantPast
    var announced="",simM=0.0,simV=0.0,dwell=0.0,simClock=Date(),lastStop=0.0
    var live:Activity<Journey>?
    private var timer:Timer?
    var next:Stop? {route?.stops.dropFirst().first{$0.m>m+45} ?? route?.stops.last}
    var remaining:Double {max(0,(route?.length ?? 0)-m)}
    var progress:Double {min(1,m/max(1,route?.length ?? 1))}
    var velocity:String {speed.map{String(Int(($0*3.6).rounded()))} ?? "—"}
    var etaSeconds:Double? {
        guard route != nil,matched != nil,let v=speed,v>2 else{return nil}
        return remaining/v
    }
    var eta:String {etaSeconds.map{now.addingTimeInterval($0).formatted(date:.omitted,time:.shortened)} ?? "—"}
    let folder=URL.applicationSupportDirectory.appending(path:"Rail")
    var defaults:UserDefaults {.standard}
    override init(){
        super.init()
        defaults.register(defaults:["live":true])
        try? FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        gps.delegate=self
        gps.activityType = .otherNavigation
        gps.showsBackgroundLocationIndicator=true
        gps.desiredAccuracy=kCLLocationAccuracyBest
        center.delegate=self
        net.pathUpdateHandler={ [weak self] path in DispatchQueue.main.async{self?.offline=path.status != .satisfied} }
        net.start(queue:DispatchQueue(label:"connection"))
        timer=Timer.scheduledTimer(withTimeInterval:0.5,repeats:true){[weak self] _ in self?.tick()}
        DispatchQueue.global(qos:.userInitiated).async {
            let files=(try? FileManager.default.contentsOfDirectory(at:self.folder,includingPropertiesForKeys:nil)) ?? []
            let records=files.filter{$0.pathExtension=="trip"}.compactMap{self.read($0)}.sorted{$0.start>$1.start}
            DispatchQueue.main.async{self.history=records}
            guard let url=Bundle.main.url(forResource:"rail",withExtension:"bin"),
                  let list=Bundle.main.url(forResource:"stations",withExtension:"json"),
                  railLoad(url.path)==1,let data=try? Data(contentsOf:list),
                  let all=try? JSONDecoder().decode([Station].self,from:data) else {
                DispatchQueue.main.async{self.error="Нет пакета путей. Доступна свободная запись GPS."};return
            }
            DispatchQueue.main.async{
                self.stations=all
                #if DEBUG
                if self.defaults.bool(forKey:"testRide") {
                    self.origin=all.first{$0.aliases.contains("Moscow Leningradsky")}
                    self.dest=all.first{$0.name=="Тверь"}
                    self.plan()
                }
                #endif
            }
        }
    }
    func read(_ url:URL)->Trip? {
        guard let data=try? Data(contentsOf:url) else{return nil}
        return try? JSONDecoder().decode(Trip.self,from:data)
    }
    var draft:URL {folder.appending(path:"active.json")}
    func save(_ t:Trip,_ url:URL){
        do {try JSONEncoder().encode(t).write(to:url,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])}
        catch {self.error="Не удалось сохранить запись. Проверьте свободное место."}
    }
    func toggle(_ st:Station){
        if favorites.contains(st.id){favorites.remove(st.id)}else{favorites.insert(st.id)}
        defaults.set(Array(favorites),forKey:"stars")
    }
    func nearest(_ p:Point)->Station? { stations.min{distanceM($0.point,p)<distanceM($1.point,p)} }
    func locate(){
        switch gps.authorizationStatus {
        case .notDetermined:gps.requestWhenInUseAuthorization()
        case .authorizedAlways,.authorizedWhenInUse:
            if active && !demo {gps.startUpdatingLocation()}else{gps.requestLocation()}
        default:error="Включите геолокацию для ЖД Навигатора в настройках iPhone или выберите демонстрацию."
        }
    }
    func locationManagerDidChangeAuthorization(_ manager:CLLocationManager){
        if [.authorizedAlways,.authorizedWhenInUse].contains(manager.authorizationStatus){locate()}
    }
    func locationManager(_ manager:CLLocationManager,didFailWithError e:Error){if !demo {speed=nil;status="Нет GPS"}}
    func locationManager(_ manager:CLLocationManager,didUpdateLocations locations:[CLLocation]){
        guard !demo,let l=locations.last,l.horizontalAccuracy>=0,l.horizontalAccuracy<=100,abs(l.timestamp.timeIntervalSinceNow)<12 else{return}
        let p=Point(lat:l.coordinate.latitude,lon:l.coordinate.longitude)
        raw=p
        if active {
            feed(p,l.timestamp,l.speed,l.course,l.horizontalAccuracy,l.verticalAccuracy>=0 ? l.altitude:nil)
        } else {position=p;if follow {camera+=1}}
    }
    func plan(resume:Trip?=nil){
        guard let a=origin,let b=dest,a != b,!stations.isEmpty else {error="Выберите две разные станции после загрузки путей.";return}
        let all=stations
        busy=true
        DispatchQueue.global(qos:.userInitiated).async {
            let result=Route.build(a,b,all)
            DispatchQueue.main.async{
                self.busy=false
                guard let r=result else {self.error="Нет непрерывной цепочки путей. Выберите другие станции или свободную поездку.";return}
                self.route=r; self.panel=nil;self.overview=true;self.follow=false;self.camera+=1
                if self.active && self.switching {
                    self.switching=false
                    self.trip?.title=r.title
                    self.trip?.stations=[a,b]
                    self.overview=false;self.follow=true;self.matched=nil;self.m=0
                    self.status="Ожидание GPS"
                    if let t=self.trip {self.save(t,self.draft)}
                    self.camera+=1
                }else if let t=resume {self.start(false,resume:t)}
                #if DEBUG
                if self.defaults.bool(forKey:"testRide") {self.start(true)}
                #endif
            }
        }
    }
    func background(_ on:Bool){
        gps.allowsBackgroundLocationUpdates=on && active && !demo
        gps.pausesLocationUpdatesAutomatically = !on
    }
    func start(_ simulation:Bool,resume:Trip?=nil){
        if active {return}
        if !simulation && [.denied,.restricted].contains(gps.authorizationStatus){locate();return}
        panel=nil;demo=simulation;active=true;overview=false;follow=true;zoom=1
        last=nil;matched=nil;stationary=nil;announced="";speed=nil;accuracy=nil
        m=0;simM=0;simV=0;lastStop=0;dwell=0;simClock=Date()
        status=simulation ? "Демонстрация":"Ожидание GPS"
        trip=resume ?? Trip(title:route?.title ?? "Свободная поездка",stations:route.map{[$0.stops.first!.station,$0.stops.last!.station]} ?? [])
        position=simulation ? route?.line.first:raw
        if !simulation {
            if let t=trip {save(t,draft)}
            background(defaults.bool(forKey:"background"))
            locate()
            if defaults.bool(forKey:"live") && ActivityAuthorizationInfo().areActivitiesEnabled {
                live=try? Activity.request(attributes:Journey(title:trip!.title),content:content(),pushType:nil)
            }
        }
        UIApplication.shared.isIdleTimerDisabled=defaults.bool(forKey:"screen")
        camera+=1
        say(simulation ? "Демонстрация":"Приятной поездки")
    }
    func content()->ActivityContent<Journey.ContentState>{
        .init(state:.init(station:matched == nil ? status:next?.station.name ?? status,speed:velocity,left:route == nil ? km(trip?.total ?? 0):km(remaining),eta:eta,progress:progress),staleDate:Date().addingTimeInterval(35))
    }
    func finish(){
        if !demo,let t=trip,!t.track.isEmpty {
            save(t,folder.appending(path:t.id.uuidString+".trip"))
            history.insert(t,at:0);report=t;panel = .report
        }
        if !demo && error==nil {try? FileManager.default.removeItem(at:draft)}
        if let item=live {Task{await item.end(nil,dismissalPolicy:.immediate)}}
        live=nil;gps.stopUpdatingLocation();background(false)
        center.removePendingNotificationRequests(withIdentifiers:["wake"])
        UIApplication.shared.isIdleTimerDisabled=false
        speech.stopSpeaking(at:.immediate)
        active=false;demo=false;switching=false;trip=nil;route=nil;position=raw;m=0;alarm=0;wake=false;follow=false;overview=false
    }
    func say(_ text:String){
        guard !defaults.bool(forKey:"mute") else{return}
        let msg=AVSpeechUtterance(string:text)
        msg.voice=AVSpeechSynthesisVoice(language:"ru-RU")
        speech.speak(msg)
    }
    func feed(_ p:Point,_ date:Date,_ v:Double,_ direction:Double,_ acc:Double,_ h:Double?){
        let dt=date.timeIntervalSince(last ?? date)
        guard dt>=0 else{return}
        last=date;accuracy=acc;speed=(0...110).contains(v) ? v:nil
        var point=p
        if let r=route {
            let elapsed=date.timeIntervalSince(matched ?? date)
            let hit=matchGPS(r.line,r.s,Int32(r.line.count),p,acc,direction,matched == nil ? -1:m,elapsed,v)
            guard hit.meters>=0 else {status="Вне маршрута";speed=nil;stationary=nil;return}
            matched=date;m=hit.meters;point=hit.p;bearing=r.heading(m)
            status=demo ? "Демонстрация":"GPS · путь по OSM"
            if remaining<100 && v>=0 && v<0.9 && acc<40 {
                if stationary==nil {stationary=date}
                if date.timeIntervalSince(stationary!)>=15 {status="У цели"}
            }else{stationary=nil}
            if let stop=next,stop.m-m<5000,announced != stop.id {
                announced=stop.id;say("Впереди станция "+stop.station.name)
            }
            if alarm != 0 && (alarm<0 ? remaining <= -alarm:(etaSeconds ?? .infinity)<=alarm) {trigger()}
        }else{status="Свободная поездка";if direction>=0 {bearing=direction}}
        position=point
        if !demo {
            let prev=trip?.track.last
            let gap=date.timeIntervalSince(prev?.time ?? date)
            let delta=prev.map{distanceM($0.pos.p,point)} ?? 0
            let distance=(prev?.distance ?? 0)+((gap>0 && gap<60 && delta<gap*110+acc && v>0.6) ? delta:0)
            trip?.track.append(Sample(pos:Pin(point),time:date,speed:speed,height:h,distance:distance))
            if let t=trip,t.track.count%30==1 {save(t,draft)}
            if let item=live,date.timeIntervalSince(liveDate)>12 {
                liveDate=date;let value=content();Task{await item.update(value)}
            }
        }
    }
    func tick(){
        guard active else{return}
        now=Date()
        if demo,let r=route {
            let steps=Int(rate*2)
            for _ in 0..<steps {
                simClock.addTimeInterval(0.25)
                if dwell>0 {dwell-=0.25;continue}
                let target=r.stops.first{$0.m>lastStop+1}?.m ?? r.length
                let left=max(0,target-simM)
                simV=min(65,simV+0.25,sqrt(2*left))
                simM=min(target,simM+simV*0.25)
                if target-simM<0.2 {simM=target;lastStop=target;simV=0;dwell=25}
            }
            feed(r.at(simM),simClock,simV,r.heading(simM),4,nil)
            #if DEBUG
            if defaults.bool(forKey:"testRide"), m>10, speed != nil {
                try? Data("ok".utf8).write(to:URL.documentsDirectory.appending(path:"ride-ok"))
            }
            #endif
        }else if let last,now.timeIntervalSince(last)>10 {speed=nil;status="Нет GPS · последняя точка";stationary=nil}
    }
    func trigger(){
        alarm=0;wake=true
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        say("Скоро ваша станция")
        if !demo && UIApplication.shared.applicationState != .active {notify(1)}
    }
    func notify(_ delay:Double){
        let c=UNMutableNotificationContent()
        c.title="Скоро ваша станция";c.body=dest?.name ?? "Проверьте маршрут";c.sound = .default
        center.add(UNNotificationRequest(identifier:"wake",content:c,trigger:UNTimeIntervalNotificationTrigger(timeInterval:delay,repeats:false)),withCompletionHandler:nil)
    }
    func userNotificationCenter(_ center:UNUserNotificationCenter,didReceive response:UNNotificationResponse,withCompletionHandler done:@escaping()->Void){
        DispatchQueue.main.async{self.wake=true};done()
    }
    func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,withCompletionHandler done:@escaping(UNNotificationPresentationOptions)->Void){
        DispatchQueue.main.async{self.wake=true};done([.sound])
    }
}
