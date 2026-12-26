import SwiftUI
import MapKit
import CoreLocation
import SceneKit
import simd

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
    var threeD:Bool=false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeCoordinator()->Coordinator{Coordinator(self)}
    func makeUIView(context:Context)->MKMapView {
        let map=MKMapView();map.delegate=context.coordinator;map.showsCompass=true;map.showsScale=true;map.isPitchEnabled=true
        let config=MKStandardMapConfiguration(elevationStyle:.realistic)
        config.pointOfInterestFilter = .excludingAll
        map.preferredConfiguration=config
        map.setRegion(MKCoordinateRegion(center:center.coordinate,latitudinalMeters:2400,longitudinalMeters:2400),animated:false)
        let tap=UITapGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.tapped(_:)));tap.delegate=context.coordinator;tap.cancelsTouchesInView=false;map.addGestureRecognizer(tap)
        return map
    }
    func updateUIView(_ map:MKMapView,context:Context){
        let c=context.coordinator;c.parent=self
        let live=Set(pins.map{$0.id})
        for key in Array(c.markers.keys) where !live.contains(key){if let a=c.markers.removeValue(forKey:key){map.removeAnnotation(a)}}
        for p in pins{
            if let a=c.markers[p.id]{
                if Point(a.coordinate).distance(p.point)>1{
                    UIView.animate(withDuration:reduceMotion ? 0:0.85,delay:0,options:[.beginFromCurrentState,.allowUserInteraction,.curveEaseInOut],animations:{a.coordinate=p.point.coordinate},completion:nil)
                }
                a.title=p.title
            }
            else{let a=VeloAnnotation(p);c.markers[p.id]=a;map.addAnnotation(a)}
        }
        let changedRoute=c.lastRoute != route
        if changedRoute{if let overlay=c.line{map.removeOverlay(overlay)};c.lastRoute=route
            if route.count>1{let coords=route.map{$0.coordinate};let line=MKPolyline(coordinates:coords,count:coords.count);c.line=line;map.addOverlay(line)}else{c.line=nil}}
        if c.lastFocus != focusKey{
            c.lastFocus=focusKey
            if let line=c.line,route.count>1{map.setVisibleMapRect(line.boundingMapRect,edgePadding:UIEdgeInsets(top:80,left:45,bottom:100,right:45),animated:!reduceMotion)}
            else if pins.count>1{map.showAnnotations(Array(c.markers.values),animated:!reduceMotion)}
            else{map.setRegion(MKCoordinateRegion(center:center.coordinate,latitudinalMeters:2100,longitudinalMeters:2100),animated:!reduceMotion)}
        }
        if c.lastThreeD != threeD{
            c.lastThreeD=threeD
            let camera=map.camera.copy() as! MKMapCamera
            camera.pitch=threeD ? 48:0
            map.setCamera(camera,animated:!reduceMotion)
        }
        if follow,let p=pins.first(where:{$0.id=="courier" || $0.id=="me"}),c.lastFollow.map({$0.distance(p.point)>3}) ?? true{
            c.lastFollow=p.point;map.setCenter(p.point.coordinate,animated:!reduceMotion)
        }else if !follow{c.lastFollow=nil}
    }
    final class Coordinator:NSObject,MKMapViewDelegate,UIGestureRecognizerDelegate {
        var parent:VeloMap;var markers:[String:VeloAnnotation]=[:];var lastRoute:[Point]=[];var line:MKPolyline?;var lastFocus:String?;var lastFollow:Point?;var lastThreeD=false
        init(_ p:VeloMap){parent=p}
        @objc func tapped(_ g:UITapGestureRecognizer){guard let map=g.view as? MKMapView,let pick=parent.pick,g.state == .ended else{return};let p=map.convert(g.location(in:map),toCoordinateFrom:map);pick(Point(p))}
        func gestureRecognizer(_ gestureRecognizer:UIGestureRecognizer,shouldRecognizeSimultaneouslyWith otherGestureRecognizer:UIGestureRecognizer)->Bool{true}
        func mapView(_ mapView:MKMapView,viewFor annotation:MKAnnotation)->MKAnnotationView?{
            guard let a=annotation as? VeloAnnotation else{return nil}
            let reuse="velo-pin",v=(mapView.dequeueReusableAnnotationView(withIdentifier:reuse) as? MKMarkerAnnotationView) ?? MKMarkerAnnotationView(annotation:a,reuseIdentifier:reuse)
            v.annotation=a;v.canShowCallout=true;v.markerTintColor=a.orange ? UIColor(red:1,green:0.325,blue:0.11,alpha:1):UIColor(red:0.14,green:0.17,blue:0.15,alpha:1);v.glyphImage=UIImage(systemName:a.symbol);v.titleVisibility = .adaptive;v.displayPriority = .required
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

// Lightweight original courier model for the expanded tracking sheet.
// Geometry is constructed locally; no downloaded model or background rendering.
struct CourierModelPreview:UIViewRepresentable {
    let vehicle:String
    final class Coordinator {var vehicle=""}
    func makeCoordinator()->Coordinator{Coordinator()}
    func makeUIView(context:Context)->SCNView{
        let view=SCNView()
        view.backgroundColor = .clear
        view.autoenablesDefaultLighting=true
        view.allowsCameraControl=true
        view.rendersContinuously=false
        view.antialiasingMode = .multisampling2X
        configure(view)
        context.coordinator.vehicle=vehicle
        return view
    }
    func updateUIView(_ view:SCNView,context:Context){
        if context.coordinator.vehicle != vehicle{configure(view);context.coordinator.vehicle=vehicle}
    }
    private func configure(_ view:SCNView){
        let scene=SCNScene()
        scene.background.contents=UIColor.clear
        let model=SCNNode();scene.rootNode.addChildNode(model)
        let orange=UIColor(red:1,green:0.325,blue:0.11,alpha:1)
        let graphite=UIColor(red:0.17,green:0.20,blue:0.21,alpha:1)
        let silver=UIColor(red:0.65,green:0.68,blue:0.70,alpha:1)
        func add(_ geometry:SCNGeometry,_ color:UIColor,_ x:Float,_ y:Float,_ z:Float=0)->SCNNode{
            geometry.firstMaterial?.diffuse.contents=color
            let node=SCNNode(geometry:geometry);node.position=SCNVector3(x,y,z);model.addChildNode(node);return node
        }
        func rod(_ a:SIMD3<Float>,_ b:SIMD3<Float>,_ radius:CGFloat,_ color:UIColor){
            let delta=b-a,length=simd_length(delta)
            guard length>0.001 else{return}
            let midpoint=(a+b)/2
            let node=add(SCNCylinder(radius:radius,height:CGFloat(length)),color,midpoint.x,midpoint.y,midpoint.z)
            node.simdOrientation=simd_quatf(from:SIMD3<Float>(0,1,0),to:simd_normalize(delta))
        }
        func wheel(_ x:Float,_ y:Float,_ radius:CGFloat){
            let wheel=add(SCNTorus(ringRadius:radius,pipeRadius:0.045),graphite,x,y)
            wheel.eulerAngles.x=Float.pi/2
            let hub=add(SCNCylinder(radius:0.07,height:0.10),silver,x,y)
            hub.eulerAngles.x=Float.pi/2
            for i in 0..<6{
                let angle=Float(i)*Float.pi/3
                rod(SIMD3<Float>(x,y,0),SIMD3<Float>(x+Float(radius)*cos(angle),y+Float(radius)*sin(angle),0),0.012,silver)
            }
        }
        let bike=vehicle=="bike",scooter=vehicle=="scooter"
        if bike{
            wheel(-0.74,0.42,0.36);wheel(0.74,0.42,0.36)
            rod(SIMD3<Float>(-0.74,0.42,0),SIMD3<Float>(-0.30,1.02,0),0.048,orange)
            rod(SIMD3<Float>(-0.30,1.02,0),SIMD3<Float>(0.12,0.45,0),0.048,orange)
            rod(SIMD3<Float>(0.12,0.45,0),SIMD3<Float>(-0.74,0.42,0),0.048,orange)
            rod(SIMD3<Float>(0.12,0.45,0),SIMD3<Float>(0.54,0.98,0),0.048,orange)
            rod(SIMD3<Float>(-0.30,1.02,0),SIMD3<Float>(0.54,0.98,0),0.048,orange)
            rod(SIMD3<Float>(0.54,0.98,0),SIMD3<Float>(0.74,0.42,0),0.045,silver)
            _=add(SCNBox(width:0.28,height:0.08,length:0.18,chamferRadius:0.035),graphite,-0.30,1.05)
        }else if scooter{
            wheel(-0.56,0.22,0.16);wheel(0.66,0.22,0.16)
            _=add(SCNBox(width:1.04,height:0.09,length:0.25,chamferRadius:0.03),graphite,-0.04,0.26)
            rod(SIMD3<Float>(0.66,0.25,0),SIMD3<Float>(0.51,1.18,0),0.055,orange)
            rod(SIMD3<Float>(0.51,1.18,-0.21),SIMD3<Float>(0.51,1.18,0.21),0.035,graphite)
        }
        let hip:Float=bike ? 1.10:scooter ? 0.96:0.87
        let bodyX:Float=bike ? -0.22:0
        _=add(SCNCapsule(capRadius:0.16,height:0.54),orange,bodyX,hip+0.27)
        _=add(SCNSphere(radius:0.16),UIColor(red:0.78,green:0.57,blue:0.40,alpha:1),bodyX,hip+0.68)
        _=add(SCNSphere(radius:0.175),graphite,bodyX,hip+0.76)
        _=add(SCNBox(width:0.38,height:0.43,length:0.39,chamferRadius:0.07),orange,bodyX-0.25,hip+0.30)
        for z in [Float(-0.11),Float(0.11)]{
            let ankle=SIMD3<Float>(bike ? 0.12 : (scooter ? 0.02:0.05),bike ? 0.49:(scooter ? 0.30:0.10),z)
            let knee=SIMD3<Float>(bike ? 0.13:0.04,(hip+ankle.y)/2,z)
            rod(SIMD3<Float>(bodyX,hip,z),knee,0.065,graphite)
            rod(knee,ankle,0.06,graphite)
            let hand=SIMD3<Float>(bike || scooter ? 0.48:0.14,hip+(bike || scooter ? 0.18:0.03),z*1.6)
            rod(SIMD3<Float>(bodyX,hip+0.45,z*1.5),hand,0.055,orange)
        }
        let camera=SCNNode()
        camera.camera=SCNCamera();camera.camera?.usesOrthographicProjection=true
        camera.camera?.orthographicScale=2.65
        camera.position=SCNVector3(3.2,2.4,4.0)
        scene.rootNode.addChildNode(camera)
        camera.look(at:SCNVector3(0,0.88,0))
        view.scene=scene;view.pointOfView=camera
    }
}
