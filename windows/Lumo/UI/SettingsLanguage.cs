using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace Lumo.UI;

public sealed partial class SettingsPage
{
    Task<UIElement> LanguagePanel()
    {
        var stack=new StackPanel {Spacing=12};
        foreach(var (code,title) in new[]{("ru","Русский"),("en","English"),("tt","Татарча")}){
            var row=new RadioButton {Content=title, GroupName="languages", IsChecked=(Prefs.Get("lm_lang")??"ru")==code};
            row.Checked+=(_,_)=>{
                if(Prefs.Get("lm_lang")==code)return;
                Prefs.Set("lm_lang",code);
                shell.CloseSettings();shell.ShowSettings("language");
            };
            stack.Children.Add(row);
        }
        stack.Children.Add(T.Txt(Tr("Настройки изменятся сразу. Вкладки обновятся после перезапуска. Часть подписей доступна только на русском."),13,T.Muted));
        return Task.FromResult<UIElement>(stack);
    }
    internal static string Tr(string label) {
        if(!translations.TryGetValue(label,out var v))return label;
        return Prefs.Get("lm_lang") switch {"tt"=>v.Tatar,"en"=>v.English,_=>label};
    }
    static readonly Dictionary<string,(string English,string Tatar)> translations=new(){
        ["Настройки изменятся сразу. Вкладки обновятся после перезапуска. Часть подписей доступна только на русском."]=("Settings change immediately. Restart for tab labels. Some labels are only in Russian.","Көйләүләр шунда ук үзгәрә. Бүлек исемнәре яңадан ачкач үзгәрә. Кайбер язулар русча гына."),
        ["Капсулы времени"]=("Time capsules","Вакыт капсулалары"),
        ["Огоньки"]=("Streaks","Утлар"),
        ["Мои подарки"]=("My gifts","Бүләкләрем"),
        ["Аккаунты"]=("Accounts","Аккаунтлар"),
        ["Недавние звонки"]=("Recent calls","Соңгы шалтыратулар"),
        ["О Lumo"]=("About Lumo","Lumo турында"),
        ["Кошелёк"]=("Wallet","Капчык"),
        ["Мой профиль"]=("My profile","Минем профиль"),
        ["Изменить профиль"]=("Edit profile","Профильне үзгәртү"),
        ["Данные и память"]=("Data and storage","Мәгълүмат һәм хәтер"),
        ["Выйти из аккаунта"]=("Sign out","Аккаунттан чыгу"),
        ["Оформление"]=("Appearance","Бизәлеш"),
        ["Уведомления и звуки"]=("Notifications and sounds","Хәбәрнамәләр һәм тавышлар"),
        ["Конфиденциальность"]=("Privacy","Хосусыйлык"),
        ["Устройства"]=("Devices","Җайланмалар"),
        ["Язык"]=("Language","Тел"),
        ["Избранное"]=("Saved Messages","Сайланганнар"),
        ["Изменить"]=("Edit","Үзгәртү"),
        ["Подарки"]=("Gifts","Бүләкләр"),
        ["QR-код"]=("QR code","QR-код"),
        ["Контакты"]=("Contacts","Контактлар"),
        ["Звонки"]=("Calls","Шалтыратулар"),
        ["Чаты"]=("Chats","Чатлар"),
        ["Профиль"]=("Profile","Профиль"),
        ["Настройки"]=("Settings","Көйләүләр")
    };
}
