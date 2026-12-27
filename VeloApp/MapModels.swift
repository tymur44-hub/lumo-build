import UIKit
import SceneKit
import MapKit
import simd

// Native, geographically anchored miniature objects; the base map remains MapKit.
final class VeloMiniature {
    let root=SCNNode()
    private(set) var wheels:[SCNNode]=[]
    private(set) var limbs:[SCNNode]=[]
    private(set) var entrance:SCNNode?
    private static let orange=UIColor(red:1,green:0.325,blue:0.11,alpha:1)
    private let ink=UIColor(red:0.15,green:0.19,blue:0.22,alpha:1)
    private let cream=UIColor(red:0.93,green:0.86,blue:0.74,alpha:1)
    private let roof=UIColor(red:0.42,green:0.49,blue:0.54,alpha:1)
    private let silver=UIColor(red:0.74,green:0.77,blue:0.78,alpha:1)
    private let glass=UIColor(red:0.30,green:0.49,blue:0.54,alpha:1)
    private let light=UIColor(red:1,green:0.79,blue:0.42,alpha:1)
    init(kind:String,vehicle:String){
        if kind=="courier" || kind=="me"{courier(vehicle:vehicle)}
        else{building(restaurant:kind=="restaurant")}
    }
    @discardableResult private func object(_ geometry:SCNGeometry,_ color:UIColor,_ x:Float,_ y:Float,_ z:Float=0,parent:SCNNode?=nil)->SCNNode{
        let material=SCNMaterial();material.diffuse.contents=color;material.roughness.contents=0.72;material.lightingModel = .physicallyBased
        geometry.firstMaterial=material
        let n=SCNNode(geometry:geometry);n.position=SCNVector3(x,y,z);(parent ?? root).addChildNode(n);return n
    }
    @discardableResult private func box(_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ x:Float,_ y:Float,_ z:Float,_ color:UIColor,round:CGFloat=0.025,parent:SCNNode?=nil)->SCNNode{
        object(SCNBox(width:w,height:h,length:d,chamferRadius:round),color,x,y,z,parent:parent)
    }
    private func rod(_ a:SIMD3<Float>,_ b:SIMD3<Float>,_ radius:CGFloat,_ color:UIColor,parent:SCNNode?=nil){
        let delta=b-a,length=simd_length(delta);guard length>0.001 else{return}
        let p=(a+b)/2
        let n=object(SCNCylinder(radius:radius,height:CGFloat(length)),color,p.x,p.y,p.z,parent:parent)
        n.simdOrientation=simd_quatf(from:SIMD3<Float>(0,1,0),to:simd_normalize(delta))
    }
    private func label(_ word:String,_ width:CGFloat,_ height:CGFloat,_ x:Float,_ y:Float,_ z:Float,parent:SCNNode?=nil){
        let renderer=UIGraphicsImageRenderer(size:CGSize(width:400,height:120))
        let image=renderer.image{ctx in
            ctx.cgContext.setFillColor(Self.orange.cgColor);ctx.cgContext.fill(CGRect(x:0,y:0,width:400,height:120))
            let style=NSMutableParagraphStyle();style.alignment = .center
            (word as NSString).draw(in:CGRect(x:8,y:22,width:384,height:80),withAttributes:[.font:UIFont.systemFont(ofSize:60,weight:.heavy),.foregroundColor:UIColor.white,.paragraphStyle:style])
        }
        let plane=SCNPlane(width:width,height:height)
        let material=SCNMaterial();material.diffuse.contents=image;material.lightingModel = .constant;material.isDoubleSided=true;plane.firstMaterial=material
        let node=SCNNode(geometry:plane);node.position=SCNVector3(x,y,z);(parent ?? root).addChildNode(node)
    }
    private func shadow(_ width:CGFloat,_ depth:CGFloat){
        let n=object(SCNCylinder(radius:0.5,height:0.012),UIColor.black.withAlphaComponent(0.20),0,0.008,0)
        n.scale=SCNVector3(Float(width),1,Float(depth))
        n.geometry?.firstMaterial?.lightingModel = .constant
    }
    private func building(restaurant:Bool){
        let w:CGFloat=restaurant ? 2.0:2.05, d:CGFloat=restaurant ? 1.35:1.55,h:CGFloat=restaurant ? 1.16:2.28
        let front=Float(d/2)
        shadow(2.5,1.8)
        _=box(w+0.12,0.12,d+0.14,0,0.08,0,roof)
        _=box(w,h,d,0,Float(h/2+0.10),0,cream)
        let floors=restaurant ? 1:3
        for floor in 0..<floors{
            let y=restaurant ? Float(0.75):Float(0.65+Double(floor)*0.63)
            let xs:[Float]=restaurant ? [-0.59,0.59]:[-0.66,0,0.66]
            for x in xs{
                _=box(0.43,0.46,0.045,x,y,front+0.017,UIColor(red:0.62,green:0.51,blue:0.40,alpha:1),round:0.02)
                let win=box(0.36,0.39,0.05,x,y,front+0.04,light,round:0.012)
                win.geometry?.firstMaterial?.emission.contents=UIColor(red:0.28,green:0.16,blue:0.04,alpha:1)
                _=box(0.023,0.39,0.012,x,y,front+0.07,cream,round:0)
                _=box(0.36,0.023,0.012,x,y,front+0.07,cream,round:0)
                if !restaurant{_=box(0.49,0.055,0.10,x,y-0.23,front+0.04,roof)}
            }
            if !restaurant{
                for z in [Float(-0.43),Float(0.43)]{
                    _=box(0.045,0.42,0.34,Float(w/2)+0.02,y,z,glass)
                    _=box(0.05,0.025,0.35,Float(w/2)+0.04,y,z,cream)
                }
                _=box(w+0.06,0.055,d+0.06,0,y+0.29,0,UIColor(red:0.85,green:0.76,blue:0.64,alpha:1))
            }
        }
        let doorway=box(0.45,0.68,0.065,0,0.47,front+0.046,ink,round:0.035)
        let door=box(0.36,0.61,0.025,0,0,0.046,restaurant ? glass:light,parent:doorway)
        _=box(0.03,0.11,0.035,0.12,-0.01,0.03,silver,parent:door)
        entrance=door
        _=box(w+0.14,0.10,d+0.14,0,Float(h+0.12),0,roof)
        // Sloped roof planes, façade trim and a lit entrance.
        for sign in [Float(-1),Float(1)]{
            let slab=box(w+0.1,0.085,d/2+0.12,0,Float(h+0.27),sign*Float(d/4),roof)
            slab.eulerAngles.x=sign*Float(0.30)
        }
        if restaurant{
            let awning=box(1.95,0.09,0.56,0,0.97,front+0.28,Self.orange)
            awning.eulerAngles.x=0.18
            _=box(1.96,0.15,0.055,0,0.92,front+0.56,Self.orange)
            label("Velo",0.86,0.16,0,0.92,front+0.59)
            for x in [Float(-0.73),Float(0.73)]{
                _=box(0.28,0.10,0.25,x,0.56,front+0.58,UIColor(red:0.56,green:0.36,blue:0.22,alpha:1))
                rod(SIMD3<Float>(x,0.13,front+0.58),SIMD3<Float>(x,0.52,front+0.58),0.035,ink)
            }
        }else{
            _=box(0.58,0.08,0.34,0,0.84,front+0.18,roof)
            _=box(0.65,0.07,0.22,0,0.10,front+0.12,roof)
            _=box(0.14,0.14,0.08,0.37,0.77,front+0.08,light)
        }
    }
    private func wheel(_ x:Float,_ y:Float,_ radius:CGFloat){
        let pivot=SCNNode();pivot.position=SCNVector3(x,y,0);root.addChildNode(pivot);wheels.append(pivot)
        let tire=object(SCNTorus(ringRadius:radius,pipeRadius:0.043),ink,0,0,0,parent:pivot);tire.eulerAngles.x=Float.pi/2
        let rim=object(SCNTorus(ringRadius:radius-0.035,pipeRadius:0.012),silver,0,0,0,parent:pivot);rim.eulerAngles.x=Float.pi/2
        let hub=object(SCNCylinder(radius:0.045,height:0.12),silver,0,0,0,parent:pivot);hub.eulerAngles.x=Float.pi/2
        for i in 0..<8{
            let angle=Float(i)*Float.pi/4
            rod(SIMD3<Float>(0,0,0),SIMD3<Float>(Float(radius-0.025)*cos(angle),Float(radius-0.025)*sin(angle),0),0.011,silver,parent:pivot)
        }
    }
    private func courier(vehicle:String){
        let bike=vehicle=="bike",scooter=vehicle=="scooter"
        shadow(bike ? 1.9:1.3,0.8)
        if bike{
            wheel(-0.73,0.40,0.34);wheel(0.73,0.40,0.34)
            for (a,b) in [([-0.73,0.40,0],[-0.31,0.99,0]),([-0.31,0.99,0],[0.12,0.40,0]),([0.12,0.40,0],[-0.73,0.40,0]),([0.12,0.40,0],[0.52,0.96,0]),([-0.31,0.99,0],[0.52,0.96,0]),([0.52,0.96,0],[0.73,0.40,0])] as [([Float],[Float])]{
                rod(SIMD3<Float>(a[0],a[1],a[2]),SIMD3<Float>(b[0],b[1],b[2]),0.04,Self.orange)
            }
            _=box(0.26,0.08,0.20,-0.31,1.01,0,ink)
            rod(SIMD3<Float>(0.52,0.96,0),SIMD3<Float>(0.53,1.14,0),0.034,silver)
            rod(SIMD3<Float>(0.53,1.14,-0.25),SIMD3<Float>(0.53,1.14,0.25),0.03,ink)
            _=box(0.13,0.10,0.12,0.59,1.07,0,light)
        }else if scooter{
            wheel(-0.55,0.22,0.16);wheel(0.60,0.22,0.16)
            _=box(1.03,0.10,0.26,-0.02,0.25,0,ink)
            rod(SIMD3<Float>(0.60,0.25,0),SIMD3<Float>(0.47,1.15,0),0.04,Self.orange)
            rod(SIMD3<Float>(0.47,1.15,-0.23),SIMD3<Float>(0.47,1.15,0.23),0.033,ink)
        }
        let hip:Float=bike ? 1.07:(scooter ? 0.96:0.86)
        let bodyX:Float=bike ? -0.21:0
        let skin=UIColor(red:0.84,green:0.61,blue:0.42,alpha:1)
        let body=object(SCNCapsule(capRadius:0.16,height:0.53),Self.orange,bodyX+0.06,hip+0.29,0)
        body.eulerAngles.z=bike ? -0.30:0
        _=object(SCNSphere(radius:0.14),skin,bodyX+0.14,hip+0.64,0)
        let helmet=object(SCNSphere(radius:0.167),Self.orange,bodyX+0.14,hip+0.74,0);helmet.scale=SCNVector3(1,0.66,1)
        _=box(0.15,0.035,0.26,bodyX+0.25,hip+0.70,0,ink)
        let backpack=box(0.38,0.48,0.40,bodyX-0.27,hip+0.31,0,Self.orange,round:0.055)
        _=box(0.39,0.035,0.41,0,0.21,0,ink,round:0.01,parent:backpack)
        label("Velo",0.32,0.13,0,0.04,0.204,parent:backpack)
        for z in [Float(-0.11),Float(0.11)]{
            let leg=SCNNode();leg.position=SCNVector3(bodyX,hip,z);root.addChildNode(leg);limbs.append(leg)
            let knee=SIMD3<Float>(bike ? 0.33:0.06,-0.28,0)
            let foot=SIMD3<Float>(bike ? 0.13:0.05,bike ? -0.59:(scooter ? -0.68:-0.78),0)
            rod(SIMD3<Float>(0,0,0),knee,0.062,ink,parent:leg);rod(knee,foot,0.052,ink,parent:leg)
            _=box(0.19,0.075,0.13,foot.x+0.04,foot.y,0,ink,parent:leg)
            let hand=SIMD3<Float>(bike ? 0.53:(scooter ? 0.47:0.16),bike || scooter ? 1.14:hip+0.14,z*1.7)
            let elbow=SIMD3<Float>(bodyX+0.25,hip+0.32,z*1.4)
            rod(SIMD3<Float>(bodyX+0.06,hip+0.46,z*1.4),elbow,0.05,Self.orange);rod(elbow,hand,0.045,Self.orange)
            _=object(SCNSphere(radius:0.052),skin,hand.x,hand.y,hand.z)
        }
    }
    func motion(_ enabled:Bool){
        for w in wheels{
            if enabled && w.action(forKey:"wheel")==nil{w.runAction(.repeatForever(.rotateBy(x:0,y:0,z:-CGFloat.pi*2,duration:0.83)),forKey:"wheel")}
            else if !enabled{w.removeAction(forKey:"wheel")}
        }
        for (i,leg) in limbs.enumerated(){
            if enabled && leg.action(forKey:"pedal")==nil{
                let angle:CGFloat=i==0 ? 0.18:-0.18
                leg.runAction(.repeatForever(.sequence([.rotateBy(x:0,y:0,z:angle,duration:0.23),.rotateBy(x:0,y:0,z:-angle*2,duration:0.46),.rotateBy(x:0,y:0,z:angle,duration:0.23)])),forKey:"pedal")
            }else if !enabled{leg.removeAction(forKey:"pedal");leg.eulerAngles.z=0}
        }
        if let entrance=entrance{
            if enabled && entrance.action(forKey:"door")==nil{entrance.runAction(.repeatForever(.sequence([.rotateBy(x:0,y:0.35,z:0,duration:0.8),.wait(duration:1.2),.rotateBy(x:0,y:-0.35,z:0,duration:0.8),.wait(duration:1.6)])),forKey:"door")}
            else if !enabled{entrance.removeAction(forKey:"door");entrance.eulerAngles.y=0}
        }
    }
    func makeScene()->(SCNScene,SCNNode){
        let scene=SCNScene();scene.background.contents=UIColor.clear;scene.rootNode.addChildNode(root)
        let camera=SCNNode();let cameraObject=SCNCamera();cameraObject.usesOrthographicProjection=true;cameraObject.orthographicScale=3.0;camera.camera=cameraObject
        camera.position=SCNVector3(0,4.1,6.5);scene.rootNode.addChildNode(camera);camera.look(at:SCNVector3(0,1.00,0))
        let ambient=SCNNode();ambient.light=SCNLight();ambient.light?.type = .ambient;ambient.light?.intensity=550;ambient.light?.color=UIColor(white:0.95,alpha:1);scene.rootNode.addChildNode(ambient)
        let lamp=SCNNode();lamp.light=SCNLight();lamp.light?.type = .directional;lamp.light?.intensity=900;lamp.light?.color=UIColor(red:1,green:0.95,blue:0.86,alpha:1);lamp.eulerAngles=SCNVector3(-0.95,0.55,0);scene.rootNode.addChildNode(lamp)
        return(scene,camera)
    }
}

