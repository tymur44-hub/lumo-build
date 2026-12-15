import SwiftUI
import AVFoundation
import AVKit
import PhotosUI
import UniformTypeIdentifiers
import CoreImage

struct StoryVideoClip: Codable, Identifiable {
    var id=UUID()
    var url:URL
    var photo:Bool
}
struct StoryVideoOptions: Codable {
    var start=0.0
    var end=60.0
    var speed=1.0
    var volume=1.0
    var musicVolume=0.55
    var brightness=0.0
    var contrast=1.0
    var saturation=1.0
    var cover=0.0
    var title=""
    var sticker=""
    var layers:[StoryLayer]?
    var resolvedLayers:[StoryLayer] {
        if let layers{return layers}
        var result:[StoryLayer]=[]
        if !title.isEmpty{var l=StoryLayer();l.text=title;l.y=0.75;result.append(l)}
        if !sticker.isEmpty{var l=StoryLayer();l.text=sticker;l.sticker=true;l.y=0.85;result.append(l)}
        return result
    }
    var fillFrame:Bool?=nil
    var fade=true
    var clips:[StoryVideoClip]=[]
    var music:URL?
}
enum StoryVideoError: LocalizedError {
    case invalidLength, export
    var errorDescription:String? {
        switch self {case .invalidLength:return "Итоговая история должна быть до 60 секунд и 60 МБ";case .export:return "Не удалось обработать медиа"}
    }
}
struct StoryVideoTools:View {
    @Binding var options:StoryVideoOptions
    let duration:Double
    let source:URL?
    @Binding var expanded:Bool
    let onSeek:(Double)->Void
    let onMusic:()->Void
    let onSave:()->Void
    @Binding var clipPick:PhotosPickerItem?
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var tab=0
    private var end:Double{min(max(duration,0.1),options.end)}
    var body:some View {
        VStack(spacing:8) {
            StoryTrimStrip(options:$options,duration:duration,source:source,onSeek:onSeek)
            HStack(spacing:8) {
                Spacer(minLength:0)
                Button {
                    withAnimation(reduced ? nil : .spring(response:0.35,dampingFraction:0.86)){expanded.toggle()}
                } label:{
                    Image(systemName:"slider.horizontal.3").font(.headline).frame(width:35,height:35).background(StoryUI.panel,in:Circle()).accessibilityLabel("Параметры видео")
                }.buttonStyle(BouncyButtonStyle(drop:true))
                Button(action:onSave){Image(systemName:"tray.and.arrow.down").font(.headline).frame(width:35,height:35).background(StoryUI.panel,in:Circle())}.buttonStyle(BouncyButtonStyle(drop:true))
                PhotosPicker(selection:$clipPick,matching:.any(of:[.images,.videos])){
                    Image(systemName:"plus").font(.headline).frame(width:35,height:35).background(StoryUI.panel,in:Circle())
                }.disabled(options.clips.count>=5)
            }
            if expanded && !options.clips.isEmpty {
                ScrollView(.horizontal,showsIndicators:false){
                    HStack{
                        Label("Основной клип",systemImage:"film").font(.caption2).padding(8).background(Theme.a1,in:RoundedRectangle(cornerRadius:10))
                        ForEach(options.clips){clip in
                            HStack{
                                Image(systemName:clip.photo ? "photo":"film")
                                Text(clip.photo ? "Фото 3 с":"Видео")
                                Button{options.clips.removeAll{$0.id==clip.id}}label:{Image(systemName:"xmark.circle.fill")}
                            }.font(.caption2).padding(8).background(StoryUI.panel,in:RoundedRectangle(cornerRadius:10))
                        }
                    }
                }
            }
        }.sheet(isPresented:$expanded){
            VStack(alignment:.leading,spacing:10){
                HStack{Text("Параметры видео").font(.headline);Spacer();Button("Готово"){expanded=false}}.padding(.horizontal)
                ScrollView(.horizontal,showsIndicators:false){
                    HStack(spacing:6){
                        ForEach(Array(["Переходы","Скорость","Звук","Цвет","Текст","Обложка"].enumerated()),id:\.offset){i,t in
                            Button{withAnimation(reduced ? nil : .spring(response:0.3,dampingFraction:0.85)){tab=i}}label:{
                                Text(t).font(.caption.weight(.semibold)).padding(.horizontal,10).padding(.vertical,8).background(tab==i ? Theme.a1:StoryUI.panel,in:Capsule())
                            }.buttonStyle(.plain)
                        }
                    }
                }
                VStack(alignment:.leading,spacing:8){
                    switch tab {
                    case 0:
                        Text(String(format:"%.1f – %.1f с",options.start,end)).font(.caption.monospacedDigit())
                        Toggle("Плавные переходы",isOn:$options.fade).tint(Theme.a1).font(.caption)
                    case 1:
                        HStack{
                            ForEach([0.5,1.0,1.5,2.0],id:\.self){v in
                                Button{options.speed=v}label:{Text(String(format:"%g×",v)).font(.subheadline.bold()).frame(maxWidth:.infinity).padding(9).background(options.speed==v ? Theme.a1:StoryUI.panel,in:Capsule())}
                            }
                        }
                    case 2:
                        Text("Оригинальный звук").font(.caption);Slider(value:$options.volume,in:0...1).tint(Theme.a1)
                        Button(action:onMusic){Label(options.music==nil ? "Добавить музыку из файлов":"Заменить музыку",systemImage:"music.note").font(.subheadline.bold())}
                        if options.music != nil { Slider(value:$options.musicVolume,in:0...1).tint(Theme.a1);Button("Удалить музыку"){options.music=nil}.font(.caption).foregroundColor(.red) }
                    case 3:
                        Text("Яркость").font(.caption);Slider(value:$options.brightness,in:-0.35...0.35).tint(Theme.a1)
                        Text("Контраст").font(.caption);Slider(value:$options.contrast,in:0.6...1.5).tint(Theme.a1)
                        Text("Насыщенность").font(.caption);Slider(value:$options.saturation,in:0...1.8).tint(Theme.a1)
                    case 4:
                        Text("Добавляйте и редактируйте текст и стикеры прямо на холсте.").font(.caption).foregroundColor(.white.opacity(0.8))
                    default:
                        Text("Кадр обложки · "+String(format:"%.1f с",options.cover)).font(.caption)
                        Slider(value:$options.cover,in:0...max(0.1,(end-options.start)/options.speed)).tint(Theme.a1).onChange(of:options.cover){v in onSeek(options.start+v*options.speed)}
                    }
                }.padding(12).background(StoryUI.panel,in:RoundedRectangle(cornerRadius:18))
                    .id(tab).transition(.opacity)
                Spacer(minLength:0)
            }.padding(14).foregroundColor(.white).preferredColorScheme(.dark).presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
        }.foregroundColor(.white).font(.subheadline)
    }
}

