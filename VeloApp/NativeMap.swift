import SwiftUI
import MapKit
import CoreLocation

struct MapPin:Equatable,Identifiable { let id:String;let title:String;let point:Point;let symbol:String;var orange:Bool=true }
final class VeloAnnotation:NSObject,MKAnnotation {
    let identity:String;let symbol:String;let orange:Bool
    @objc dynamic var coordinate:CLLocationCoordinate2D
    var title:String?
    init(_ pin:MapPin){identity=pin.id;title=pin.title;coordinate=pin.point.coordinate;symbol=pin.symbol;orange=pin.orange}
}
struct VeloMap:UIViewRepresentable {
    let center:Point
    var pins:[MapPin]=[]
    var route:[Point]=[]
    var focusKey:String=""
    var pick:((Point)->Void)?=nil
    var follow:Bool=false
    func makeCoordinator()->Coordinator{Coordinator(self)}
    func makeUIView(context:Context)->MKMapView {
        let map=MKMapView();map.delegate=context.coordinator;map.showsCompass=true;map.showsScale=true;map.isPitchEnabled=true
        map.pointOfInterestFilter = .excludingAll
        map.setRegion(MKCoordinateRegion(center:center.coordinate,latitudinalMeters:2400,longitudinalMeters:2400),animated:false)
        let tap=UITapGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.tapped(_:)));tap.delegate=context.coordinator;tap.cancelsTouchesInView=false;map.addGestureRecognizer(tap)
        return map
    }
    func updateUIView(_ map:MKMapView,context:Context){
        let c=context.coordinator;c.parent=self
        let live=Set(pins.map{$0.id})
        for (key,a) in c.markers where !live.contains(key){map.removeAnnotation(a);c.markers.removeValue(forKey:key)}
        for p in pins{
            if let a=c.markers[p.id]{if Point(a.coordinate) != p.point{UIView.animate(withDuration:0.65){a.coordinate=p.point.coordinate}};a.title=p.title}
            else{let a=VeloAnnotation(p);c.markers[p.id]=a;map.addAnnotation(a)}
        }
        let changedRoute=c.lastRoute != route
        if changedRoute{if let overlay=c.line{map.removeOverlay(overlay)};c.lastRoute=route
            if route.count>1{let coords=route.map{$0.coordinate};let line=MKPolyline(coordinates:coords,count:coords.count);c.line=line;map.addOverlay(line)}else{c.line=nil}}
        if c.lastFocus != focusKey{
            c.lastFocus=focusKey
            if let line=c.line,route.count>1{map.setVisibleMapRect(line.boundingMapRect,edgePadding:UIEdgeInsets(top:80,left:45,bottom:100,right:45),animated:true)}
            else if pins.count>1{map.showAnnotations(Array(c.markers.values),animated:true)}
            else{map.setRegion(MKCoordinateRegion(center:center.coordinate,latitudinalMeters:2100,longitudinalMeters:2100),animated:true)}
        }
        if follow,let p=pins.first(where:{$0.id=="courier" || $0.id=="me"}),c.lastFollow != p.point{c.lastFollow=p.point;map.setCenter(p.point.coordinate,animated:true)}
    }
    final class Coordinator:NSObject,MKMapViewDelegate,UIGestureRecognizerDelegate {
        var parent:VeloMap;var markers:[String:VeloAnnotation]=[:];var lastRoute:[Point]=[];var line:MKPolyline?;var lastFocus:String?;var lastFollow:Point?
        init(_ p:VeloMap){parent=p}
        @objc func tapped(_ g:UITapGestureRecognizer){guard let map=g.view as? MKMapView,let pick=parent.pick,g.state == .ended else{return};let p=map.convert(g.location(in:map),toCoordinateFrom:map);pick(Point(p))}
        func gestureRecognizer(_ gestureRecognizer:UIGestureRecognizer,shouldRecognizeSimultaneouslyWith otherGestureRecognizer:UIGestureRecognizer)->Bool{true}
        func mapView(_ mapView:MKMapView,viewFor annotation:MKAnnotation)->MKAnnotationView?{
            guard let a=annotation as? VeloAnnotation else{return nil}
            let reuse="velo-pin",v=(mapView.dequeueReusableAnnotationView(withIdentifier:reuse) as? MKMarkerAnnotationView) ?? MKMarkerAnnotationView(annotation:a,reuseIdentifier:reuse)
            v.annotation=a;v.canShowCallout=true;v.markerTintColor=a.orange ? UIColor(red:1,green:0.325,blue:0.11,alpha:1):UIColor(red:0.14,green:0.17,blue:0.15,alpha:1);v.glyphImage=UIImage(systemName:a.symbol);v.titleVisibility = .adaptive;v.displayPriority=a.identity=="courier" ? .required:.defaultHigh
            return v
        }
        func mapView(_ mapView:MKMapView,rendererFor overlay:MKOverlay)->MKOverlayRenderer{
            if let p=overlay as? MKPolyline{let r=MKPolylineRenderer(polyline:p);r.strokeColor=UIColor(red:1,green:0.325,blue:0.11,alpha:0.96);r.lineWidth=5;r.lineCap = .round;r.lineJoin = .round;return r};return MKOverlayRenderer(overlay:overlay)
        }
    }
}
@MainActor final class CourierGPS:NSObject,ObservableObject,CLLocationManagerDelegate {
    private let manager=CLLocationManager()
    @Published var location:Point?
    @Published var status="GPS выключен"
    @Published var active=false
    @Published var heading:Double=0
    var onLocation:((CLLocation)->Void)?
    override init(){super.init();manager.delegate=self;manager.desiredAccuracy=kCLLocationAccuracyBest;manager.distanceFilter=5;manager.activityType = .otherNavigation;manager.pausesLocationUpdatesAutomatically=true}
    func start(){active=true;status="Получаем GPS…";switch manager.authorizationStatus{case .notDetermined:manager.requestWhenInUseAuthorization();case .authorizedWhenInUse,.authorizedAlways:manager.startUpdatingLocation();default:status="Разрешите GPS в настройках iPhone";active=false}}
    func stop(){manager.stopUpdatingLocation();active=false;location=nil;status="GPS выключен"}
    func locationManagerDidChangeAuthorization(_ manager:CLLocationManager){if active{if manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse{manager.startUpdatingLocation()}else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted{active=false;status="Нет разрешения на GPS"}}}
    func locationManager(_ manager:CLLocationManager,didUpdateLocations locations:[CLLocation]){guard active,let p=locations.last,p.horizontalAccuracy>=0,p.horizontalAccuracy<=200,abs(p.timestamp.timeIntervalSinceNow)<20 else{return};location=Point(p.coordinate);heading=max(0,p.course);status="GPS · точность \(Int(p.horizontalAccuracy)) м";onLocation?(p)}
    func locationManager(_ manager:CLLocationManager,didFailWithError error:Error){status="GPS недоступен: "+error.localizedDescription}
}
