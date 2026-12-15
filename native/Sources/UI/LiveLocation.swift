
import SwiftUI
import CoreLocation
import MapKit

@MainActor final class LumoLiveLocation:NSObject,ObservableObject,CLLocationManagerDelegate {
    static let shared=LumoLiveLocation()
    @Published private(set) var sessions:[String:Date]=[:]
    private let manager=CLLocationManager()
    private var owner:String?
    private var lastUpload=Date.distantPast
    private var previous:CLLocation?
    private var lastSent:CLLocation?
    private var retrySoon=false
    private var pending=false
    private var busy=false
    private var tick:Task<Void,Never>?
    private override init(){super.init();manager.delegate=self;manager.desiredAccuracy=kCLLocationAccuracyNearestTenMeters;manager.distanceFilter=kCLDistanceFilterNone;manager.pausesLocationUpdatesAutomatically=false;manager.activityType = .otherNavigation}
    func start(chat:String,minutes:Int) async -> Bool {
        guard !busy,let me=AppModel.shared.myId else{return false}
        busy=true;defer{busy=false}
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
            for _ in 0..<120 {if manager.authorizationStatus != .notDetermined {break};try? await Task.sleep(nanoseconds:250_000_000)}
        }
        guard manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse else {AppModel.shared.say("Разрешите доступ к геопозиции");return false}
        do {
            guard let raw=try await API.shared.rpc("lm_live_location_start",["p_chat":chat,"p_minutes":minutes]) as? String,let id=UUID(uuidString:raw)?.uuidString.lowercased() else {throw NSError(domain:"LumoLocation",code:1)}
            let ok=await AppModel.shared.send(chatId:chat,kind:"text",body:"Геопозиция в реальном времени\nlumo://live-location/"+id)
            guard ok,AppModel.shared.myId==me else {_ = try? await API.shared.rpc("lm_live_location_stop",["p_id":id]);return false}
            if owner != me {halt()}
            owner=me;sessions[id]=Date().addingTimeInterval(Double(minutes==0 ? 1440:minutes)*60)
            manager.allowsBackgroundLocationUpdates=true;manager.showsBackgroundLocationIndicator=true;manager.startUpdatingLocation()
            if tick==nil{tick=Task{[weak self] in while !Task.isCancelled {try? await Task.sleep(nanoseconds:15_000_000_000);guard let self,!Task.isCancelled else{return};await self.check()}}}
            AppModel.shared.say("Трансляция началась")
            return true
        } catch {AppModel.shared.say("Не удалось начать трансляцию. Доступна в закрытых личных чатах и группах.");return false}
    }
    func halt(){manager.stopUpdatingLocation();manager.allowsBackgroundLocationUpdates=false;tick?.cancel();tick=nil;sessions=[:];owner=nil;previous=nil;lastSent=nil;retrySoon=false;lastUpload = .distantPast}
    func stop(_ id:String) async {
        sessions.removeValue(forKey:id);if sessions.isEmpty{halt()}
        do{guard (try await API.shared.rpc("lm_live_location_stop",["p_id":id]) as? Bool)==true else{throw NSError(domain:"LumoLocation",code:2)}}
        catch{AppModel.shared.say("Передача остановлена на устройстве. Сервер не подтвердил остановку.")}
    }
    func stopAll() async {let ids=Array(sessions.keys);halt();for id in ids{_ = try? await API.shared.rpc("lm_live_location_stop",["p_id":id])}}
    private func check() async {
        guard owner==AppModel.shared.myId else{halt();return}
        sessions=sessions.filter{$0.value>Date()}
        if sessions.isEmpty{halt();return}
        if let rows=try? await API.shared.rpc("lm_live_location_mine") as? [JSON]{let active=Set(rows.compactMap{$0.str("id")});sessions=sessions.filter{active.contains($0.key)};if sessions.isEmpty{halt();return}}
        if let loc=previous,abs(loc.timestamp.timeIntervalSinceNow)<90 {await upload(loc)}
    }
    nonisolated func locationManager(_ manager:CLLocationManager,didUpdateLocations locations:[CLLocation]) {guard let loc=locations.last,loc.horizontalAccuracy>=0,abs(loc.timestamp.timeIntervalSinceNow)<60 else{return};Task{@MainActor in await self.upload(loc)}}
    nonisolated func locationManagerDidChangeAuthorization(_ manager:CLLocationManager){Task{@MainActor in if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {await self.stopAll()}}}
    nonisolated func locationManager(_ manager:CLLocationManager,didFailWithError error:Error){}
    private func upload(_ loc:CLLocation) async {
        guard !sessions.isEmpty,owner==AppModel.shared.myId else{return}
        previous=loc
        guard !pending else{return}
        sessions=sessions.filter{$0.value>Date()};if sessions.isEmpty{halt();return}
        let moved=lastSent.map{loc.distance(from:$0)>8} ?? true
        guard Date().timeIntervalSince(lastUpload) >= (retrySoon || moved ? 4:25) else{return}
        pending=true;defer{pending=false}
        lastUpload=Date();retrySoon=false
        var acceptedAny=false
        for id in Array(sessions.keys){
            guard sessions[id] != nil,owner==AppModel.shared.myId else{break}
            do {if let accepted=try await API.shared.rpc("lm_live_location_update",["p_id":id,"p_lat":loc.coordinate.latitude,"p_lng":loc.coordinate.longitude,"p_accuracy":loc.horizontalAccuracy]) as? Bool {if accepted{acceptedAny=true}else{sessions.removeValue(forKey:id)}}else{retrySoon=true}}catch{retrySoon=true}
        }
        if acceptedAny{lastSent=loc}
        if sessions.isEmpty{halt()}
    }
}
struct LiveLocationBanner:View {
    @ObservedObject private var live=LumoLiveLocation.shared
    var body:some View{if !live.sessions.isEmpty{HStack{Image(systemName:"location.fill").foregroundColor(Theme.a1);Text("Геопозиция транслируется").font(.caption.bold());Spacer();Button("Остановить"){Task{await live.stopAll()}}.font(.caption.bold()).foregroundColor(.red)}.padding(9).lumoGlass(RoundedRectangle(cornerRadius:16)).padding(.horizontal,12)}}
}
struct LiveLocationPoint:Identifiable {
    let id:String;let name:String;let coordinate:CLLocationCoordinate2D;let updated:Date?
}
private func liveDate(_ value:String?)->Date?{
    guard let value else{return nil};let f=ISO8601DateFormatter();f.formatOptions=[.withInternetDateTime,.withFractionalSeconds];return f.date(from:value) ?? ISO8601DateFormatter().date(from:value)
}
struct LumoLiveCard:View{
    let id:String,chat:String,mine:Bool
    @State private var row:JSON?
    @State private var open=false
    @State private var unavailable=false
    private var active:Bool{row?["active"] as? Bool == true}
    var body:some View{
        VStack(alignment:.leading,spacing:8){
            Button{open=true}label:{
                HStack{Image(systemName:"location.circle.fill").font(.system(size:36)).foregroundColor(Theme.a1)
                    VStack(alignment:.leading){Text("Геопозиция в реальном времени").font(.subheadline.bold());Text(unavailable ? "Нет доступа или связи" : row==nil ? "Загрузка…" : active ? (liveDate(row?.str("updated_at")).map{Date().timeIntervalSince($0)<90} == true ? "Обновляется · LIVE":"Ожидание координат / нет связи"):"Трансляция завершена").font(.caption)}
                    Spacer(minLength:0);Image(systemName:"chevron.right").font(.caption)
                }.foregroundColor(mine ? .white:Theme.text)
            }.buttonStyle(BouncyButtonStyle(drop:true))
            if active,let expiry=liveDate(row?.str("expires_at")){Text("До "+expiry.formatted(date:.omitted,time:.shortened)).font(.caption2)}
            if mine && active{Button("Остановить трансляцию",role:.destructive){Task{await LumoLiveLocation.shared.stop(id);await refresh()}}.font(.caption.bold())}
        }.frame(minWidth:220,maxWidth:260,alignment:.leading)
        .task(id:id){while !Task.isCancelled{await refresh();try? await Task.sleep(nanoseconds:8_000_000_000)}}
        .fullScreenCover(isPresented:$open){LumoLiveMap(title:"Геопозиция",liveId:id,chat:chat,mine:mine)}
    }
    private func refresh() async {do{row=try await API.shared.rpc("lm_live_location_read",["p_id":id,"p_chat":chat]) as? JSON;unavailable=row==nil}catch{unavailable=true;row=nil}}
}
struct LumoLiveMap:View{
    let title:String
    var point:CLLocationCoordinate2D?=nil
    var liveId:String?=nil
    var chat:String?=nil
    var mine=false
    @Environment(\.dismiss) private var dismiss
    @StateObject private var loc=OneShotLocation()
    @State private var points:[LiveLocationPoint]=[]
    @State private var row:JSON?
    @State private var active=false
    @State private var failed=false
    @State private var route:MKRoute?
    @State private var routeBusy=false
    @State private var routeError=""
    @State private var routeConfirm=false
    @State private var follow=true
    @State private var satellite=false
    @State private var selected:String?
    @State private var recenter=0
    @State private var routeMode=MKDirectionsTransportType.walking
    private var target:CLLocationCoordinate2D?{points.first(where:{$0.id==(selected ?? liveId)})?.coordinate ?? points.first?.coordinate}
    var body:some View{
        ZStack(alignment:.top){
            LumoMapSurface(points:points,route:route,follow:follow,center:target,recenter:recenter,satellite:satellite).ignoresSafeArea(edges:.bottom)
            VStack{
                HStack{Button{dismiss()}label:{Image(systemName:"xmark").frame(width:44,height:44).lumoGlass(Circle(),interactive:true)}.buttonStyle(BouncyButtonStyle(drop:true));Spacer();Text(title).font(.headline).padding(10).lumoGlass(Capsule());Spacer();Button{satellite.toggle()}label:{Image(systemName:"map").frame(width:44,height:44).lumoGlass(Circle(),interactive:true)}}
                Spacer()
                VStack(alignment:.leading,spacing:10){
                    if liveId != nil {
                        Text(failed ? "Нет доступа или связи":active ? "Трансляция активна":"Трансляция завершена").font(.headline)
                        if let updated=liveDate(row?.str("updated_at")){Text("Последнее обновление: "+updated.formatted(date:.omitted,time:.standard)).font(.caption)}
                        if let expiry=liveDate(row?.str("expires_at")),active{Text("До "+expiry.formatted(date:.omitted,time:.shortened)).font(.caption)}
                        if points.count>1{ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(points){p in Button(p.name){selected=p.id;recenter+=1;route=nil}.padding(8).lumoGlass(Capsule())}}}}
                    }
                    if let origin=loc.coord,let t=target{Text(String(format:"По прямой: %.1f км",CLLocation(latitude:origin.latitude,longitude:origin.longitude).distance(from:CLLocation(latitude:t.latitude,longitude:t.longitude))/1000)).font(.caption)}
                    HStack{
                        Button{follow.toggle();recenter+=1}label:{Label(follow ? "Следим":"Следить",systemImage:"location.fill").padding(9).lumoGlass(Capsule(),interactive:true)}
                        Menu{Button("Пешком"){routeMode = .walking;routeConfirm=true};Button("На машине"){routeMode = .automobile;routeConfirm=true}}label:{Label("Маршрут",systemImage:"point.topleft.down.to.point.bottomright.curvepath").padding(9).lumoGlass(Capsule(),interactive:true)}.disabled(target==nil || routeBusy)
                    }.buttonStyle(BouncyButtonStyle(drop:true))
                    if routeBusy{ProgressView()}
                    if let route{Text(String(format:"%.1f км • %d мин",route.distance/1000,Int(ceil(route.expectedTravelTime/60)))).font(.headline);ForEach(Array(route.steps.filter{!$0.instructions.isEmpty}.prefix(5).enumerated()),id:\.offset){_,s in Text(s.instructions).font(.caption)};Button("Убрать маршрут"){self.route=nil}.font(.caption)}
                    if !routeError.isEmpty{Text(routeError).font(.caption).foregroundColor(.red)}
                    if mine,active,let id=liveId{Button("Остановить трансляцию",role:.destructive){Task{await LumoLiveLocation.shared.stop(id);await refresh()}}}
                }.padding(14).lumoGlass(RoundedRectangle(cornerRadius:24))
            }.padding(12)
        }
        .task{if let point{points=[LiveLocationPoint(id:"static",name:title,coordinate:point,updated:nil)]}else{while !Task.isCancelled{await refresh();try? await Task.sleep(nanoseconds:5_000_000_000)}}}
        .confirmationDialog("Маршрут рассчитывает Apple Maps внутри Lumo",isPresented:$routeConfirm,titleVisibility:.visible){Button("Построить маршрут"){loc.start();Task{await buildRoute()}};Button("Отмена",role:.cancel){}}
    }
    private func refresh() async {
        guard let id=liveId,let chat else{return}
        do{
            row=try await API.shared.rpc("lm_live_location_read",["p_id":id,"p_chat":chat]) as? JSON
            active=row?["active"] as? Bool == true;failed=row==nil
            guard active else{points=[];route=nil;return}
            let rows=(try? await API.shared.rpc("lm_live_location_group",["p_chat":chat]) as? [JSON]) ?? (row.map{[$0]} ?? [])
            points=rows.compactMap{j in
                guard let id=j.str("id"),let owner=j.str("owner"),let la=(j["lat"] as? NSNumber)?.doubleValue,let lo=(j["lng"] as? NSNumber)?.doubleValue,CLLocationCoordinate2DIsValid(.init(latitude:la,longitude:lo)) else{return nil}
                return LiveLocationPoint(id:id,name:AppModel.shared.displayName(owner),coordinate:.init(latitude:la,longitude:lo),updated:liveDate(j.str("updated_at")))
            }
        }catch{failed=true;active=false;points=[];route=nil}
    }
    private func buildRoute() async{
        guard let t=target else{return};routeBusy=true;routeError="";defer{routeBusy=false}
        for _ in 0..<40{if loc.coord != nil{break};try? await Task.sleep(nanoseconds:250_000_000)}
        guard let origin=loc.coord else{routeError="Не удалось определить ваше местоположение";return}
        let req=MKDirections.Request();req.source=MKMapItem(placemark:MKPlacemark(coordinate:origin));req.destination=MKMapItem(placemark:MKPlacemark(coordinate:t));req.transportType=routeMode
        do{let result=try await MKDirections(request:req).calculate();route=result.routes.first;if route==nil{routeError="Маршрут не найден"}}
        catch{routeError="Сервис маршрутов недоступен"}
    }
}
private struct LumoMapSurface:UIViewRepresentable{
    let points:[LiveLocationPoint];let route:MKRoute?;let follow:Bool;let center:CLLocationCoordinate2D?;let recenter:Int;let satellite:Bool
    func makeCoordinator()->Coordinator{Coordinator()}
    func makeUIView(context:Context)->MKMapView{let m=MKMapView();m.delegate=context.coordinator;m.showsCompass=true;m.pointOfInterestFilter = .includingAll;return m}
    func updateUIView(_ m:MKMapView,context:Context){
        let c=context.coordinator
        m.mapType=satellite ? .hybrid:.standard
        let ids=Set(points.map(\.id))
        for id in Array(c.annotations.keys) where !ids.contains(id){if let a=c.annotations.removeValue(forKey:id){m.removeAnnotation(a)}}
        for p in points {if let a=c.annotations[p.id]{UIView.animate(withDuration:0.35){a.coordinate=p.coordinate};a.title=p.name}else{let a=MKPointAnnotation();a.coordinate=p.coordinate;a.title=p.name;c.annotations[p.id]=a;m.addAnnotation(a)}}
        if c.lastRoute !== route {m.removeOverlays(m.overlays);c.lastRoute=route;if let route{m.addOverlay(route.polyline);m.setVisibleMapRect(route.polyline.boundingMapRect,edgePadding:UIEdgeInsets(top:80,left:45,bottom:220,right:45),animated:true)}}
        if let center,route==nil,(!c.initial || c.recenter != recenter || (follow && c.lastCenter.map{CLLocation(latitude:$0.latitude,longitude:$0.longitude).distance(from:CLLocation(latitude:center.latitude,longitude:center.longitude))>10}==true)){m.setRegion(MKCoordinateRegion(center:center,latitudinalMeters:700,longitudinalMeters:700),animated:c.initial);c.initial=true;c.recenter=recenter;c.lastCenter=center}
    }
    final class Coordinator:NSObject,MKMapViewDelegate{
        var annotations:[String:MKPointAnnotation]=[:];var initial=false;var recenter=0;var lastCenter:CLLocationCoordinate2D?;var lastRoute:MKRoute?
        func mapView(_ mapView:MKMapView,rendererFor overlay:MKOverlay)->MKOverlayRenderer{if let line=overlay as? MKPolyline{let r=MKPolylineRenderer(polyline:line);r.strokeColor=UIColor(Theme.a1);r.lineWidth=5;return r};return MKOverlayRenderer(overlay:overlay)}
        func mapView(_ mapView:MKMapView,viewFor annotation:MKAnnotation)->MKAnnotationView?{let v=MKMarkerAnnotationView(annotation:annotation,reuseIdentifier:"live");v.markerTintColor=UIColor(Theme.a1);v.glyphImage=UIImage(systemName:"location.fill");v.canShowCallout=true;return v}
    }
}