enum StoryVideoExport {
    private static let canvas=CGSize(width:720,height:1280)
    static func render(source:URL,options o:StoryVideoOptions,muted:Bool) async throws -> URL {
        let composition=AVMutableComposition()
        guard let video=composition.addMutableTrack(withMediaType:.video,preferredTrackID:kCMPersistentTrackID_Invalid) else{throw StoryVideoError.export}
        let audio=composition.addMutableTrack(withMediaType:.audio,preferredTrackID:kCMPersistentTrackID_Invalid)
        var instructions:[AVMutableVideoCompositionInstruction]=[]
        var cursor=CMTime.zero
        var temporary:[URL]=[]
        defer {for u in temporary{try? FileManager.default.removeItem(at:u)}}
        for (index,clip) in ([StoryVideoClip(url:source,photo:false)]+o.clips).enumerated(){
            let url:URL
            if clip.photo {
                url=try await photoMovie(clip.url);temporary.append(url)
            }else{url=clip.url}
            let asset=AVURLAsset(url:url)
            let duration=try await asset.load(.duration)
            guard let sourceTrack=try await asset.loadTracks(withMediaType:.video).first,duration.seconds.isFinite,duration.seconds>0 else{throw StoryVideoError.export}
            let start=index==0 ? min(max(o.start,0),max(0,duration.seconds-0.1)):0
            let end=index==0 ? min(duration.seconds,max(start+0.1,o.end)):duration.seconds
            let range=CMTimeRange(start:CMTime(seconds:start,preferredTimescale:600),duration:CMTime(seconds:end-start,preferredTimescale:600))
            let scaled=CMTimeMultiplyByFloat64(range.duration,multiplier:1/max(o.speed,0.1))
            guard cursor.seconds+scaled.seconds<=60.01 else{throw StoryVideoError.invalidLength}
            try video.insertTimeRange(range,of:sourceTrack,at:cursor)
            if let audio,!muted,o.volume>0,let sourceAudio=try await asset.loadTracks(withMediaType:.audio).first {
                let ar=try await sourceAudio.load(.timeRange)
                let intersection=CMTimeRangeGetIntersection(range,otherRange:ar)
                if intersection.duration.seconds>0 {
                    let at=CMTimeAdd(cursor,CMTimeSubtract(intersection.start,range.start))
                    try audio.insertTimeRange(intersection,of:sourceAudio,at:at)
                }
            }
            if abs(o.speed-1)>0.001 {
                let inserted=CMTimeRange(start:cursor,duration:range.duration)
                video.scaleTimeRange(inserted,toDuration:scaled)
                if let audio,CMTimeCompare(audio.timeRange.end,cursor)>0 { audio.scaleTimeRange(inserted,toDuration:scaled) }
            }
            let natural=try await sourceTrack.load(.naturalSize)
            let transform=try await sourceTrack.load(.preferredTransform)
            let rect=CGRect(origin:.zero,size:natural).applying(transform)
            let sx=canvas.width/max(abs(rect.width),1),sy=canvas.height/max(abs(rect.height),1)
            let factor=(o.fillFrame ?? true) ? max(sx,sy):min(sx,sy)
            let fit=transform.concatenating(CGAffineTransform(translationX:-rect.minX,y:-rect.minY))
                .concatenating(CGAffineTransform(scaleX:factor,y:factor))
                .concatenating(CGAffineTransform(translationX:(canvas.width-abs(rect.width)*factor)/2,y:(canvas.height-abs(rect.height)*factor)/2))
            let instruction=AVMutableVideoCompositionInstruction()
            instruction.timeRange=CMTimeRange(start:cursor,duration:scaled)
            let layer=AVMutableVideoCompositionLayerInstruction(assetTrack:video)
            layer.setTransform(fit,at:cursor)
            if o.fade,scaled.seconds>0.5 {
                let fade=CMTime(seconds:0.18,preferredTimescale:600)
                layer.setOpacityRamp(fromStartOpacity:0,toEndOpacity:1,timeRange:CMTimeRange(start:cursor,duration:fade))
                layer.setOpacityRamp(fromStartOpacity:1,toEndOpacity:0,timeRange:CMTimeRange(start:CMTimeSubtract(CMTimeAdd(cursor,scaled),fade),duration:fade))
            }
            instruction.layerInstructions=[layer];instructions.append(instruction);cursor=CMTimeAdd(cursor,scaled)
        }
        guard cursor.seconds>0 else{throw StoryVideoError.export}
        var mixInputs:[AVMutableAudioMixInputParameters]=[]
        if let audio,!audio.segments.isEmpty{
            let params=AVMutableAudioMixInputParameters(track:audio);params.setVolume(muted ? 0:Float(o.volume),at:.zero);mixInputs.append(params)
        }
        if let musicURL=o.music {
            let musicAsset=AVURLAsset(url:musicURL)
            guard let src=try await musicAsset.loadTracks(withMediaType:.audio).first,
                  let bg=composition.addMutableTrack(withMediaType:.audio,preferredTrackID:kCMPersistentTrackID_Invalid) else{throw StoryVideoError.export}
            let range=try await src.load(.timeRange)
            guard range.duration.seconds>0 else{throw StoryVideoError.export}
            var time=CMTime.zero
            while CMTimeCompare(time,cursor)<0 {
                let part=CMTimeMinimum(range.duration,CMTimeSubtract(cursor,time))
                try bg.insertTimeRange(CMTimeRange(start:range.start,duration:part),of:src,at:time)
                time=CMTimeAdd(time,part)
            }
            let p=AVMutableAudioMixInputParameters(track:bg);p.setVolume(Float(o.musicVolume),at:.zero);mixInputs.append(p)
        }
        let vc=AVMutableVideoComposition()
        vc.renderSize=canvas;vc.frameDuration=CMTime(value:1,timescale:30);vc.instructions=instructions
        if !o.resolvedLayers.isEmpty {
            let parent=CALayer();parent.frame=CGRect(origin:.zero,size:canvas)
            let vl=CALayer();vl.frame=parent.bounds;parent.addSublayer(vl)
            let overlay=CALayer();overlay.frame=parent.bounds
            overlay.contents=StoryLayer.composite(o.resolvedLayers).cgImage
            overlay.contentsGravity = .resize
            parent.addSublayer(overlay)
            vc.animationTool=AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer:vl,in:parent)
        }
        let mix=AVMutableAudioMix();mix.inputParameters=mixInputs
        let first=try await export(composition,videoComposition:vc,audioMix:mix)
        if abs(o.brightness)>0.001 || abs(o.contrast-1)>0.001 || abs(o.saturation-1)>0.001{
            temporary.append(first)
            let asset=AVURLAsset(url:first)
            let filter=AVVideoComposition(asset:asset,applyingCIFiltersWithHandler:{ request in
                let source=request.sourceImage.clampedToExtent()
                let result=source.applyingFilter("CIColorControls",parameters:[kCIInputBrightnessKey:o.brightness,kCIInputContrastKey:o.contrast,kCIInputSaturationKey:o.saturation]).cropped(to:request.sourceImage.extent)
                request.finish(with:result,context:nil)
            })
            return try await export(asset,videoComposition:filter,audioMix:nil)
        }
        return first
    }
    private static func export(_ asset:AVAsset,videoComposition:AVVideoComposition?,audioMix:AVAudioMix?) async throws -> URL {
        guard let e=AVAssetExportSession(asset:asset,presetName:AVAssetExportPreset1280x720) else{throw StoryVideoError.export}
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("lumo-montage-\(UUID().uuidString).mov")
        e.outputURL=url;e.outputFileType = .mov;e.videoComposition=videoComposition;e.audioMix=audioMix;e.shouldOptimizeForNetworkUse=true
        await withCheckedContinuation{(c:CheckedContinuation<Void,Never>) in e.exportAsynchronously{c.resume()}}
        guard e.status == .completed else{try? FileManager.default.removeItem(at:url);throw e.error ?? StoryVideoError.export}
        return url
    }
    static func cover(_ url:URL,at:Double)->Data?{
        let asset=AVURLAsset(url:url)
        let g=AVAssetImageGenerator(asset:asset);g.appliesPreferredTrackTransform=true;g.maximumSize=CGSize(width:540,height:960)
        guard let cg=try? g.copyCGImage(at:CMTime(seconds:max(0,at),preferredTimescale:600),actualTime:nil) else{return nil}
        return UIImage(cgImage:cg).jpegData(compressionQuality:0.8)
    }
    private static func photoMovie(_ input:URL) async throws -> URL {
        guard let image=UIImage(contentsOfFile:input.path) else{throw StoryVideoError.export}
        let out=FileManager.default.temporaryDirectory.appendingPathComponent("lumo-still-\(UUID().uuidString).mp4")
        let writer=try AVAssetWriter(outputURL:out,fileType:.mp4)
        let inputTrack=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:720,AVVideoHeightKey:1280])
        let adaptor=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:inputTrack,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32ARGB,kCVPixelBufferWidthKey as String:720,kCVPixelBufferHeightKey as String:1280])
        guard writer.canAdd(inputTrack) else{throw StoryVideoError.export};writer.add(inputTrack)
        guard writer.startWriting() else{throw StoryVideoError.export};writer.startSession(atSourceTime:.zero)
        var pb:CVPixelBuffer?
        guard CVPixelBufferCreate(kCFAllocatorDefault,720,1280,kCVPixelFormatType_32ARGB,[kCVPixelBufferCGImageCompatibilityKey:true,kCVPixelBufferCGBitmapContextCompatibilityKey:true] as CFDictionary,&pb)==kCVReturnSuccess,let buffer=pb else{throw StoryVideoError.export}
        let fmt=UIGraphicsImageRendererFormat();fmt.scale=1
        let frame=UIGraphicsImageRenderer(size:canvas,format:fmt).image{ctx in
            UIColor.black.setFill();ctx.fill(CGRect(origin:.zero,size:canvas))
            let k=min(canvas.width/image.size.width,canvas.height/image.size.height)
            let w=image.size.width*k,h=image.size.height*k
            image.draw(in:CGRect(x:(canvas.width-w)/2,y:(canvas.height-h)/2,width:w,height:h))
        }
        CVPixelBufferLockBaseAddress(buffer,[])
        if let cg=frame.cgImage,let context=CGContext(data:CVPixelBufferGetBaseAddress(buffer),width:720,height:1280,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(buffer),space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipFirst.rawValue){context.draw(cg,in:CGRect(origin:.zero,size:canvas))}
        CVPixelBufferUnlockBaseAddress(buffer,[])
        for i in 0..<90 {
            while !inputTrack.isReadyForMoreMediaData {
                if writer.status != .writing {throw StoryVideoError.export}
                try await Task.sleep(nanoseconds:5_000_000)
            }
            guard adaptor.append(buffer,withPresentationTime:CMTime(value:Int64(i),timescale:30)) else{throw StoryVideoError.export}
        }
        inputTrack.markAsFinished()
        await withCheckedContinuation{(c:CheckedContinuation<Void,Never>) in writer.finishWriting{c.resume()}}
        guard writer.status == .completed else{throw StoryVideoError.export}
        return out
    }
}

