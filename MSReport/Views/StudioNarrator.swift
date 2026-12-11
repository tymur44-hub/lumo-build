import SwiftUI
import AVFoundation

/// Synthesize locally with the highest-quality installed Russian voice.
/// Render to a temporary CAF, then use AVAudioPlayer's hardware volume ramp for a true fade.
@MainActor
final class StudioNarrator: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = StudioNarrator()
    static let enabledKey = "ms.voice.enabled"
    static let voiceKey = "ms.voice.identifier"
    private let synthesizer=AVSpeechSynthesizer()
    private var player:AVAudioPlayer?
    private var job:RenderJob?
    private var playingURL:URL?
    private var generation=UUID()
    @Published private(set) var speaking=false
    @Published private(set) var preparing=false

    static var enabled:Bool { UserDefaults.standard.object(forKey:enabledKey) as? Bool ?? true }
    static var voices:[AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter{$0.language.lowercased().hasPrefix("ru")}
            .sorted{ a,b in a.quality.rawValue == b.quality.rawValue ? a.name < b.name : a.quality.rawValue > b.quality.rawValue }
    }
    private var voice:AVSpeechSynthesisVoice? {
        let id=UserDefaults.standard.string(forKey:Self.voiceKey) ?? ""
        return Self.voices.first{$0.identifier==id} ?? Self.voices.first ?? AVSpeechSynthesisVoice(language:"ru-RU")
    }
    func speak(_ text:String){
        guard Self.enabled,!text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else{return}
        stop(immediate:true)
        let token=UUID();generation=token;preparing=true
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("ms-voice-"+token.uuidString+".caf")
        let render=RenderJob(url:url);job=render
        let utterance=AVSpeechUtterance(string:String(text.prefix(6500)))
        utterance.voice=voice
        let preference = UserDefaults.standard.string(forKey: MS2Local.key("speech.rate")) ?? "Обычная"
        let multiplier: Float = preference == "Медленная" ? 0.80 : preference == "Быстрая" ? 1.10 : 0.94
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * multiplier
        utterance.pitchMultiplier=1.0
        utterance.volume=1.0
        utterance.preUtteranceDelay=0.03
        synthesizer.write(utterance){[weak self] buffer in
            guard let pcm=buffer as? AVAudioPCMBuffer else{return}
            if let ready=render.consume(pcm) {
                DispatchQueue.main.async{
                    guard let self,self.generation==token else {render.cancel();return}
                    self.preparing=false;self.job=nil
                    guard ready,Self.enabled else {render.cancel();return}
                    self.play(url)
                }
            }
        }
    }
    private func play(_ url:URL){
        do{
            let session=AVAudioSession.sharedInstance()
            try session.setCategory(.playback,mode:.spokenAudio,options:[.duckOthers])
            try session.setActive(true)
            let p=try AVAudioPlayer(contentsOf:url);p.delegate=self;p.prepareToPlay();p.volume=1
            player=p;playingURL=url
            speaking=p.play()
            if !speaking {cleanup(p)}
        }catch{try? FileManager.default.removeItem(at:url);speaking=false}
    }
    func stop(immediate:Bool=false){
        generation=UUID();job?.cancel();job=nil;preparing=false
        if synthesizer.isSpeaking{synthesizer.stopSpeaking(at:.immediate)}
        guard let p=player else {speaking=false;return}
        if immediate || !p.isPlaying {cleanup(p);return}
        p.setVolume(0,fadeDuration:0.22)
        Task { @MainActor [weak self,weak p] in
            try? await Task.sleep(nanoseconds:240_000_000)
            guard let self,let p,self.player === p else{return}
            self.cleanup(p)
        }
    }
    private func cleanup(_ p:AVAudioPlayer){
        guard player === p else{return}
        p.stop();player=nil;speaking=false
        if let url=playingURL{try? FileManager.default.removeItem(at:url)}
        playingURL=nil
        try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
    }
    nonisolated func audioPlayerDidFinishPlaying(_ player:AVAudioPlayer,successfully flag:Bool){
        Task{@MainActor in self.cleanup(player)}
    }
    nonisolated func audioPlayerDecodeErrorDidOccur(_ player:AVAudioPlayer,error:Error?){
        Task{@MainActor in self.cleanup(player)}
    }
    private final class RenderJob: @unchecked Sendable {
        let url:URL
        let lock=NSLock()
        var file:AVAudioFile?
        var done=false
        init(url:URL){self.url=url}
        /// nil = more buffers, true = complete, false = failed
        func consume(_ pcm:AVAudioPCMBuffer)->Bool?{
            lock.lock();defer{lock.unlock()}
            guard !done else{return nil}
            if pcm.frameLength==0{
                let ok=file != nil
                file=nil;done=true;return ok
            }
            do {
                if file==nil{file=try AVAudioFile(forWriting:url,settings:pcm.format.settings,commonFormat:pcm.format.commonFormat,interleaved:pcm.format.isInterleaved)}
                try file?.write(from:pcm)
                return nil
            }catch{file=nil;done=true;try? FileManager.default.removeItem(at:url);return false}
        }
        func cancel(){
            lock.lock();defer{lock.unlock()}
            done=true;file=nil;try? FileManager.default.removeItem(at:url)
        }
    }
}

struct WorkspaceVoiceSettings:View {
    @AppStorage(StudioNarrator.enabledKey) private var enabled=true
    @AppStorage(StudioNarrator.voiceKey) private var voice=""
    @ObservedObject private var narrator=StudioNarrator.shared
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            Toggle("Озвучивать Intelligence",isOn:$enabled).tint(Theme.gold)
            Picker("Русский голос",selection:$voice){
                Text("Автоматически · лучший доступный").tag("")
                ForEach(StudioNarrator.voices,id:\.identifier){v in
                    Text(v.name + (v.quality == .premium ? " · премиум" : v.quality == .enhanced ? " · улучшенный" : " · стандартный")).tag(v.identifier)
                }
            }
            Button{
                if narrator.speaking || narrator.preparing{narrator.stop()}else{narrator.speak("Здравствуйте! Я ваш персональный бизнес-аналитик. Давайте вместе разберём показатели вашей организации.")}
            }label:{Label(narrator.speaking || narrator.preparing ? "Остановить":"Прослушать голос",systemImage:narrator.speaking || narrator.preparing ? "stop.circle":"speaker.wave.2")}
            .buttonStyle(GhostButtonStyle()).disabled(!enabled)
            Text("Для более естественной речи загрузите улучшенный или премиальный русский голос в Настройки iPhone → Универсальный доступ → Устный контент → Голоса. Голос работает на устройстве.").font(.caption).foregroundStyle(.secondary)
        }.onChange(of:enabled){_,value in if !value{narrator.stop()}}
         .onChange(of:voice){_,_ in narrator.stop()}
         .onDisappear{narrator.stop()}
    }
}
