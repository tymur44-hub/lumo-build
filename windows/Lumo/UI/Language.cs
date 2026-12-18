using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using System.Text.Json;

namespace Lumo.UI;

internal static class UiLanguage
{
    static string code=Prefs.Get("lm_lang")??"ru";
    static Dictionary<string,string> translations=Load();
    static Dictionary<string,string> Load()
    {
        var table=new Dictionary<string,string>();
        if(code is not ("en" or "tt"))return table;
        try{
            foreach(var line in File.ReadLines(Path.Combine(AppContext.BaseDirectory,"Assets",code+".strings"))){
                var parts=line.Trim().TrimEnd(';').Split(" = ",2);
                if(parts.Length!=2)continue;
                try{
                    var key=JsonSerializer.Deserialize<string>(parts[0]);
                    var value=JsonSerializer.Deserialize<string>(parts[1]);
                    if(key!=null && value!=null)table[key]=value;
                }catch(JsonException){}
            }
        }catch(IOException){}
        return table;
    }

    public static string Tr(string label)=>translations.GetValueOrDefault(label,label);
    public static Task<UIElement> Panel(ShellView shell)
    {
        var page=Actions.Stack(T.Txt(Tr("Язык интерфейса"),18,T.Text,true));
        foreach(var (key,title) in new[]{("ru","Русский"),("en","English"),("tt","Татарча")}){
            page.Children.Add(Actions.Link((key==code?"✓  ":"")+title,()=>{
                code=key;Prefs.Set("lm_lang",key);translations=Load();
                shell.CloseSettings();shell.ShowSettings("language");
            }));
        }
        page.Children.Add(T.Txt(Tr("Часть подписей пока доступна только на русском."),13,T.Muted));
        return Task.FromResult<UIElement>(page);
    }
}