struct StoryVideoDraft:Codable {
    var source:URL;var duration:Double;var options:StoryVideoOptions;var caption:String;var muted:Bool
    private static func folder(_ uid:String?)->URL? {
        guard let uid,let id=UUID(uuidString:uid),let base=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first else{return nil}
        return base.appendingPathComponent("StoryDrafts").appendingPathComponent(id.uuidString)
    }
    static func exists(_ uid:String?)->Bool {guard let dir=folder(uid) else{return false};return FileManager.default.fileExists(atPath:dir.appendingPathComponent("draft.json").path)}
    static func load(_ uid:String?)->Self?{guard let dir=folder(uid),let data=try? Data(contentsOf:dir.appendingPathComponent("draft.json")) else{return nil};return try? JSONDecoder().decode(Self.self,from:data)}
    static func remove(_ uid:String?){if let dir=folder(uid){try? FileManager.default.removeItem(at:dir)}}
    static func save(_ uid:String?,source:URL,duration:Double,options:StoryVideoOptions,caption:String,muted:Bool)throws{
        guard let final=folder(uid) else{throw StoryVideoError.export}
        let staging=final.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        let fm=FileManager.default
        try fm.createDirectory(at:staging,withIntermediateDirectories:true)
        do{
            func copy(_ url:URL,_ name:String)throws->URL{
                let filename=name+"."+url.pathExtension
                try fm.copyItem(at:url,to:staging.appendingPathComponent(filename))
                return final.appendingPathComponent(filename)
            }
            let sourceCopy=try copy(source,"source")
            var o=options
            for i in o.clips.indices{o.clips[i].url=try copy(o.clips[i].url,"clip-\(i)")}
            if let music=o.music{o.music=try copy(music,"music")}
            let draft=Self(source:sourceCopy,duration:duration,options:o,caption:caption,muted:muted)
            try JSONEncoder().encode(draft).write(to:staging.appendingPathComponent("draft.json"),options:.atomic)
            if fm.fileExists(atPath:final.path){_ = try fm.replaceItemAt(final,withItemAt:staging)}
            else{try fm.moveItem(at:staging,to:final)}
        }catch{try? fm.removeItem(at:staging);throw error}
    }
}