final class VeloModelAnnotationView:MKAnnotationView {
    private let sceneView=SCNView()
    private let marker=UIImageView()
    private let caption=UILabel()
    private var model:VeloMiniature?
    private var kind="",transport=""
    private var lastAngle:Float?
    private var last3D:Bool?
    private var lastMotion=false
    override init(annotation:MKAnnotation?,reuseIdentifier:String?){
        super.init(annotation:annotation,reuseIdentifier:reuseIdentifier)
        frame=CGRect(x:0,y:0,width:112,height:110);backgroundColor = .clear
        sceneView.backgroundColor = .clear;sceneView.isOpaque=false;sceneView.isUserInteractionEnabled=false
        sceneView.antialiasingMode = .multisampling2X;sceneView.preferredFramesPerSecond=24
        sceneView.rendersContinuously=false
        marker.contentMode = .scaleAspectFit;marker.tintColor=UIColor(red:1,green:0.325,blue:0.11,alpha:1)
        caption.font=UIFont.systemFont(ofSize:10,weight:.bold);caption.textAlignment = .center;caption.numberOfLines=1
        caption.textColor=UIColor.label;caption.backgroundColor=UIColor.systemBackground.withAlphaComponent(0.95)
        caption.layer.cornerRadius=9;caption.clipsToBounds=true
        addSubview(sceneView);addSubview(marker);addSubview(caption)
        isEnabled=true;canShowCallout=true;displayPriority = .required;collisionMode = .circle
    }
    required init?(coder:NSCoder){fatalError("init(coder:) has not been implemented")}
    override func layoutSubviews(){
        super.layoutSubviews()
        sceneView.frame=CGRect(x:2,y:14,width:bounds.width-4,height:bounds.height-14)
        marker.frame=CGRect(x:32,y:28,width:48,height:48)
        caption.sizeToFit()
        let w=min(bounds.width,max(54,caption.bounds.width+15))
        caption.frame=CGRect(x:(bounds.width-w)/2,y:0,width:w,height:20)
    }
    func configure(_ p:MapPin,threeD:Bool,mapHeading:Double,moving:Bool,reduceMotion:Bool){
        let modeChanged=last3D != threeD
        last3D=threeD
        let name=p.id
        if kind != name || transport != p.vehicle || (threeD && model==nil){
            kind=name;transport=p.vehicle;lastAngle=nil
            if threeD{
                let m=VeloMiniature(kind:name,vehicle:p.vehicle);let (scene,camera)=m.makeScene()
                sceneView.scene=scene;sceneView.pointOfView=camera;model=m
            }else{model=nil;sceneView.scene=nil}
        }
        caption.text=p.title
        marker.image=UIImage(systemName:p.symbol,withConfiguration:UIImage.SymbolConfiguration(pointSize:35,weight:.semibold))
        sceneView.isHidden = !threeD;marker.isHidden=threeD
        centerOffset=threeD ? CGPoint(x:0,y:-34):CGPoint(x:0,y:-15)
        if threeD,let model=model{
            let angle:Float
            if name=="courier" || name=="me"{angle=Float((90-(p.heading ?? 90)+mapHeading)*Double.pi/180)}
            else{angle=Float(-0.46 + mapHeading*Double.pi/180)}
            if lastAngle != angle{
                SCNTransaction.begin();SCNTransaction.animationDuration=reduceMotion ? 0:0.35
                let existing=model.root.eulerAngles.y
                let delta=atan2(sin(angle-existing),cos(angle-existing))
                model.root.eulerAngles.y=existing+delta
                SCNTransaction.commit();lastAngle=angle
            }
            let motion=moving && !reduceMotion
            if motion != lastMotion || modeChanged{model.motion(motion);sceneView.isPlaying=motion;sceneView.rendersContinuously=motion;lastMotion=motion}
            sceneView.setNeedsDisplay()
        }else{model?.motion(false);sceneView.isPlaying=false;sceneView.rendersContinuously=false;lastMotion=false}
        if modeChanged && !reduceMotion{sceneView.alpha=0.35;marker.alpha=0.35;UIView.animate(withDuration:0.23){self.sceneView.alpha=1;self.marker.alpha=1}}
        setNeedsLayout()
    }
    override func prepareForReuse(){super.prepareForReuse();model?.motion(false);sceneView.isPlaying=false;sceneView.rendersContinuously=false;sceneView.scene=nil;model=nil;kind="";lastAngle=nil;last3D=nil;lastMotion=false}
}

