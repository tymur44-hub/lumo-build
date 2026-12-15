import SwiftUI
import UIKit

struct StoryLayer: Codable, Identifiable, Equatable {
    var id=UUID()
    var text="Текст"
    var sticker=false
    var x=0.5
    var y=0.5
    var scale=1.0
    var angle=0.0
    var flipped=false
    var color=0
    var font=0
    var background=false
    var alignment=1
    static let colors:[UIColor]=[.white,.black,UIColor(red:0.91,green:0.69,blue:1,alpha:1),UIColor(red:1,green:0.8,blue:0.5,alpha:1),UIColor(red:0.59,green:1,blue:0.84,alpha:1),.systemRed,.systemBlue]
    var uiFont:UIFont {
        if sticker{return .systemFont(ofSize:100)}
        switch font {case 1:return .systemFont(ofSize:46,weight:.regular);case 2:return UIFont(name:"Georgia-Bold",size:46) ?? .boldSystemFont(ofSize:46);case 3:return .monospacedSystemFont(ofSize:44,weight:.semibold);default:return .boldSystemFont(ofSize:46)}
    }
    func image()->UIImage {
        let p=NSMutableParagraphStyle()
        p.alignment=[NSTextAlignment.left,.center,.right][max(0,min(alignment,2))]
        let shadow=NSShadow();shadow.shadowColor=UIColor.black.withAlphaComponent(0.65);shadow.shadowBlurRadius=4;shadow.shadowOffset=CGSize(width:0,height:2)
        let attrs:[NSAttributedString.Key:Any]=[.font:uiFont,.foregroundColor:Self.colors[max(0,min(color,Self.colors.count-1))],.paragraphStyle:p,.shadow:shadow]
        let t=String(text.prefix(300)) as NSString
        let width:CGFloat=sticker ? 152 : min(570,max(105,ceil(t.size(withAttributes:attrs).width)+28))
        let bounds=t.boundingRect(with:CGSize(width:width-24,height:900),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attrs,context:nil)
        let h=max(sticker ? 135:68,ceil(bounds.height)+24)
        let fmt=UIGraphicsImageRendererFormat();fmt.scale=1;fmt.opaque=false
        return UIGraphicsImageRenderer(size:CGSize(width:width,height:h),format:fmt).image{_ in
            if background && !sticker {UIColor.black.withAlphaComponent(0.56).setFill();UIBezierPath(roundedRect:CGRect(x:0,y:0,width:width,height:h),cornerRadius:18).fill()}
            t.draw(with:CGRect(x:12,y:(h-ceil(bounds.height))/2,width:width-24,height:ceil(bounds.height)+4),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attrs,context:nil)
        }
    }
    static func composite(_ layers:[Self])->UIImage {
        let fmt=UIGraphicsImageRendererFormat();fmt.scale=1;fmt.opaque=false
        return UIGraphicsImageRenderer(size:CGSize(width:720,height:1280),format:fmt).image{r in
            let c=r.cgContext
            for l in layers where !l.text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
                let im=l.image();c.saveGState();c.translateBy(x:l.x*720,y:l.y*1280)
                c.rotate(by:l.angle * .pi / 180);c.scaleBy(x:l.scale*(l.flipped ? -1:1),y:l.scale)
                im.draw(in:CGRect(x:-im.size.width/2,y:-im.size.height/2,width:im.size.width,height:im.size.height))
                c.restoreGState()
            }
        }
    }
}