private struct StoryTrimStrip:View {
    @Binding var options:StoryVideoOptions
    let duration:Double
    let source:URL?
    let onSeek:(Double)->Void
    @State private var frames:[UIImage?]=Array(repeating:nil,count:8)
    @State private var cursor=0.0
    @State private var edge:Int?=nil
    private var total:Double{max(0.1,duration)}
    var body:some View {
        VStack(spacing:4){
            HStack{Text(String(format:"%.1f с",options.start));Spacer();Text(String(format:"%.1f с",max(0,min(total,options.end)-options.start)/options.speed));Spacer();Text(String(format:"%.1f с",min(total,options.end)))}.font(.caption2.monospacedDigit())
            GeometryReader{g in
                let w=max(1,g.size.width);let l=max(0,min(w,w*options.start/total));let r=max(l,min(w,w*options.end/total))
                ZStack(alignment:.leading){
                    HStack(spacing:0){ForEach(0..<8,id:\.self){i in Color(white:0.18).overlay{if let im=frames[i]{Image(uiImage:im).resizable().scaledToFill()}}.frame(width:w/8,height:34).clipped()}}
                    Rectangle().fill(.black.opacity(0.6)).frame(width:l)
                    Rectangle().fill(.black.opacity(0.6)).frame(width:w-r).offset(x:r)
                    RoundedRectangle(cornerRadius:5).strokeBorder(Theme.a1,lineWidth:2).frame(width:max(1,r-l)).offset(x:l)
                    ForEach(Array([l,r].enumerated()),id:\.offset){_,x in RoundedRectangle(cornerRadius:4).fill(Theme.a1).frame(width:12).overlay{Capsule().fill(.white).frame(width:2,height:16)}.offset(x:max(0,min(w-12,x-6)))}
                    Rectangle().fill(.white).frame(width:2).offset(x:max(0,min(w-2,w*cursor/total)))
                }.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0).onChanged{v in
                    if edge == nil {edge=abs(v.startLocation.x-l)<20 ? 0:abs(v.startLocation.x-r)<20 ? 1:2}
                    let t=Double(max(0,min(w,v.location.x))/w)*total
                    if edge==0{options.start=max(0,min(min(total,options.end)-0.1,t));cursor=options.start}
                    else if edge==1{options.end=min(total,max(options.start+0.1,t));cursor=options.end}
                    else{cursor=max(options.start,min(min(total,options.end),t))}
                    onSeek(cursor)
                }.onEnded{_ in edge=nil})
            }.frame(height:34).clipShape(RoundedRectangle(cornerRadius:8))
        }.padding(4).lumoGlass(RoundedRectangle(cornerRadius:12))
        .task(id:source){guard let source,duration>0 else{return};let d=duration
            frames=await Task.detached(priority:.utility){let gen=AVAssetImageGenerator(asset:AVURLAsset(url:source));gen.appliesPreferredTrackTransform=true;gen.maximumSize=CGSize(width:120,height:100);return (0..<8).map{i in (try? gen.copyCGImage(at:CMTime(seconds:d*(Double(i)+0.5)/8,preferredTimescale:600),actualTime:nil)).map{UIImage(cgImage:$0)}}}.value
        }
    }
}
