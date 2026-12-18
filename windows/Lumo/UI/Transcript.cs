using Lumo.Core;
using System.Speech.Recognition;
using Windows.Media.MediaProperties;
using Windows.Media.Transcoding;
using Windows.Storage;
using static Lumo.UI.Actions;

namespace Lumo.UI;

internal static class Transcript
{
    internal static async Task Read(Message m)
    {
        if(m.MediaUrl==null)return;
        var owner=Store.MyId;
        var voices=SpeechRecognitionEngine.InstalledRecognizers().ToArray();
        if(voices.Length==0){Store.Say("Установите компонент распознавания речи в настройках языка Windows");return;}
        var pick=Choice("Язык записи",voices.Select(x=>x.Culture.NativeName).ToArray());
        if(!await Ask("Распознать речь на компьютере",pick,"Начать"))return;
        var recognizer=voices[pick.SelectedIndex];
        var source=await Media.Cached(m.MediaUrl,null,m.Parts);
        if(source==null){Store.Say("Не удалось загрузить запись");return;}
        var path=Path.Combine(Path.GetTempPath(),Guid.NewGuid().ToString("N")+".wav");
        try{
            using(File.Create(path)){}
            var file=await StorageFile.GetFileFromPathAsync(source);
            var wav=await StorageFile.GetFileFromPathAsync(path);
            var profile=MediaEncodingProfile.CreateWav(AudioEncodingQuality.Low);
            profile.Audio=AudioEncodingProperties.CreatePcm(16000,1,16);
            var converter=new MediaTranscoder();
            var prepared=await converter.PrepareFileTranscodeAsync(file,wav,profile);
            if(!prepared.CanTranscode){Store.Say("Формат записи не поддерживается Windows");return;}
            Store.Say("Распознаём речь…");
            await prepared.TranscodeAsync();
            var result=await Task.Run(()=>{
                using var engine=new SpeechRecognitionEngine(recognizer);
                engine.LoadGrammar(new DictationGrammar());
                engine.SetInputToWaveFile(path);
                var parts=new List<string>();
                while(engine.Recognize(TimeSpan.FromSeconds(15)) is RecognitionResult segment)
                    if(!string.IsNullOrWhiteSpace(segment.Text))parts.Add(segment.Text);
                return string.Join(" ",parts);
            });
            if(Store.MyId==owner)await Show("Расшифровка",T.Txt(result==""?"Не удалось разобрать речь":result));
        }finally{try{File.Delete(path);}catch(IOException){}}
    }
}
