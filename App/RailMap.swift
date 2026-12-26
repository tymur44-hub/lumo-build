import SwiftUI
import MapKit

final class StationMark:MKPointAnnotation {
    var station:Station?
}
final class Car:MKPointAnnotation {
    var angle=0.0
    var index=0
}
struct RailMap:UIViewRepresentable {
    @ObservedObject var e:Engine
    @AppStorage("style") var style=0
    @AppStorage("tracks") var tracks=true
    @AppStorage("marks") var marks=true
    @AppStorage("cars") var cars=3
    @AppStorage("autozoom") var autozoom=true
    @AppStorage("infrastructure") var infrastructure=false
    @Environment(\.accessibilityReduceMotion) var reduce
    func makeCoordinator()->Driver {Driver(e)}
    func makeUIView(context:Context)->MKMapView {
        let map=MKMapView()
        map.setRegion(MKCoordinateRegion(center:.init(latitude:55.777,longitude:37.655),latitudinalMeters:7000,longitudinalMeters:7000),animated:false)
        map.delegate=context.coordinator
        map.showsCompass=false
        map.showsScale=true
        map.layoutMargins=UIEdgeInsets(top:80,left:12,bottom:175,right:12)
        let compass=MKCompassButton(mapView:map)
        compass.compassVisibility = .adaptive
        compass.translatesAutoresizingMaskIntoConstraints=false
        map.addSubview(compass)
        NSLayoutConstraint.activate([compass.topAnchor.constraint(equalTo:map.safeAreaLayoutGuide.topAnchor,constant:72),compass.trailingAnchor.constraint(equalTo:map.trailingAnchor,constant:-20)])
        return map
    }
    func updateUIView(_ map:MKMapView,context:Context){
        let d=context.coordinator
        let config=[style,tracks ? 1:0,marks ? 1:0,e.stations.count,infrastructure ? 1:0]
        if d.config != config {
            d.config=config
            if style==0 {map.preferredConfiguration=MKStandardMapConfiguration(elevationStyle:.realistic,emphasisStyle:.muted)}
            else if style==1 {map.preferredConfiguration=MKImageryMapConfiguration(elevationStyle:.realistic)}
            else {map.preferredConfiguration=MKHybridMapConfiguration(elevationStyle:.realistic)}
            d.refresh(map)
        }
        let changed=d.command != e.camera
        let moved=d.last != e.last || d.latitude != e.position?.lat
        d.latitude=e.position?.lat
        d.command=e.camera;d.last=e.last
        if d.routeTitle != e.route?.title {
            d.routeTitle=e.route?.title
            if let old=d.line {map.removeOverlay(old)}
            if let old=d.past {map.removeOverlay(old)}
            d.past=nil;d.line=nil;d.previousIndex = -1
            if let r=e.route {
                let pts=r.line.map{$0.coord}
                let path=MKPolyline(coordinates:pts,count:pts.count)
                path.title="route";d.line=path;map.addOverlay(path,level:.aboveLabels)
            }
        }
        if let r=e.route,e.active,e.m>0 {
            let i=r.index(e.m)
            if d.previousIndex != i {
                d.previousIndex=i
                if let old=d.past {map.removeOverlay(old)}
                let pts=r.line.prefix(i+1).map{$0.coord}+[r.at(e.m).coord]
                let path=MKPolyline(coordinates:pts,count:pts.count)
                path.title="past";d.past=path;map.addOverlay(path,level:.aboveLabels)
            }
        }
        let visible=e.position != nil && (e.active || e.raw != nil)
        let count=visible ? (e.active && e.matched != nil ? cars+1:1):0
        while d.train.count>count {map.removeAnnotation(d.train.removeLast())}
        if let p=e.position {
            for i in 0..<count {
                let offset=max(0,e.m-Double(i)*25)
                let coord=(i==0 ? p:(e.route?.at(offset) ?? p)).coord
                if i>=d.train.count {
                    let car=Car();car.index=i;car.coordinate=coord;d.train.append(car);map.addAnnotation(car)
                }
                let car=d.train[i]
                car.angle=e.route?.heading(offset) ?? e.bearing
                if moved || changed {
                    UIView.animate(withDuration:reduce ? 0:0.45,delay:0,options:[.beginFromCurrentState,.curveLinear]){car.coordinate=coord}
                }
            }
        }
        if changed && e.overview,let path=d.line {
            map.setVisibleMapRect(path.boundingMapRect,edgePadding:.init(top:160,left:45,bottom:255,right:72),animated:!reduce)
        }else if changed || (e.follow && moved) {
            let cam=map.camera.copy() as! MKMapCamera
            let guided=e.follow && e.active
            let distance:Double
            if guided {
                let base=autozoom ? max(420,min(10000,(e.speed ?? 0)*95)):1200
                distance=base*e.zoom
            } else {distance=e.follow ? 1400*e.zoom:cam.centerCoordinateDistance*e.zoom/d.zoom}
            d.zoom=e.zoom
            if e.follow,let p=e.position {
                cam.centerCoordinate=p.coord
                if guided,let r=e.route,e.matched != nil {
                    cam.centerCoordinate=r.at(e.m+distance*0.13).coord
                    cam.heading=e.bearing
                }
            }
            cam.centerCoordinateDistance=max(100,min(15000000,distance))
            cam.pitch=e.pitch ? 52:0
            map.setCamera(cam,animated:!reduce)
        }
        d.rotate(map)
    }
    final class Driver:NSObject,MKMapViewDelegate {
        let e:Engine
        var latitude:Double?
        var command=0,zoom=1.0,config=[Int](),previousIndex = -1
        var line:MKPolyline?,past:MKPolyline?,routeTitle:String?,last:Date?
        var marks=[StationMark](),rails=[MKMultiPolyline](),train=[Car]()
        var bounds=MKMapRect.null,span=0.0
        init(_ engine:Engine){e=engine}
        func mapView(_ map:MKMapView,regionWillChangeAnimated animated:Bool){
            let views:[UIView] = map.subviews + [map]
            let recognizers:[UIGestureRecognizer] = views.flatMap { $0.gestureRecognizers ?? [] }
            if recognizers.contains(where: { $0.state == .began || $0.state == .changed }) {
                DispatchQueue.main.async{self.e.follow=false;self.e.overview=false}
            }
        }
        func mapViewDidChangeVisibleRegion(_ map:MKMapView){rotate(map)}
        func rotate(_ map:MKMapView){
            for c in train {
                guard let v=map.view(for:c) else {continue}
                let hidden=c.index>0 && (map.camera.centerCoordinateDistance>1300 || e.m<Double(c.index)*25)
                v.isHidden=hidden
                v.transform=CGAffineTransform(rotationAngle:(c.angle-map.camera.heading) * .pi/180)
            }
        }
        func mapView(_ map:MKMapView,regionDidChangeAnimated animated:Bool){
            let ratio=map.region.span.latitudeDelta/max(span,0.000001)
            if !bounds.contains(map.visibleMapRect) || ratio<0.5 || ratio>2 {refresh(map)}
        }
        func refresh(_ map:MKMapView){
            guard config.count==5 else{return}
            let rect=map.visibleMapRect
            bounds=rect.insetBy(dx:-rect.width*0.55,dy:-rect.height*0.55)
            span=map.region.span.latitudeDelta
            map.removeAnnotations(marks);marks=[]
            map.removeOverlays(rails);rails=[]
            guard !e.stations.isEmpty else{return}
            if config[2]==1 {
                for st in e.stations where (span<0.6 || st.major) && bounds.contains(MKMapPoint(st.point.coord)) {
                    let mark=StationMark()
                    mark.station=st;mark.coordinate=st.point.coord;mark.title=st.display
                    marks.append(mark)
                    if marks.count>=350 {break}
                }
                map.addAnnotations(marks)
            }
            guard config[1]==1,span<0.55, map.region.span.longitudeDelta<2 else{return}
            let a=MKMapPoint(x:bounds.minX,y:bounds.maxY).coordinate
            let b=MKMapPoint(x:bounds.maxX,y:bounds.minY).coordinate
            var buffer=[Segment](repeating:Segment(),count:26000)
            let n=railBox(Point(lat:a.latitude,lon:a.longitude),Point(lat:b.latitude,lon:b.longitude),&buffer,26000)
            var groups=[Int:[MKPolyline]]()
            for item in buffer.prefix(Int(n)){
                let pts=[item.a.coord,item.b.coord]
                let flag=config[4]==1 ? Int(item.flags):0
                groups[flag,default:[]].append(MKPolyline(coordinates:pts,count:2))
            }
            for (key,lines) in groups {
                let overlay=MKMultiPolyline(lines)
                overlay.title=String(key);rails.append(overlay)
            }
            map.addOverlays(rails,level:.aboveRoads)
        }
        func mapView(_ map:MKMapView,rendererFor overlay:MKOverlay)->MKOverlayRenderer {
            if let p=overlay as? MKPolyline {
                let r=MKPolylineRenderer(polyline:p)
                r.strokeColor=p.title=="route" ? UIColor(red:0.086,green:0.467,blue:1,alpha:1):.systemGray
                r.lineWidth=7;r.lineJoin = .round;r.lineCap = .round;return r
            }
            if let p=overlay as? MKMultiPolyline {
                let r=MKMultiPolylineRenderer(multiPolyline:p)
                let flags=Int(p.title ?? "") ?? 0
                r.strokeColor=flags&1 != 0 ? .systemOrange:(flags&2 != 0 ? .systemPurple:(flags&4 != 0 ? .systemTeal:.secondaryLabel))
                r.lineWidth=span<0.012 ? 4:2
                if flags&2 != 0 {r.lineDashPattern=[4,3]}
                return r
            }
            return MKOverlayRenderer(overlay:overlay)
        }
        func mapView(_ map:MKMapView,viewFor annotation:MKAnnotation)->MKAnnotationView? {
            if let c=annotation as? Car {
                let v=MKAnnotationView(annotation:c,reuseIdentifier:nil)
                let first=c.index==0
                v.frame=CGRect(x:0,y:0,width:first ? 22:12,height:first ? 36:24)
                v.backgroundColor=first ? .systemRed:.white
                v.layer.cornerRadius=first ? 10:4;v.layer.borderWidth=2;v.layer.borderColor=UIColor.white.cgColor
                v.layer.shadowOpacity=0.3;v.layer.shadowRadius=5;v.layer.shadowOffset=CGSize(width:0,height:3)
                let icon=UIImageView(image:UIImage(systemName:first ? "location.north.fill":"rectangle.portrait.fill"))
                icon.tintColor=first ? .white:.darkGray;icon.frame=v.bounds.insetBy(dx:3,dy:5)
                v.addSubview(icon);v.displayPriority = .required;v.zPriority = .max;return v
            }
            if annotation is StationMark {
                let v=MKMarkerAnnotationView(annotation:annotation,reuseIdentifier:nil)
                v.markerTintColor = .systemRed;v.glyphImage=UIImage(systemName:"tram.fill")
                v.clusteringIdentifier="stations";v.displayPriority = .defaultLow;return v
            }
            return nil
        }
        func mapView(_ map:MKMapView,didSelect view:MKAnnotationView){
            if let mark=view.annotation as? StationMark {
                e.selected=mark.station;e.panel = .station;map.deselectAnnotation(mark,animated:false)
            }else if let cluster=view.annotation as? MKClusterAnnotation {map.showAnnotations(cluster.memberAnnotations,animated:true)}
        }
    }
}