import SwiftUI

struct DeliveryMilestone:View {
    let event:Int
    var title:String{switch event{case 86:return "Курьер вошёл в ресторан";case 112:return "Заказ у курьера";case 223:return "Курьер вошёл в дом";default:return "Заказ передан"}}
    var body:some View{VStack(spacing:3){MilestoneScene(event:event).id(event).frame(height:96);Text(title).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.7)}.padding(9).background(.regularMaterial,in:RoundedRectangle(cornerRadius:20))}
}
struct MilestoneScene:UIViewRepresentable{
    let event:Int
    func makeUIView(context:Context)->SCNView{
        let view=SCNView();view.backgroundColor = .clear;view.isOpaque=false;view.antialiasingMode = .multisampling2X
        let building=VeloMiniature(kind:event<200 ? "restaurant":"destination",vehicle:"walk")
        let person=VeloMiniature(kind:"courier",vehicle:"walk")
        let (scene,camera)=building.makeScene();scene.rootNode.addChildNode(person.root)
        camera.camera?.orthographicScale=3.9;camera.position=SCNVector3(3.2,3.8,6.6);camera.look(at:SCNVector3(0,0.9,0.6))
        let entering=event==86 || event==223
        person.root.scale=SCNVector3(0.53,0.53,0.53);person.root.eulerAngles.y=entering ? Float.pi/2:-Float.pi/2
        person.root.position=SCNVector3(0,0,entering ? 2.0:0.72)
        person.motion(true);building.motion(true)
        let move=SCNAction.move(to:SCNVector3(0,0,entering ? 0.53:2.0),duration:1.75);move.timingMode = .easeInEaseOut
        person.root.runAction(.sequence([.wait(duration:0.3),move,entering ? .fadeOut(duration:0.3):.wait(duration:0.3)]))
        view.scene=scene;view.pointOfView=camera;view.isPlaying=true;view.rendersContinuously=true
        return view
    }
    func updateUIView(_ uiView:SCNView,context:Context){}
    static func dismantleUIView(_ uiView:SCNView,coordinator:()){uiView.isPlaying=false;uiView.scene=nil}
}
