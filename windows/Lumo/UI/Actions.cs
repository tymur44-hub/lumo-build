using Lumo.Core;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Windows.Storage.Pickers;

namespace Lumo.UI;

internal static class Actions
{
    internal static StackPanel Stack(params UIElement[] children)
    {
        var p = new StackPanel { Spacing = 10 };
        foreach (var child in children) p.Children.Add(child);
        return p;
    }

    internal static async Task Run(Func<Task> work)
    {
        try { await work(); }
        catch (ApiError e) { Store.Say(e.Message); }
        catch (OperationCanceledException) { }
        catch { Store.Say("Не удалось выполнить действие. Проверьте подключение и повторите попытку"); }
    }

    internal static Button Btn(string title, Func<Task> work)
    {
        var b = new Button { Content = T.Txt(title, 14, T.Text, true), HorizontalAlignment = HorizontalAlignment.Stretch,
            CornerRadius = new CornerRadius(16), Padding = new Thickness(14,11,14,11), BorderThickness = new Thickness(0) };
        T.Fill(b, T.B(0x15FFFFFF), T.B(0x24FFFFFF));
        b.Click += async (_, _) => { b.IsEnabled = false; try { await Run(work); } finally { b.IsEnabled = true; } };
        return b;
    }

    internal static Button Link(string title, Action action) => Btn(title, () => { action(); return Task.CompletedTask; });
    internal static Task<ContentDialogResult> Show(string title, UIElement content, string ok = "", string close = "Закрыть") =>
        new Sheet { Title = title, Content = content, PrimaryButtonText = ok, CloseButtonText = close, Width = 480 }.ShowAsync();
    internal static async Task<bool> Ask(string title, UIElement content, string ok = "Сохранить") =>
        await Show(title, content, ok, "Отмена") == ContentDialogResult.Primary;
    internal static Task<JsonNode?> Rpc(string name, params (string, object?)[] args) => Api.Rpc(name,J.O(args));
    internal static async Task Save(string name, params (string, object?)[] args)
    {
        await Rpc(name, args);
        Store.Say("Сохранено");
    }
    internal static ComboBox Choice(string title, params string[] labels)
    {
        var c = new ComboBox { Header = title, HorizontalAlignment = HorizontalAlignment.Stretch };
        foreach (var label in labels) c.Items.Add(label);
        c.SelectedIndex = 0;
        return c;
    }

    internal static async Task<Windows.Storage.StorageFile?> Pick(params string[] types)
    {
        var picker = new FileOpenPicker();
        WinRT.Interop.InitializeWithWindow.Initialize(picker, App.Win!.Hwnd);
        foreach (var type in types) picker.FileTypeFilter.Add(type);
        return await picker.PickSingleFileAsync();
    }

    internal static async Task<string> Upload(Windows.Storage.StorageFile file)
    {
        var bytes = await File.ReadAllBytesAsync(file.Path);
        return await Api.Upload(bytes, file.FileType.TrimStart('.'), file.ContentType);
    }

    internal static async Task<List<string>?> ChoosePeople(string title, IEnumerable<string> selected, bool multiple = true)
    {
        var ids = (await Store.ContactIds()).Concat(Store.Chats.Where(c=>c.IsPrivate && !c.PeerBot && c.PeerId!=null)
            .Select(c=>c.PeerId!)).Concat(selected).Where(id=>id!=Store.MyId).Distinct().ToList();
        await Store.LoadProfiles(ids);
        var chosen = selected.ToHashSet();
        var search = new TextBox { PlaceholderText = "Поиск по имени" };
        var list = new StackPanel();
        void Refresh()
        {
            list.Children.Clear();
            foreach (var id in ids)
            {
                var person = Store.Profiles.GetValueOrDefault(id);
                var label = Store.Aliases.GetValueOrDefault(id) ?? person?.Name ?? id;
                if (!label.Contains(search.Text,StringComparison.CurrentCultureIgnoreCase)) continue;
                var box = new CheckBox { Content = label, IsChecked = chosen.Contains(id) };
                box.Click += (_,_) =>
                {
                    if (box.IsChecked == true) { if (!multiple) chosen.Clear(); chosen.Add(id); }
                    else chosen.Remove(id);
                    if (!multiple) Refresh();
                };
                list.Children.Add(box);
            }
        }
        search.TextChanged += (_,_)=>Refresh();
        Refresh();
        return await Ask(title, Stack(search,list), "Выбрать") ? chosen.ToList() : null;
    }
}
