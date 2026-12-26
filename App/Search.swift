import SwiftUI
import Speech
import AVFoundation
import UniformTypeIdentifiers

final class Dictation:ObservableObject {
    private let engine=AVAudioEngine()
    private var task:SFSpeechRecognitionTask?
    @Published var text=""
    @Published var problem=""
    @Published var listening=false
    func stop(){
        if listening {engine.stop();engine.inputNode.removeTap(onBus:0)}
        task?.cancel();task=nil;listening=false
        try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
    }
    func start(){
        if listening {stop();return}
        SFSpeechRecognizer.requestAuthorization{ permission in
            guard permission == .authorized else {DispatchQueue.main.async{self.problem="Разрешите распознавание речи в настройках."};return}
            AVAudioApplication.requestRecordPermission{allowed in
                DispatchQueue.main.async{
                    guard allowed,let r=SFSpeechRecognizer(locale:Locale(identifier:"ru-RU")),r.isAvailable else {self.problem="Микрофон или распознавание недоступны.";return}
                    guard !self.listening else{return}
                    do {
                        let session=AVAudioSession.sharedInstance()
                        try session.setCategory(.playAndRecord,mode:.measurement,options:[.defaultToSpeaker,.duckOthers])
                        try session.setActive(true)
                        let req=SFSpeechAudioBufferRecognitionRequest()
                        let node=self.engine.inputNode
                        let format=node.outputFormat(forBus:0)
                        guard format.channelCount>0,format.sampleRate>0 else {self.problem="Нет аудиовхода";return}
                        node.installTap(onBus:0,bufferSize:1024,format:format){b,_ in req.append(b)}
                        self.listening=true
                        try self.engine.start()
                        self.task=r.recognitionTask(with:req){ result,error in
                            DispatchQueue.main.async{
                                if let result {self.text=result.bestTranscription.formattedString}
                                if result?.isFinal==true || error != nil {self.stop()}
                            }
                        }
                    }catch{self.stop();self.problem="Не удалось начать запись."}
                }
            }
        }
    }
}

struct SearchList:View {
    @ObservedObject var e:Engine
    let kind:Panel
    let voice:Bool
    @StateObject private var mic=Dictation()
    @State private var found=[Station]()
    @FocusState private var focus:Bool
    var body:some View {
        List {
            if kind == .search || kind == .origin {
                HStack{
                    TextField("Название или код станции",text:$mic.text).focused($focus).autocorrectionDisabled()
                    Button{mic.start()}label:{Image(systemName:mic.listening ? "stop.circle.fill":"mic.fill")}.buttonStyle(.borderless)
                }
                if !mic.problem.isEmpty {Text(mic.problem).font(.caption)}
            }
            if kind == .near && e.raw==nil {Button("Определить местоположение"){e.locate()}}
            if found.isEmpty {Text(e.stations.isEmpty ? "Загрузка сети…":(kind == .favorites ? "Добавьте станцию звёздочкой":"Нет подходящих станций")).foregroundStyle(.secondary)}
            ForEach(found){s in
                HStack(spacing:12){
                    Image(systemName:s.major ? "tram.fill":"circle.circle.fill").foregroundStyle(Color.crimson)
                    Button{
                        if kind == .origin {e.origin=s;e.panel = .plan}
                        else {e.selected=s;e.panel = .station}
                    }label:{
                        VStack(alignment:.leading,spacing:4){
                            Text(s.display).font(.headline)
                            Text((s.major ? "Станция":"Остановочный пункт")+(e.raw.map{" · "+km(distanceM($0,s.point))} ?? "")).font(.caption).foregroundStyle(.secondary)
                            if !s.aliases.trimmingCharacters(in:.whitespaces).isEmpty {Text(s.aliases).font(.caption2).lineLimit(1).foregroundStyle(.secondary)}
                        }.frame(maxWidth:.infinity,alignment:.leading)
                    }.foregroundStyle(.primary)
                    Button{e.toggle(s)}label:{Image(systemName:e.favorites.contains(s.id) ? "star.fill":"star")}.foregroundStyle(.orange)
                }.buttonStyle(.borderless)
            }
        }.task(id:"\(mic.text)|\(e.stations.count)|\(e.raw?.lat ?? 0)|\(e.favorites.count)"){
            try? await Task.sleep(for:.milliseconds(130))
            guard !Task.isCancelled else{return}
            let q=mic.text.lowercased().replacingOccurrences(of:"ё",with:"е").split(separator:" ").map(String.init)
            let all=e.stations,stars=e.favorites,p=e.raw,mode=kind
            let results=await Task.detached {
                let arr=all.filter{ s in
                    if mode == .favorites {return stars.contains(s.id)}
                    if mode == .near {return p != nil}
                    if q.isEmpty {return s.major}
                    let key=s.search
                    return q.allSatisfy{key.contains($0) || ($0.count>5 && key.contains(String($0.dropLast(2))))}
                }
                if let p,q.isEmpty {return Array(arr.map{(distanceM($0.point,p),$0)}.sorted{$0.0<$1.0}.prefix(80).map{$0.1})}
                return Array(arr.sorted{$0.name<$1.name}.prefix(100))
            }.value
            if !Task.isCancelled {found=results}
        }.onAppear{
            if kind == .near && e.raw==nil {e.locate()}
            if voice {mic.start()}else{focus=true}
        }.onDisappear{mic.stop()}
    }
}
