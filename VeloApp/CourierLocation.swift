import SwiftUI
import CoreLocation
import AVFoundation
import UIKit

@MainActor final class GPSBackgroundLease {
    private var id:UIBackgroundTaskIdentifier = .invalid
    init(){id=UIApplication.shared.beginBackgroundTask(withName:"Velo location update"){[weak self] in self?.end()}}
    func end(){if id != .invalid{UIApplication.shared.endBackgroundTask(id);id = .invalid}}
}

struct NavigationCue:Equatable {
    let title:String
    let detail:String
    let symbol:String
    let distance:Int
    let stepIndex:Int
}

// One service for the entire courier application, not for individual screens.
// Location is shared with the backend only for a server-authorized active delivery.
@MainActor final class CourierGPS:NSObject,ObservableObject,CLLocationManagerDelegate {
    private let manager=CLLocationManager()
    private let speaker=AVSpeechSynthesizer()
    @Published private(set) var location:Point?
    @Published private(set) var status="GPS выключен"
    @Published private(set) var active=false
    @Published private(set) var heading:Double?
    @Published private(set) var speed:Double=0
    @Published private(set) var route:RouteResult?
    @Published private(set) var routeError:String?
    @Published private(set) var routing=false
    @Published private(set) var lastSent:Date?
    @Published private(set) var authorization:CLAuthorizationStatus = .notDetermined
    @Published var sound=true
    private weak var store:VeloStore?
    private var mode:Bool? // nil: off, false: shift without delivery, true: active delivery
    private var orderKey:String?
    private var orderTarget:Point?
    private var epoch=UUID()
    private var lastLocation:CLLocation?
    private var previousLocation:CLLocation?
    private var lastSendAttempt=Date.distantPast
    private var lastRouteAttempt=Date.distantPast
    private var lastBackgroundRefresh=Date.distantPast
    private var sending=false
    private var routeTask:Task<Void,Never>?
    private var spokenKey:String?
    private var blockedUntil=Date.distantPast
    private var backgroundAllowed:Bool{(Bundle.main.object(forInfoDictionaryKey:"UIBackgroundModes") as? [String])?.contains("location")==true}
    override init(){
        super.init();manager.delegate=self;manager.activityType = .otherNavigation
        authorization=manager.authorizationStatus
    }
    var gpsReady:Bool{active && location != nil && lastLocation.map{abs($0.timestamp.timeIntervalSinceNow)<45}==true}
    var canRequestAlways:Bool{authorization == .authorizedWhenInUse}
    var remainingMeters:Int?{
        guard let route=route,let p=route.progress(location),p.offset<=95 else{return nil}
        return max(0,Int(Double(route.distance)*(p.remaining/max(1,p.total))))
    }
    var remainingMinutes:Int?{
        guard let route=route,let p=route.progress(location),p.offset<=95 else{return nil}
        return max(1,Int(ceil(Double(route.duration)*(p.remaining/max(1,p.total))/60)))
    }
    var cue:NavigationCue?{
        guard let route=route,let p=route.progress(location),p.offset<100 else{return nil}
        if p.remaining<18{return NavigationCue(title:"Вы рядом",detail:"Найдите вход по адресу",symbol:"mappin.circle.fill",distance:Int(p.remaining),stepIndex:route.steps.count)}
        if let pair=route.steps.enumerated().first(where:{$0.offset>0 && $0.element.along>=p.along-8}){
            let d=max(0,Int(pair.element.along-p.along)),rounded=(d/10)*10
            return NavigationCue(title:d<15 ? "Сейчас":(d>=1000 ? "Через "+String(format:"%.1f км",Double(d)/1000):"Через \(max(10,rounded)) м"),detail:pair.element.text,symbol:pair.element.symbol,distance:d,stepIndex:pair.offset)
        }
        return NavigationCue(title:"Продолжайте путь",detail:"По отмеченному маршруту",symbol:"arrow.up",distance:Int(p.remaining),stepIndex:0)
    }
    func synchronize(_ store:VeloStore){
        self.store=store
        guard appRole=="courier",store.signedIn,store.api.signedIn,
              let dashboard=store.dashboard,dashboard.courier?.online==true,
              dashboard.courier?.status=="approved",dashboard.application?.status=="approved" else{stop();return}
        let order=store.activeCourierOrder,newMode=order != nil
        let changed=order?.key != orderKey || order?.nextDestination != orderTarget
        if changed{
            epoch=UUID();routeTask?.cancel();routeTask=nil;routing=false;route=nil;routeError=nil;spokenKey=nil
            orderKey=order?.key;orderTarget=order?.nextDestination;lastSent=nil;lastSendAttempt = .distantPast;lastRouteAttempt = .distantPast;blockedUntil = .distantPast
        }
        let modeChanged=mode != newMode
        mode=newMode
        if modeChanged || !active{configureManager(delivery:newMode)}
        if changed,let sample=lastLocation,abs(sample.timestamp.timeIntervalSinceNow)<15{process(sample)}
    }
    private func configureManager(delivery:Bool){
        guard mode != nil else{return}
        if backgroundAllowed{manager.allowsBackgroundLocationUpdates=true;manager.showsBackgroundLocationIndicator=true}
        manager.desiredAccuracy=delivery ? kCLLocationAccuracyBest:kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter=delivery ? kCLDistanceFilterNone:25
        manager.pausesLocationUpdatesAutomatically = !delivery
        authorization=manager.authorizationStatus
        switch authorization{
        case .notDetermined:active=false;status="Разрешите GPS";manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse,.authorizedAlways:
            active=true;status=location==nil ? "Получаем GPS…":"GPS активен"
            manager.startUpdatingLocation()
        case .denied,.restricted:active=false;status="Нет разрешения на GPS";manager.stopUpdatingLocation()
        @unknown default:active=false;status="GPS недоступен"
        }
    }
    func requestBackgroundPermission(){
        guard mode != nil else{return}
        if manager.authorizationStatus == .authorizedWhenInUse{manager.requestAlwaysAuthorization()}
        else if manager.authorizationStatus == .notDetermined{manager.requestWhenInUseAuthorization()}
        else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted,
                let url=URL(string:UIApplication.openSettingsURLString){UIApplication.shared.open(url)}
    }
    func stop(){
        guard mode != nil || active || location != nil || orderKey != nil else{return}
        epoch=UUID();mode=nil;orderKey=nil;orderTarget=nil
        manager.stopUpdatingLocation();if backgroundAllowed{manager.allowsBackgroundLocationUpdates=false}
        routeTask?.cancel();routeTask=nil;routing=false;route=nil;routeError=nil;lastSent=nil;lastLocation=nil;previousLocation=nil;location=nil;heading=nil;speed=0;active=false;status="GPS выключен";speaker.stopSpeaking(at:.immediate);spokenKey=nil
    }
    func locationManagerDidChangeAuthorization(_ manager:CLLocationManager){
        authorization=manager.authorizationStatus
        if let mode=mode{configureManager(delivery:mode)}
    }
    func locationManager(_ manager:CLLocationManager,didUpdateLocations locations:[CLLocation]){
        guard mode != nil,active,let sample=locations.last,sample.horizontalAccuracy>=0,sample.horizontalAccuracy<=120,abs(sample.timestamp.timeIntervalSinceNow)<20 else{return}
        if let last=lastLocation,sample.timestamp<last.timestamp{return}
        previousLocation=lastLocation;lastLocation=sample;location=Point(sample.coordinate)
        speed=max(0,sample.speed)
        if sample.course>=0 && sample.course<360{heading=sample.course}
        else if let last=previousLocation,last.distance(from:sample)>5{
            let a=last.coordinate,b=sample.coordinate,dy=(b.latitude-a.latitude),dx=(b.longitude-a.longitude)*cos(a.latitude*Double.pi/180)
            heading=(atan2(dx,dy)*180/Double.pi+360).truncatingRemainder(dividingBy:360)
        }
        status="GPS активен"
        process(sample)
    }
    func locationManager(_ manager:CLLocationManager,didFailWithError error:Error){
        if let e=error as? CLError,e.code == .locationUnknown{return}
        status="GPS недоступен"
    }
    private func process(_ sample:CLLocation){
        guard let store=store,let order=store.activeCourierOrder,order.key==orderKey,store.signedIn,store.api.signedIn,mode==true,order.active,
              store.dashboard?.courier?.online==true else{return}
        if let city=store.catalog.cities[order.city],!city.includes(Point(sample.coordinate)){status="Вне города доставки";return}
        if Date().timeIntervalSince(lastSendAttempt)>2,!sending,Date()>blockedUntil{
            lastSendAttempt=Date();sending=true
            let generation=epoch
            Task{[weak self] in await self?.publish(sample,key:order.key,generation:generation)}
        }
        speakIfNeeded()
    }
    private func publish(_ sample:CLLocation,key:String,generation:UUID)async{
        defer{sending=false}
        guard let store=store,generation==epoch,orderKey==key,store.activeCourierOrder?.key==key,store.api.signedIn else{return}
        let lease=GPSBackgroundLease();defer{lease.end()}
        let point=Point(sample.coordinate)
        var body:[String:Any]=["key":key,"point":[point.lat,point.lon],"accuracy":sample.horizontalAccuracy]
        if let heading=heading{body["heading"]=heading}
        do{
            let _:OK=try await store.api.request("courier/location",body:body)
            guard generation==epoch else{return}
            lastSent=Date();status="GPS активен"
            let deviation=route?.progress(location)?.offset ?? Double.infinity
            if !routing,(route==nil || deviation>65),Date().timeIntervalSince(lastRouteAttempt)>34{rebuildRoute(force:false)}
        }catch{
            guard generation==epoch else{return}
            status="GPS · нет связи";blockedUntil=Date().addingTimeInterval(6)
            if !store.api.signedIn{stop()}
        }
        // Background fixes also keep the order/shift state current; logout or cancellation stops sharing.
        if Date().timeIntervalSince(lastBackgroundRefresh)>20{
            lastBackgroundRefresh=Date()
            await store.refresh()
            if generation==epoch{synchronize(store)}
        }
    }
    func rebuildRoute(force:Bool=true){
        guard let store=store,let order=store.activeCourierOrder,order.key==orderKey,let p=location,let sent=lastSent,Date().timeIntervalSince(sent)<25,
             mode==true,!routing,Date().timeIntervalSince(lastRouteAttempt)>(force ? 9:34) else{return}
        routing=true;lastRouteAttempt=Date();routeError=nil
        let key=order.key,destination=order.nextDestination,vehicle=store.dashboard?.courier?.vehicle ?? "bike",generation=epoch
        routeTask=Task{[weak self,weak store] in
            guard let self=self,let store=store else{return}
            defer{if self.epoch==generation{self.routing=false;self.routeTask=nil}}
            do{
                let result=try await Router.get(p,destination,vehicle:vehicle)
                guard !Task.isCancelled,self.epoch==generation,self.orderKey==key,store.activeCourierOrder?.nextDestination==destination,store.api.signedIn else{return}
                // Keep routing and GPS uploads independent: valid samples continue during routing.
                let _:OK=try await store.api.request("courier/route",body:["key":key,"route":result.points.map{[$0.lat,$0.lon]}])
                guard !Task.isCancelled,self.epoch==generation else{return}
                self.route=result;self.routeError=nil;self.spokenKey=nil;self.speakIfNeeded()
            }catch{if !Task.isCancelled,self.epoch==generation{self.routeError=error.localizedDescription}}
        }
    }
    private func speakIfNeeded(){
        guard sound,mode==true,let cue=cue,cue.distance<=170 else{return}
        let zone=cue.distance<=35 ? 1:0
        let key="\(cue.stepIndex)-\(zone)"
        guard spokenKey != key else{return}
        spokenKey=key
        let message=cue.distance<15 ? cue.detail:cue.title+", "+cue.detail
        let speech=AVSpeechUtterance(string:message);speech.voice=AVSpeechSynthesisVoice(language:"ru-RU");speech.rate=AVSpeechUtteranceDefaultSpeechRate*0.94
        if speaker.isSpeaking{speaker.stopSpeaking(at:.word)}
        speaker.speak(speech)
    }
}