struct StoryLayerCanvas:View {
    @Binding var layers:[StoryLayer]
    @Binding var selected:UUID?
    @Binding var editing:UUID?
    let enabled:Bool
    var body:some View {
        GeometryReader{g in
            ZStack{
                if enabled { Color.clear.contentShape(Rectangle()).onTapGesture{editing=nil;selected=nil} }
                ForEach($layers){$layer in
                    StoryLayerObject(layer:$layer,selected:$selected,editing:$editing,size:g.size)
                }
            }.coordinateSpace(name:"layerCanvas").clipped().allowsHitTesting(enabled)
        }
    }
}
private struct StoryLayerObject:View{
    @Binding var layer:StoryLayer
    @Binding var selected:UUID?
    @Binding var editing:UUID?
    let size:CGSize
    @FocusState private var focused:Bool
    @GestureState private var movement:CGSize = .zero
    @GestureState private var magnification:CGFloat=1
    @GestureState private var rotation:Angle = .zero
    @GestureState private var cornerScale:CGFloat=1
    @GestureState private var cornerRotation:Double=0
    @State private var raster:UIImage?
    @State private var snapX=false
    @State private var snapY=false
    private func snapped(_ value:Double,_ axis:CGFloat)->Double {abs(value-0.5)*axis<9 ? 0.5:value}
    private func snapAngle(_ a:Double)->Double {let target=(a/45).rounded()*45;return abs(a-target)<4 ? target:a}
    private var rasterKey:String{"\(layer.text)|\(layer.sticker)|\(layer.color)|\(layer.font)|\(layer.background)|\(layer.alignment)"}
    private var active:Bool{selected==layer.id}
    private var typing:Bool{editing==layer.id && !layer.sticker}
    private var factor:CGFloat{size.width/720}
    var body:some View{
        let im=raster ?? layer.image()
        let zoom=max(0.25,min(4,layer.scale*Double(magnification)*Double(cornerScale)))
        ZStack{
            if typing{
                TextField("Текст",text:Binding(get:{layer.text},set:{layer.text=String($0.prefix(300))}),axis:.vertical)
                    .font(layer.font==2 ? .custom("Georgia-Bold",size:layer.uiFont.pointSize*factor) : .system(size:layer.uiFont.pointSize*factor,weight:layer.font==1 ? .regular:.bold,design:layer.font==3 ? .monospaced:.default))
                    .multilineTextAlignment([TextAlignment.leading,.center,.trailing][max(0,min(layer.alignment,2))])
                    .foregroundColor(Color(uiColor:StoryLayer.colors[layer.color]))
                    .padding(6).frame(width:max(100,min(size.width*0.88,im.size.width*factor+36)))
                    .background(.black.opacity(0.35),in:RoundedRectangle(cornerRadius:8))
                    .focused($focused)
                    .onAppear{focused=true}
                    .onSubmit{editing=nil;focused=false}
            }else{
                Image(uiImage:im).resizable().frame(width:max(1,im.size.width*factor),height:max(1,im.size.height*factor))
                    .contentShape(Rectangle())
                    .onTapGesture{
                        if active && !layer.sticker{editing=layer.id}else{selected=layer.id;editing=nil}
                    }
                    .simultaneousGesture(DragGesture(coordinateSpace:.named("layerCanvas"))
                        .updating($movement){v,state,_ in state=v.translation}
                        .onChanged{v in selected=layer.id;let x=abs(layer.x+v.translation.width/max(1,size.width)-0.5)*size.width<9;let y=abs(layer.y+v.translation.height/max(1,size.height)-0.5)*size.height<9;if (x && !snapX)||(y && !snapY){UISelectionFeedbackGenerator().selectionChanged()};snapX=x;snapY=y}
                        .onEnded{v in layer.x=max(0,min(1,snapped(layer.x+v.translation.width/max(1,size.width),size.width)));layer.y=max(0,min(1,snapped(layer.y+v.translation.height/max(1,size.height),size.height)));snapX=false;snapY=false})
                    .simultaneousGesture(MagnificationGesture().updating($magnification){v,state,_ in state=v}.onChanged{_ in selected=layer.id}.onEnded{v in layer.scale=max(0.25,min(4,layer.scale*Double(v)))})
                    .simultaneousGesture(RotationGesture().updating($rotation){v,state,_ in state=v}.onChanged{_ in selected=layer.id}.onEnded{v in layer.angle=snapAngle(layer.angle+v.degrees).truncatingRemainder(dividingBy:360)})
            }
        }
        .padding(3)
        .overlay{
            if active {
                RoundedRectangle(cornerRadius:5).strokeBorder(.white,style:StrokeStyle(lineWidth:1.1,dash:[4,3])).allowsHitTesting(false)
                if !typing {
                    VStack{HStack{handle;Spacer(minLength:0);handle};Spacer(minLength:0);HStack{handle;Spacer(minLength:0);handle}}.allowsHitTesting(false)
                    VStack{Spacer(minLength:0);HStack{Spacer(minLength:0)
                        Image(systemName:"arrow.up.left.and.arrow.down.right").font(.system(size:10,weight:.bold)).foregroundColor(.black)
                            .frame(width:22,height:22).background(.white,in:Circle())
                            .contentShape(Rectangle()).gesture(cornerGesture)
                            .accessibilityLabel("Потянуть для масштаба и поворота")
                    }}.padding(-8)
                }
            }
        }
        .scaleEffect(x:typing ? 1:zoom*(layer.flipped ? -1:1),y:typing ? 1:zoom)
        .rotationEffect(typing ? .zero:.degrees(layer.angle+rotation.degrees+cornerRotation))
        .position(x:snapX ? size.width/2:layer.x*size.width+movement.width,y:snapY ? size.height/2:layer.y*size.height+movement.height)
        .overlay{ZStack{if snapX{Rectangle().fill(Theme.a1).frame(width:1,height:size.height)};if snapY{Rectangle().fill(Theme.a1).frame(width:size.width,height:1)}}.allowsHitTesting(false)}
        .onAppear{raster=layer.image()}
        .onChange(of:rasterKey){_ in raster=layer.image()}
        .onChange(of:editing){v in if v != layer.id {focused=false}}
    }
    private func transform(_ v:DragGesture.Value)->(CGFloat,Double){
        let cx=layer.x*size.width,cy=layer.y*size.height
        let a=CGPoint(x:v.startLocation.x-cx,y:v.startLocation.y-cy),b=CGPoint(x:v.location.x-cx,y:v.location.y-cy)
        let ratio=hypot(b.x,b.y)/max(10,hypot(a.x,a.y))
        return (ratio,Double(atan2(b.y,b.x)-atan2(a.y,a.x))*180/Double.pi)
    }
    private var cornerGesture:some Gesture{
        DragGesture(minimumDistance:0,coordinateSpace:.named("layerCanvas"))
            .updating($cornerScale){v,state,_ in state=transform(v).0}
            .updating($cornerRotation){v,state,_ in state=transform(v).1}
            .onEnded{v in let t=transform(v);layer.scale=max(0.25,min(4,layer.scale*Double(t.0)));layer.angle=snapAngle(layer.angle+t.1).truncatingRemainder(dividingBy:360)}
    }
    private var handle:some View{Circle().fill(.white).frame(width:7,height:7).overlay(Circle().strokeBorder(.black.opacity(0.3)))}
}
struct StoryLayerToolbar:View{
    @Binding var layers:[StoryLayer]
    @Binding var selected:UUID?
    @Binding var editing:UUID?
    @State private var advanced=false
    var body:some View{
        if let id=selected,let i=layers.firstIndex(where:{$0.id==id}){
            VStack(spacing:6){
                HStack{
                    Text(layers[i].sticker ? "Стикер":"Текст").font(.caption.weight(.semibold)).foregroundColor(.white.opacity(0.65))
                    Spacer()
                    Button{withAnimation(.spring(response:0.25,dampingFraction:0.9)){advanced.toggle()}}label:{Image(systemName:advanced ? "chevron.down":"ellipsis").frame(width:30,height:30)}.accessibilityLabel("Дополнительные инструменты")
                    if editing==id{Button("Готово"){editing=nil}.font(.subheadline.bold()).foregroundColor(.white).padding(.horizontal,12).padding(.vertical,6).background(Theme.accent,in:Capsule())}
                    else{Button("Снять выделение"){selected=nil;editing=nil}.font(.caption).foregroundColor(.white.opacity(0.8))}
                }.padding(.horizontal,4)
                ScrollView(.horizontal,showsIndicators:false){
                    HStack(spacing:8){
                        if !layers[i].sticker{
                            action("pencil","Изменить"){editing=id}
                            ForEach(StoryLayer.colors.indices,id:\.self){c in Button{layers[i].color=c}label:{Circle().fill(Color(uiColor:StoryLayer.colors[c])).frame(width:25,height:25).overlay(Circle().strokeBorder(layers[i].color==c ? Theme.a1:.white.opacity(0.25),lineWidth:2))}.buttonStyle(.plain)}
                            action("textformat","Шрифт"){layers[i].font=(layers[i].font+1)%4}
                            action("text.aligncenter","Выравнивание"){layers[i].alignment=(layers[i].alignment+1)%3}
                            action("square.fill","Фон"){layers[i].background.toggle()}
                        }
                    }.padding(.horizontal,2)
                }
                if advanced || layers[i].sticker {ScrollView(.horizontal,showsIndicators:false){
                    HStack(spacing:8){
                        action("minus.magnifyingglass","Уменьшить"){layers[i].scale=max(0.25,layers[i].scale/1.15)}
                        action("plus.magnifyingglass","Увеличить"){layers[i].scale=min(4,layers[i].scale*1.15)}
                        action("rotate.left","Повернуть влево"){layers[i].angle-=15}
                        action("rotate.right","Повернуть вправо"){layers[i].angle+=15}
                        action("arrow.left.and.right.righttriangle.left.righttriangle.right","Отразить"){layers[i].flipped.toggle()}
                        action("square.on.square","Копировать"){guard layers.count<20 else{return};var l=layers[i];l.id=UUID();l.x=min(0.9,l.x+0.05);l.y=min(0.9,l.y+0.05);layers.append(l);selected=l.id;editing=nil}
                        action("square.3.layers.3d","На передний план"){let l=layers.remove(at:i);layers.append(l)}
                        action("arrow.down.to.line","На задний план"){let l=layers.remove(at:i);layers.insert(l,at:0)}
                        action("trash","Удалить"){layers.remove(at:i);selected=nil;editing=nil}
                        action("checkmark","Готово"){editing=nil;selected=nil}
                    }.padding(.horizontal,2)
                }}
            }.padding(5).background(StoryUI.panel,in:RoundedRectangle(cornerRadius:16))
        }
    }
    private func action(_ symbol:String,_ label:String,_ run:@escaping()->Void)->some View{
        Button(action:run){Image(systemName:symbol).font(.system(size:17,weight:.semibold)).foregroundColor(.white).frame(width:37,height:35).background(.white.opacity(0.09),in:RoundedRectangle(cornerRadius:10))}
            .buttonStyle(BouncyButtonStyle(drop:true)).accessibilityLabel(label)
    }
}
