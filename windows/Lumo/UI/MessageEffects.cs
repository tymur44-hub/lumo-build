using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Animation;

namespace Lumo.UI;

static class MessageEffects
{
    internal static readonly string[] All={"👍","👎","❤️","🔥","🎉","💩","😍","🤩","🥳","💯","👏","😂","😢","😡"};
    internal static void Display(Grid chat,string emoji)
    {
        if(!new Windows.UI.ViewManagement.UISettings().AnimationsEnabled)return;
        var layer=new Canvas{IsHitTestVisible=false};
        Grid.SetRow(layer,2);chat.Children.Add(layer);
        var animation=new Storyboard();
        for(int i=0;i<14;i++){
            var face=T.Txt(emoji,22+Random.Shared.Next(22));
            var motion=new TranslateTransform();
            face.RenderTransform=motion;
            Canvas.SetLeft(face,Math.Max(0,chat.ActualWidth-82));
            Canvas.SetTop(face,Math.Max(0,chat.ActualHeight-235));
            layer.Children.Add(face);
            var delay=TimeSpan.FromMilliseconds(i*25);
            void Move(DependencyObject target,string path,double value)
            {
                var a=new DoubleAnimation{BeginTime=delay,To=value,Duration=TimeSpan.FromMilliseconds(1050)};
                Storyboard.SetTarget(a,target);
                Storyboard.SetTargetProperty(a,path);animation.Children.Add(a);
            }
            Move(motion,"X",-Random.Shared.NextDouble()*Math.Min(380,Math.Max(0,chat.ActualWidth-100)));
            Move(motion,"Y",-Random.Shared.NextDouble()*Math.Min(390,Math.Max(0,chat.ActualHeight-245)));
            Move(face,"Opacity",0);
        }
        animation.Completed+=(_,_)=>chat.Children.Remove(layer);
        animation.Begin();
    }
}
