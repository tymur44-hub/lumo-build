import SwiftUI
import MapKit
import CoreLocation
import SceneKit
import QuartzCore

struct RouteProgress {
    let along:Double
    let remaining:Double
    let total:Double
    let offset:Double
    let segment:Int
    let snapped:Point
    static func locate(_ p:Point,on path:[Point])->RouteProgress?{
        guard path.count>1,p.valid else{return nil}
        var total=0.0,best=Double.infinity,along=0.0,index=0,snapped=path[0]
        let k=111320*cos(p.lat*Double.pi/180)
        for i in 0..<(path.count-1){
            let a=path[i],b=path[i+1],dx=(b.lon-a.lon)*k,dy=(b.lat-a.lat)*111320
            let length=hypot(dx,dy)
            guard length>0.001 else{continue}
            let x=(p.lon-a.lon)*k,y=(p.lat-a.lat)*111320
            let t=max(0,min(1,(x*dx+y*dy)/(length*length)))
            let dist=hypot(x-dx*t,y-dy*t)
            if dist<best{best=dist;along=total+length*t;index=i;snapped=Point(a.lat+(b.lat-a.lat)*t,a.lon+(b.lon-a.lon)*t)}
            total+=length
        }
        guard best.isFinite,total>0 else{return nil}
        return RouteProgress(along:along,remaining:max(0,total-along),total:total,offset:best,segment:index,snapped:snapped)
    }
}
struct MapPin:Equatable,Identifiable {
    let id:String;let title:String;let point:Point;let symbol:String
    var orange:Bool=true
    var heading:Double?=nil
    var vehicle:String="bike"
    var moving:Bool=false
    var isModel:Bool{["restaurant","destination","courier","me"].contains(id)}
}
struct ServiceArea:Equatable {
    let id:String
    let polygon:[Point]
    let enabled:Bool?
    var selected:Bool=false
}
final class VeloAnnotation:NSObject,MKAnnotation {
    let identity:String
    var pin:MapPin
    @objc dynamic var coordinate:CLLocationCoordinate2D
    @objc dynamic var title:String?
    init(_ p:MapPin){identity=p.id;pin=p;title=p.title;coordinate=p.point.coordinate}
}
struct VeloMap:UIViewRepresentable {
    let center:Point
    var pins:[MapPin]=[]
    var route:[Point]=[]
    var focusKey:String=""
    var pick:((Point)->Void)?=nil
    var follow:Bool=false
    var threeD:Bool=false
    var progressPoint:Point?=nil
    var areas:[ServiceArea]=[]
    var bottomInset:CGFloat=0
    var followsHeading=false
    var navigationLookAhead:Double=0
    var singlePinMeters:Double=2100
    var areaFocus:String?=nil
    var onUserInteraction:(()->Void)?=nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeCoordinator()->Coordinator{Coordinator(self)}
    func makeUIView(context:Context)->MKMapView {
        let map=MKMapView();map.delegate=context.coordinator;map.showsCompass=false;map.showsScale=true;map.isPitchEnabled=true
        let config=MKStandardMapConfiguration(elevationStyle:.realistic)
        config.pointOfInterestFilter = .excludingAll
        map.preferredConfiguration=config
        context.coordinator.configureBaseMap(map,center:center)
        map.setRegion(MKCoordinateRegion(center:center.coordinate,latitudinalMeters:2400,longitudinalMeters:2400),animated:false)
        let tap=UITapGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.tapped(_:)));tap.delegate=context.coordinator;tap.cancelsTouchesInView=false;map.addGestureRecognizer(tap)
        let pan=UIPanGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.manuallyMoved(_:)))
        pan.delegate=context.coordinator;pan.cancelsTouchesInView=false;map.addGestureRecognizer(pan)
        return map
    }
    static func dismantleUIView(_ uiView:MKMapView,coordinator:Coordinator){coordinator.stopAnimations();uiView.delegate=nil}
    func updateUIView(_ map:MKMapView,context:Context){
        let c=context.coordinator;c.parent=self;c.map=map;c.configureBaseMap(map,center:center)
        let live=Set(pins.map{$0.id})
        for key in Array(c.markers.keys) where !live.contains(key){
            c.tweens.removeValue(forKey:key)
            if let a=c.markers.removeValue(forKey:key){map.removeAnnotation(a)}
        }
        for p in pins{
            if let a=c.markers[p.id]{
                let old=a.pin
                if old.point != p.point{c.move(a,to:p.point,animated:!reduceMotion && (p.id=="courier" || p.id=="me"))}
                if old != p{a.pin=p;a.title=p.title;c.updateModel(a)}
            }else{
                let a=VeloAnnotation(p);c.markers[p.id]=a;map.addAnnotation(a)
            }
        }
        c.updateOverlays()
        if c.lastFocus != focusKey{
            c.lastFocus=focusKey;c.lastFollow=nil;c.lastFollowHeading=nil;if !follow || !followsHeading{c.fit()}
        }
        if c.lastThreeD != threeD{
            c.lastThreeD=threeD
            let camera=map.camera.copy() as! MKMapCamera
            camera.pitch=threeD ? 48:0
            map.setCamera(camera,animated:!reduceMotion)
            for a in c.markers.values{c.updateModel(a)}
        }
        if follow,let p=pins.first(where:{$0.id=="courier" || $0.id=="me"}){
            let changedHeading:Bool
            if followsHeading,let heading=p.heading,let old=c.lastFollowHeading{
                let delta=abs((heading-old).truncatingRemainder(dividingBy:360));changedHeading=min(delta,360-delta)>=8
            }else{changedHeading=followsHeading && p.heading != nil && c.lastFollowHeading==nil}
            let first=c.lastFollow==nil
            guard first || (c.lastFollow.map{$0.distance(p.point)>4} ?? true) || changedHeading else{return}
            c.lastFollow=p.point;c.lastFollowHeading=p.heading
            if followsHeading{
                let camera=map.camera.copy() as! MKMapCamera
                let heading=p.heading ?? camera.heading
                var center=p.point.coordinate
                // Anchor the courier a little below center and reveal the road ahead.
                if navigationLookAhead>0,heading.isFinite{
                    let radians=heading*Double.pi/180,lonScale=max(0.1,abs(cos(p.point.lat*Double.pi/180)))
                    let lat=p.point.lat+cos(radians)*navigationLookAhead/111320
                    let lon=p.point.lon+sin(radians)*navigationLookAhead/(111320*lonScale)
                    if abs(lat)<=90,abs(lon)<=180{center=CLLocationCoordinate2D(latitude:lat,longitude:lon)}
                }
                camera.centerCoordinate=center;camera.heading=heading;camera.pitch=threeD ? 48:0
                if first{camera.centerCoordinateDistance=navigationLookAhead>0 ? 470:520}
                map.setCamera(camera,animated:!reduceMotion)
            }else{
                // Keep the courier in the visible area above a tracking sheet rather than under it.
                var center=p.point.coordinate
                if bottomInset>0,map.bounds.height>100{
                    let delta=min(bottomInset,map.bounds.height*0.55)/2
                    let below=map.convert(CGPoint(x:map.bounds.midX,y:map.bounds.midY+delta),toCoordinateFrom:map)
                    let middle=map.convert(CGPoint(x:map.bounds.midX,y:map.bounds.midY),toCoordinateFrom:map)
                    let lat=center.latitude+below.latitude-middle.latitude,lon=center.longitude+below.longitude-middle.longitude
                    if lat.isFinite,lon.isFinite,abs(lat)<=90,abs(lon)<=180{center=CLLocationCoordinate2D(latitude:lat,longitude:lon)}
                }
                map.setCenter(center,animated:!reduceMotion)
            }
        }else if !follow{c.lastFollow=nil;c.lastFollowHeading=nil}
    }
    final class Coordinator:NSObject,MKMapViewDelegate,UIGestureRecognizerDelegate {
        struct Tween{let from:Point;let to:Point;let started:CFTimeInterval;let duration:Double}
        var parent:VeloMap;weak var map:MKMapView?
        private var mapCity:String?
        private var pendingCity:String?
        private var healthTask:Task<Void,Never>?
        private var lastHealthAttempt=Date.distantPast
        private var veloTile:MKTileOverlay?
        private var attribution:UIButton?
        private var attributionBottom:NSLayoutConstraint?
        func configureBaseMap(_ map:MKMapView,center:Point,force:Bool=false){
            guard let base=VeloMapsConfig.base,let city=VeloMapsConfig.city(center)else{
                healthTask?.cancel();healthTask=nil;pendingCity=nil;mapCity=nil
                if let old=veloTile{map.removeOverlay(old);veloTile=nil}
                attribution?.isHidden=true;return
            }
            attribution?.isHidden=false
            if attribution==nil{
                let b=UIButton(type:.system)
                b.setTitle("Подключаем карты Velo",for:.normal)
                b.titleLabel?.font = .systemFont(ofSize:10,weight:.medium)
                b.setTitleColor(.label,for:.normal);b.backgroundColor=UIColor.systemBackground.withAlphaComponent(0.90)
                b.layer.cornerRadius=7;b.contentEdgeInsets=UIEdgeInsets(top:3,left:6,bottom:3,right:6)
                b.addTarget(self,action:#selector(openAttribution),for:.touchUpInside)
                b.translatesAutoresizingMaskIntoConstraints=false;map.addSubview(b)
                let bottom=b.bottomAnchor.constraint(equalTo:map.safeAreaLayoutGuide.bottomAnchor,constant:-max(12,parent.bottomInset+12))
                attributionBottom=bottom
                NSLayoutConstraint.activate([b.leadingAnchor.constraint(equalTo:map.safeAreaLayoutGuide.leadingAnchor,constant:8),bottom])
                attribution=b
            }
            attributionBottom?.constant = -max(12,parent.bottomInset+12)
            guard city != mapCity else{return}
            if pendingCity != city{
                healthTask?.cancel();healthTask=nil;pendingCity=city;lastHealthAttempt=Date.distantPast
                if let old=veloTile{map.removeOverlay(old);veloTile=nil;mapCity=nil}
            }
            guard healthTask==nil,force || Date().timeIntervalSince(lastHealthAttempt)>15 else{return}
            lastHealthAttempt=Date()
            attribution?.setTitle("Подключаем карты Velo",for:.normal)
            // Serverless instances can wake up slowly. Keep the existing basemap visible
            // until the complete local graph is ready; never show an empty grey map.
            healthTask=Task { @MainActor [weak self,weak map] in
                while !Task.isCancelled{
                    let healthy=await VeloMapsConfig.ready()
                    guard let self=self,let map=map,!Task.isCancelled,self.pendingCity==city else{return}
                    if healthy{
                        let address=base.appendingPathComponent("v1/tiles/\(city)").absoluteString
                        let t=MKTileOverlay(urlTemplate:address+"/{z}/{x}/{y}.png")
                        t.minimumZ=9;t.maximumZ=20;t.canReplaceMapContent=false
                        self.veloTile=t;self.mapCity=city;map.insertOverlay(t,at:0,level:.aboveRoads)
                        self.attribution?.setTitle("Velo Maps · © OpenStreetMap",for:.normal)
                        self.healthTask=nil;return
                    }
                    self.attribution?.setTitle("Резервная карта · повторить",for:.normal)
                    // Automatically switch when the server becomes available.
                    do{try await Task.sleep(nanoseconds:30_000_000_000)}catch{return}
                }
            }
        }
        @objc func manuallyMoved(_ g:UIPanGestureRecognizer){if g.state == .began{parent.onUserInteraction?()}}
        @objc private func openAttribution(){
            if veloTile==nil,let map=map{healthTask?.cancel();healthTask=nil;configureBaseMap(map,center:parent.center,force:true);return}
            if let u=URL(string:"https://www.openstreetmap.org/copyright"){UIApplication.shared.open(u)}
        }
        var markers:[String:VeloAnnotation]=[:]
        var tweens:[String:Tween]=[:]
        private var displayLink:CADisplayLink?
        var lastRoute:[Point]=[];var line:MKPolyline?;var completedLine:MKPolyline?
        private var lastProgress:Point?
        private var lastAreas:[ServiceArea]=[]
        private var polygons:[MKPolygon]=[]
        var lastFocus:String?;var lastFollow:Point?;var lastFollowHeading:Double?;var lastThreeD:Bool?
        init(_ p:VeloMap){parent=p}
        func move(_ a:VeloAnnotation,to point:Point,animated:Bool){
            let from=Point(a.coordinate),distance=from.distance(point)
            guard distance>0.8 else{return}
            if !animated || distance>200{tweens.removeValue(forKey:a.identity);a.coordinate=point.coordinate;return}
            tweens[a.identity]=Tween(from:from,to:point,started:CACurrentMediaTime(),duration:1.55)
            if displayLink==nil{
                let l=CADisplayLink(target:self,selector:#selector(tick));l.preferredFramesPerSecond=30;l.add(to:.main,forMode:.common);displayLink=l
            }
        }
        @objc private func tick(){
            let now=CACurrentMediaTime()
            for id in Array(tweens.keys){
                guard let t=tweens[id],let a=markers[id]else{tweens.removeValue(forKey:id);continue}
                let f=max(0,min(1,(now-t.started)/t.duration));let u=f*f*(3-2*f)
                a.coordinate=Point(t.from.lat+(t.to.lat-t.from.lat)*u,t.from.lon+(t.to.lon-t.from.lon)*u).coordinate
                if f>=1{tweens.removeValue(forKey:id);updateModel(a)}
            }
            if tweens.isEmpty{displayLink?.invalidate();displayLink=nil}
        }
        func stopAnimations(){healthTask?.cancel();healthTask=nil;displayLink?.invalidate();displayLink=nil;tweens.removeAll()}
        func updateModel(_ a:VeloAnnotation){
            guard let map=map,let v=map.view(for:a) as? VeloModelAnnotationView else{return}
            v.configure(a.pin,threeD:parent.threeD,mapHeading:map.camera.heading,moving:a.pin.moving || tweens[a.identity] != nil,reduceMotion:parent.reduceMotion)
        }
        private func polyline(_ coords:[Point],title:String)->MKPolyline?{
            guard coords.count>1 else{return nil}
            let points=coords.map{$0.coordinate}
            let p=MKPolyline(coordinates:points,count:points.count);p.title=title;return p
        }
        func updateOverlays(){
            guard let map=map else{return}
            if parent.areas != lastAreas{
                map.removeOverlays(polygons);polygons=[];lastAreas=parent.areas
                for a in parent.areas where a.polygon.count>=3{
                    let coords=a.polygon.map{$0.coordinate};let poly=MKPolygon(coordinates:coords,count:coords.count)
                    let status=a.enabled==true ? "zone-open":a.enabled==false ? "zone-closed":"zone-unknown"
                    poly.title=status+(a.selected ? "-selected":"");polygons.append(poly);map.addOverlay(poly,level:.aboveRoads)
                }
            }
            let routeChanged=lastRoute != parent.route
            let progressChanged:Bool
            if let p=parent.progressPoint,let q=lastProgress{progressChanged=p.distance(q)>7}
            else{progressChanged=parent.progressPoint != lastProgress}
            guard routeChanged || progressChanged else{return}
            if let old=line{map.removeOverlay(old)}
            if let old=completedLine{map.removeOverlay(old)}
            lastRoute=parent.route;lastProgress=parent.progressPoint;line=nil;completedLine=nil
            var remaining=parent.route
            if let p=parent.progressPoint,let progress=RouteProgress.locate(p,on:parent.route),progress.offset<=70{
                let completed=Array(parent.route.prefix(progress.segment+1))+[progress.snapped]
                remaining=[progress.snapped]+Array(parent.route.dropFirst(progress.segment+1))
                if let path=polyline(completed,title:"traveled"){completedLine=path;map.addOverlay(path,level:.aboveRoads)}
            }
            if let path=polyline(remaining,title:"route"){line=path;map.addOverlay(path,level:.aboveRoads)}
        }
        func fit(){
            guard let map=map else{return}
            var rect=MKMapRect.null
            let zonePoints: [Point]
            if let focus=parent.areaFocus{zonePoints=parent.areas.filter{focus=="all" || $0.id==focus}.flatMap{$0.polygon}}else{zonePoints=[]}
            let points=zonePoints.isEmpty ? parent.route+parent.pins.filter({!$0.id.hasPrefix("road-")}).map({$0.point}):zonePoints
            for p in points where p.valid{
                let q=MKMapPoint(p.coordinate)
                rect=rect.union(MKMapRect(x:q.x-50,y:q.y-50,width:100,height:100))
            }
            if !rect.isNull,(!zonePoints.isEmpty || !parent.route.isEmpty || parent.pins.count>1){
                let h=map.bounds.height,w=map.bounds.width
                guard h>60,w>60 else{DispatchQueue.main.async{[weak self] in if let self=self,let m=self.map,m.bounds.height>60,m.bounds.width>60{self.fit()}};return}
                let top=min(zonePoints.isEmpty ? 112:145,h*0.23),side=min(54,w*0.16)
                let bottom=min(max(h*0.12,parent.bottomInset+22),h*0.55)
                map.setVisibleMapRect(rect,edgePadding:UIEdgeInsets(top:top,left:side,bottom:bottom,right:side),animated:!parent.reduceMotion)
                if parent.threeD{let cam=map.camera.copy() as! MKMapCamera;cam.pitch=48;map.setCamera(cam,animated:!parent.reduceMotion)}
            }else{map.setRegion(MKCoordinateRegion(center:parent.center.coordinate,latitudinalMeters:parent.singlePinMeters,longitudinalMeters:parent.singlePinMeters),animated:!parent.reduceMotion)}
        }
        @objc func tapped(_ g:UITapGestureRecognizer){guard let map=g.view as? MKMapView,let pick=parent.pick,g.state == .ended else{return};let p=map.convert(g.location(in:map),toCoordinateFrom:map);pick(Point(p))}
        func gestureRecognizer(_ gestureRecognizer:UIGestureRecognizer,shouldRecognizeSimultaneouslyWith otherGestureRecognizer:UIGestureRecognizer)->Bool{true}
        func mapView(_ mapView:MKMapView,regionDidChangeAnimated animated:Bool){for a in markers.values{updateModel(a)}}
        func mapView(_ mapView:MKMapView,viewFor annotation:MKAnnotation)->MKAnnotationView?{
            guard let a=annotation as? VeloAnnotation else{return nil}
            if a.pin.isModel{
                let reuse="velo-model",v=(mapView.dequeueReusableAnnotationView(withIdentifier:reuse) as? VeloModelAnnotationView) ?? VeloModelAnnotationView(annotation:a,reuseIdentifier:reuse)
                v.annotation=a;v.configure(a.pin,threeD:parent.threeD,mapHeading:mapView.camera.heading,moving:a.pin.moving,reduceMotion:parent.reduceMotion);return v
            }
            let reuse="velo-pin",v=(mapView.dequeueReusableAnnotationView(withIdentifier:reuse) as? MKMarkerAnnotationView) ?? MKMarkerAnnotationView(annotation:a,reuseIdentifier:reuse)
            v.annotation=a;v.canShowCallout=true;v.markerTintColor=a.pin.orange ? UIColor(red:1,green:0.325,blue:0.11,alpha:1):UIColor(red:0.14,green:0.17,blue:0.15,alpha:1);v.glyphImage=UIImage(systemName:a.pin.symbol);v.titleVisibility = .adaptive;v.displayPriority = a.pin.id.hasPrefix("road-") ? .defaultLow:.required
            return v
        }
        func mapView(_ mapView:MKMapView,rendererFor overlay:MKOverlay)->MKOverlayRenderer{
            if let tile=overlay as? MKTileOverlay{return MKTileOverlayRenderer(tileOverlay:tile)}
            if let p=overlay as? MKPolyline{
                let r=MKPolylineRenderer(polyline:p)
                r.strokeColor=UIColor(red:1,green:0.325,blue:0.11,alpha:p.title=="traveled" ? 0.30:0.98)
                r.lineWidth=p.title=="traveled" ? 6:7;r.lineCap = .round;r.lineJoin = .round;return r
            }
            if let p=overlay as? MKPolygon{
                let r=MKPolygonRenderer(polygon:p)
                let title=p.title ?? "",open=title.hasPrefix("zone-open"),unknown=title.hasPrefix("zone-unknown"),selected=title.hasSuffix("-selected")
                let color=open ? UIColor(red:1,green:0.325,blue:0.11,alpha:1):UIColor.systemGray
                r.fillColor=color.withAlphaComponent(unknown ? 0.045:selected ? 0.29:open ? 0.16:0.18)
                r.strokeColor=color.withAlphaComponent(selected ? 0.95:0.60);r.lineWidth=selected ? 3.5:2
                if unknown{r.lineDashPattern=[4,5]}else if !open{r.lineDashPattern=[9,5]}
                r.lineJoin = .round;return r
            }
            return MKOverlayRenderer(overlay:overlay)
        }
    }
}

// Common, compact map controls and drag sheet used by both app roles.
struct MapCircleButton:View {
    let icon:String
    let label:String
    var action:()->Void
    var body:some View{Button(action:action){Image(systemName:icon).font(.system(size:20,weight:.semibold)).foregroundStyle(.primary).frame(width:46,height:46).background(.regularMaterial,in:Circle()).shadow(color:.black.opacity(0.08),radius:7,y:3)}.buttonStyle(VeloPressStyle()).accessibilityLabel(label)}
}
struct MapModeSwitch:View {
    @Binding var threeD:Bool
    var body:some View{VStack(spacing:3){ForEach([true,false],id:\.self){value in Button{withAnimation(.easeInOut(duration:0.25)){threeD=value}}label:{Text(value ? "3D":"2D").font(.subheadline.bold()).frame(width:43,height:38).foregroundStyle(threeD==value ? Color.white:Color.primary).background(threeD==value ? accent:Color.clear,in:RoundedRectangle(cornerRadius:13))}.buttonStyle(VeloPressStyle()).accessibilityLabel(value ? "Объёмная карта":"Плоская карта")}}.padding(4).background(.regularMaterial,in:RoundedRectangle(cornerRadius:19))}
}
struct GPSBadge:View {
    let active:Bool;let title:String
    var body:some View{HStack(spacing:6){Circle().fill(active ? Color.green:Color.secondary).frame(width:9,height:9);Text(title).font(.caption.weight(.semibold)).lineLimit(1)}.padding(.horizontal,10).padding(.vertical,7).background(.regularMaterial,in:Capsule())}
}
struct DeliveryAction:View {
    let title:String;let icon:String
    var disabled=false
    var unread=0
    let action:()->Void
    var body:some View{Button(action:action){HStack(spacing:7){Image(systemName:icon);Text(title).lineLimit(1).minimumScaleFactor(0.78)}.font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity).padding(.vertical,14).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:17)).foregroundStyle(Color.primary).opacity(disabled ? 0.44:1).overlay(alignment:.topTrailing){if unread>0{Text(unread>99 ? "99+":"\(unread)").font(.caption2.bold()).foregroundStyle(.white).padding(5).background(accent,in:Capsule()).offset(x:2,y:-4).transition(.scale.combined(with:.opacity))}}.animation(.spring(response:0.3,dampingFraction:0.7),value:unread)}.buttonStyle(VeloPressStyle()).disabled(disabled)}
}
struct SheetMemoRow:View{
    let title:String;let icon:String
    var action:()->Void
    var body:some View{Button(action:action){HStack(spacing:13){Image(systemName:icon).font(.system(size:20,weight:.medium)).frame(width:24);Text(title).font(.subheadline.weight(.semibold));Spacer();Image(systemName:"chevron.right").font(.caption.weight(.bold)).foregroundStyle(.secondary)}.foregroundStyle(Color.primary).frame(minHeight:43,alignment:.leading)}.buttonStyle(VeloPressStyle())}
}
