import SwiftUI

// Only known native vector presets are accepted. Never execute server code.
struct DecorManifest {
    let preset: String
    let header: Bool
    let dock: Bool
    let stories: Bool
    let gifts: Bool
    let motion: Bool
    init?(_ config: JSON) {
        guard let app = config["app"] as? JSON,
              let v = app["decorations"] as? JSON,
              v["version"] as? Int == 1, v["enabled"] as? Bool == true,
              let preset = v["preset"] as? String,
              ["golden_holiday", "celebration"].contains(preset) else { return nil }
        self.preset = preset
        header = v["header"] as? Bool ?? true
        dock = v["dock"] as? Bool ?? true
        stories = v["stories"] as? Bool ?? true
        gifts = v["gifts"] as? Bool ?? true
        motion = v["motion"] as? Bool ?? true
    }
    var holiday: Bool { preset == "golden_holiday" }
}

private let decorGold = Color(hex: 0xffd08a)
private let decorGreen = Color(hex: 0x698779)
private let decorColors: [Color] = [0xffc147,0xff646b,0x52e2a2,0xffd36c,0x8c9dff,0xffb54c,0xff7488,0x53dfb5,0xffe07b,0xa393ff,0xff8a70,0xffce68].map { Color(hex: $0) }

private func decorStar(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    var p = Path()
    p.move(to: CGPoint(x:x,y:y-r))
    p.addQuadCurve(to: CGPoint(x:x+r,y:y),control: CGPoint(x:x+0.8,y:y-0.8))
    p.addQuadCurve(to: CGPoint(x:x,y:y+r),control: CGPoint(x:x+0.8,y:y+0.8))
    p.addQuadCurve(to: CGPoint(x:x-r,y:y),control: CGPoint(x:x-0.8,y:y+0.8))
    p.addQuadCurve(to: CGPoint(x:x,y:y-r),control: CGPoint(x:x-0.8,y:y-0.8))
    return p
}
private func decorLamp(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ color: Color, glow: Bool) {
    if glow {
        ctx.fill(Path(ellipseIn:CGRect(x:x-10,y:y-10,width:20,height:20)),with:.color(color.opacity(0.10)))
        ctx.fill(Path(ellipseIn:CGRect(x:x-7,y:y-8,width:14,height:16)),with:.color(color.opacity(0.17)))
        ctx.fill(Path(ellipseIn:CGRect(x:x-4,y:y-6,width:8,height:12)),with:.color(color))
    } else {
        ctx.fill(Path(roundedRect:CGRect(x:x-2.2,y:y-9,width:4.4,height:3.3),cornerRadius:1),with:.color(decorGreen))
        ctx.fill(Path(ellipseIn:CGRect(x:x-4,y:y-6,width:8,height:12)),with:.color(color.opacity(0.75)))
    }
    ctx.fill(Path(ellipseIn:CGRect(x:x-1.6,y:y-4.2,width:1.6,height:3.3)),with:.color(.white.opacity(0.86)))
}

