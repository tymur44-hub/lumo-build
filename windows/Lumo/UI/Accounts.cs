using Lumo.Core;
using System.Diagnostics;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using static Lumo.UI.Actions;

namespace Lumo.UI;

static class Accounts
{
    static string Slots => Path.Combine(Prefs.Root,"accounts");

    public static IEnumerable<(string Slot,string Name)> Others()
    {
        var dirs = new List<string> { Prefs.Root };
        if (Directory.Exists(Slots)) dirs.AddRange(Directory.GetDirectories(Slots).Where(d => Guid.TryParseExact(Path.GetFileName(d),"N",out _)));
        foreach (var dir in dirs.Where(d=>d!=Prefs.Dir))
        {
            string? name;
            try { name = JsonNode.Parse(File.ReadAllText(Path.Combine(dir,"prefs.json"))).Str("slot_name"); }
            catch { continue; }
            if (!string.IsNullOrEmpty(name)) yield return (dir==Prefs.Root ? "" : Path.GetFileName(dir),name);
        }
    }

    public static Task<UIElement> Panel()
    {
        var p=Stack(T.Txt("У каждого аккаунта свои чаты, ключи и настройки. При переключении Люмо перезапустится.",13,T.Muted));
        if (Store.Me is {} me) p.Children.Add(T.Txt("●  "+me.Name,17,T.Ok,true));
        var others=Others().ToList();
        foreach (var entry in others) p.Children.Add(Btn(entry.Name,()=>Switch(entry.Slot,entry.Name)));
        if (Store.MyId!=null){
            var limit=Store.Me?.Premium==true?3:1;
            if(others.Count+1<limit)p.Children.Add(Btn("Добавить аккаунт",()=>Switch(Guid.NewGuid().ToString("N"),"Новый аккаунт")));
            else p.Children.Add(T.Txt(limit==3?"Подключено 3 аккаунта":"С Premium можно подключить до 3 аккаунтов.",13,T.Muted));
        }
        return Task.FromResult<UIElement>(p);
    }

    static async Task Switch(string id,string label)
    {
        if (CallHost.I?.State!=null || Store.Demo) { Store.Say("Завершите звонок перед переключением"); return; }
        if (!await Ask(label,T.Txt("Люмо перезапустится. Текущий аккаунт останется на компьютере."),"Продолжить")) return;
        var path = Path.Combine(Prefs.Root,"active-slot");
        var old = File.Exists(path) ? File.ReadAllText(path) : "";
        Directory.CreateDirectory(Prefs.Root);
        File.WriteAllText(path,id);
        try {
            if (Process.Start(new ProcessStartInfo(Environment.ProcessPath!) {UseShellExecute=true})==null) throw new IOException();
            Application.Current.Exit();
        } catch { File.WriteAllText(path,old); throw; }
    }
}