struct SeasonalHeader: View {
    @ObservedObject private var rc = RemoteConfig.shared
    @AppStorage("lm_decor_enabled") private var enabled = true
    @AppStorage("lm_decor_motion") private var motion = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene
    var body: some View {
        if enabled, let m = DecorManifest(rc.cfg), m.header {
            ZStack {
                Canvas { original, size in
                    var ctx=original
                    ctx.scaleBy(x:size.width/360,y:size.height/34)
                    if m.holiday {
                        var wire=Path(); wire.move(to:CGPoint(x:0,y:4))
                        wire.addQuadCurve(to:CGPoint(x:180,y:4),control:CGPoint(x:90,y:20))
                        wire.addQuadCurve(to:CGPoint(x:360,y:4),control:CGPoint(x:270,y:20))
                        ctx.stroke(wire,with:.color(decorGreen.opacity(0.86)),lineWidth:1.25)
                        for i in decorColors.indices {
                            let x=14+CGFloat(i)*30.18
                            let t=x.truncatingRemainder(dividingBy:180)/180
                            let y=14+32*t*(1-t)
                            decorLamp(ctx,x,y,decorColors[i],glow:false)
                        }
                    }
                    for x in [CGFloat(60),180,300] {
                        ctx.fill(decorStar(x,m.holiday ? 27:17,m.holiday ? 3.2:5),with:.color(decorGold))
                    }
                }
                if m.holiday {
                    ForEach(0..<4) { phase in
                        DecorWaveLayer(phase:phase,animated:motion && m.motion && !reduced && scene == .active)
                    }
                }
            }
            .frame(height:34).padding(.horizontal,7)
            .background(Theme.bg)
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

private struct DecorWaveLayer: View {
    let phase: Int
    let animated: Bool
    @State private var bright = false
    var body: some View {
        Canvas { original,size in
            var ctx=original;ctx.scaleBy(x:size.width/360,y:size.height/34)
            for i in decorColors.indices where i % 4 == phase {
                let x=14+CGFloat(i)*30.18
                let t=x.truncatingRemainder(dividingBy:180)/180
                decorLamp(ctx,x,14+32*t*(1-t),decorColors[i],glow:true)
            }
        }
        .opacity(animated ? (bright ? 1:0.22):0.86)
        .task(id:animated) {
            var tr=Transaction();tr.disablesAnimations=true
            withTransaction(tr){bright=false}
            guard animated else { return }
            try? await Task.sleep(nanoseconds: UInt64(phase)*600_000_000)
            guard !Task.isCancelled else {return}
            withAnimation(.easeInOut(duration:2.4).repeatForever(autoreverses:true)){bright=true}
        }
        .allowsHitTesting(false)
    }
}

struct SeasonalSprig: View {
    var body: some View {
        Canvas { original,size in
            var ctx=original;ctx.scaleBy(x:size.width/48,y:size.height/25)
            func line(_ a: CGPoint,_ b: CGPoint,_ color: Color,_ w: CGFloat) {
                var p=Path();p.move(to:a);p.addLine(to:b);ctx.stroke(p,with:.color(color),style:StrokeStyle(lineWidth:w,lineCap:.round))
            }
            line(CGPoint(x:3,y:22),CGPoint(x:44,y:5),decorGreen,1.5)
            let pairs:[(CGFloat,CGFloat,CGFloat,CGFloat)]=[(12,17,9,7),(16,14,15,3),(22,11,25,2),(28,10,36,3),(15,15,27,20),(21,12,33,16),(27,9,39,11)]
            for (x,y,a,b) in pairs { line(CGPoint(x:x,y:y),CGPoint(x:a,y:b),Color(hex:0x4eaf86),2) }
            for (x,y,c) in [(CGFloat(25),CGFloat(14),Color(hex:0xf17477)),(31,16,Color(hex:0xe1ae57)),(29,9,Color(hex:0xf18f85))] {
                ctx.fill(Path(ellipseIn:CGRect(x:x-2.5,y:y-2.5,width:5,height:5)),with:.color(c))
            }
            ctx.fill(decorStar(43,17,3.8),with:.color(decorGold))
        }
        .frame(width:43,height:23).allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct SeasonalDockEdges: View {
    @ObservedObject private var rc=RemoteConfig.shared
    @AppStorage("lm_decor_enabled") private var enabled=true
    var body: some View {
        if enabled, let m=DecorManifest(rc.cfg),m.dock,m.holiday {
            HStack { SeasonalSprig();Spacer();SeasonalSprig().scaleEffect(x:-1,y:1) }
                .padding(.horizontal,10).offset(y:-10).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

struct SeasonalDockArt: View {
    let tab: AppTab
    let holiday: Bool
    var body: some View {
        Canvas { original,size in
            var ctx=original;ctx.scaleBy(x:size.width/40,y:size.height/40)
            if !holiday || tab == .contacts {
                ctx.fill(decorStar(33,8,4),with:.color(decorGold));return
            }
            if tab == .chats {
                var wire=Path();wire.move(to:CGPoint(x:5,y:8));wire.addQuadCurve(to:CGPoint(x:35,y:8),control:CGPoint(x:20,y:15))
                ctx.stroke(wire,with:.color(decorGreen),lineWidth:1.1)
                for i in 0..<5 {
                    let x=8+CGFloat(i)*5.6;let t=(x-5)/30
                    let y=12.3+14*t*(1-t)
                    ctx.fill(Path(ellipseIn:CGRect(x:x-1.9,y:y-2.7,width:3.8,height:5.4)),with:.color(decorColors[i]))
                    ctx.fill(Path(ellipseIn:CGRect(x:x-0.8,y:y-1.7,width:0.8,height:1.4)),with:.color(.white.opacity(0.8)))
                }
                ctx.fill(decorStar(31,4,3.1),with:.color(decorGold))
            } else if tab == .calls {
                var arc=Path();arc.move(to:CGPoint(x:23,y:7));arc.addQuadCurve(to:CGPoint(x:35,y:11),control:CGPoint(x:30,y:4))
                ctx.stroke(arc,with:.color(Color(hex:0xe5b66e)),style:StrokeStyle(lineWidth:3,lineCap:.round))
                ctx.fill(decorStar(33,18,3.7),with:.color(decorGold))
                ctx.fill(decorStar(27.5,23,1.8),with:.color(decorGold))
            } else {
                var bow=Path();bow.move(to:CGPoint(x:20,y:8))
                bow.addQuadCurve(to:CGPoint(x:10,y:4),control:CGPoint(x:12,y:-1))
                bow.addQuadCurve(to:CGPoint(x:20,y:8),control:CGPoint(x:6,y:14))
                bow.addQuadCurve(to:CGPoint(x:30,y:4),control:CGPoint(x:28,y:-1))
                bow.addQuadCurve(to:CGPoint(x:20,y:8),control:CGPoint(x:34,y:14))
                ctx.fill(bow,with:.color(Color(hex:0xe5a56a)));ctx.stroke(bow,with:.color(Color(hex:0xa56c39)),lineWidth:0.7)
                ctx.fill(Path(roundedRect:CGRect(x:17.5,y:5.5,width:5,height:5),cornerRadius:1.5),with:.color(decorGold))
            }
        }.frame(width:40,height:40).allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct SeasonalDockIcon<Base: View>: View {
    let tab: AppTab
    let lit: Bool
    let pop: Int
    let base: Base
    @ObservedObject private var rc=RemoteConfig.shared
    @AppStorage("lm_decor_enabled") private var enabled=true
    @AppStorage("lm_decor_motion") private var motion=true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var tilt: Double=0
    @State private var lift: CGFloat=0
    @State private var scale: CGFloat=1
    @State private var shine=false
    private var manifest: DecorManifest? { enabled ? DecorManifest(rc.cfg):nil }
    private var active: Bool { manifest?.dock == true }
    private var animate: Bool { active && motion && manifest?.motion == true && !reduced }
    var body: some View {
        base
            .rotationEffect(.degrees(active ? tilt:0)).offset(y:active ? lift:0).scaleEffect(active ? scale:1)
            .overlay {
                if active, let m=manifest {
                    if lit { Circle().strokeBorder(decorGold.opacity(shine ? 0.9:0.45),lineWidth:1).frame(width:38,height:38).allowsHitTesting(false) }
                    SeasonalDockArt(tab:tab,holiday:m.holiday).offset(y:shine ? -2:0).rotationEffect(.degrees(shine ? -5:0))
                    if m.holiday && tab == .chats {
                        HStack(spacing:3) {
                            ForEach(0..<5) { i in
                                Circle().fill(decorColors[i]).frame(width:4,height:5).opacity(shine ? 1:0)
                                    .animation(animate ? .easeInOut(duration:0.25).delay(Double(i)*0.065):nil,value:shine)
                            }
                        }.offset(y:-8).allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
            }
            .task(id:pop) {
                guard pop>0,lit,animate else { return }
                withAnimation(.easeInOut(duration:0.32)){tilt=tab == .calls ? -13:tab == .settings ? 24: -6;lift = -3;scale=1.065;shine=true}
                try? await Task.sleep(nanoseconds:350_000_000)
                guard !Task.isCancelled else {return}
                withAnimation(.easeInOut(duration:0.52)){tilt=0;lift=0;scale=1;shine=false}
            }
            .onChange(of:lit){v in if !v { tilt=0;lift=0;scale=1;shine=false }}
            .onChange(of:animate){v in if !v { tilt=0;lift=0;scale=1;shine=false }}
    }
}

struct SeasonalStoryRing: View {
    @ObservedObject private var rc=RemoteConfig.shared
    @AppStorage("lm_decor_enabled") private var enabled=true
    var body: some View {
        if enabled,DecorManifest(rc.cfg)?.stories == true {
            Circle().strokeBorder(Color(hex:0xd5b16b),lineWidth:1.5).padding(-2).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
struct SeasonalGiftMark: View {
    @ObservedObject private var rc=RemoteConfig.shared
    @AppStorage("lm_decor_enabled") private var enabled=true
    var body: some View {
        if enabled,DecorManifest(rc.cfg)?.gifts == true { Image(systemName:"sparkle").font(.system(size:14,weight:.semibold)).foregroundColor(decorGold).accessibilityHidden(true) }
    }
}
struct SeasonalSettings: View {
    @ObservedObject private var rc=RemoteConfig.shared
    @AppStorage("lm_decor_enabled") private var enabled=true
    @AppStorage("lm_decor_motion") private var motion=true
    var body: some View {
        if let m=DecorManifest(rc.cfg) {
            SectionTitle(text:"Праздничное оформление")
            SettingsGroup {
                VStack(alignment:.leading,spacing:12) {
                    Text(m.holiday ? "Golden Holiday":"Celebration").font(.headline).foregroundColor(Theme.text)
                    Toggle("Декоративные детали",isOn:$enabled).tint(Theme.a1)
                    Toggle("Плавные анимации",isOn:$motion).tint(Theme.a1).disabled(!enabled || !m.motion)
                }.padding(14)
            }
        }
    }
}
