using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media.Imaging;
using Windows.Data.Pdf;
using Windows.Storage;
using Windows.Storage.Streams;
using static Lumo.UI.Actions;

namespace Lumo.UI;

internal static class Documents
{
    internal static async Task<bool> PreviewFile(string path,string name)
    {
        var ext=Path.GetExtension(path).ToLowerInvariant();
        if(ext is ".txt" or ".csv" or ".md" or ".json" or ".log"){
            await Run(async()=>{
                using var reader=File.OpenText(path);
                var buffer=new char[256*1024];
                var count=await reader.ReadBlockAsync(buffer,0,buffer.Length);
                var text=new string(buffer,0,count)+(reader.EndOfStream?"":"\n… Показано начало файла");
                await Show(name,T.Txt(text));
            });
            return true;
        }
        if(ext!=".pdf")return false;
        await Run(async()=>{
            var pdf=await PdfDocument.LoadFromFileAsync(await StorageFile.GetFileFromPathAsync(path));
            if(pdf.PageCount==0)return;
            uint index=0;
            var picture=new Image{MaxHeight=460};
            var label=T.Txt("");
            bool busy=false;
            async Task Page(int step)
            {
                if(busy)return;
                busy=true;
                try{
                    var target=(uint)Math.Clamp((long)index+step,0,(long)pdf.PageCount-1);
                    using var page=pdf.GetPage(target);
                    using var stream=new InMemoryRandomAccessStream();
                    var scale=1440/Math.Max(1,Math.Max(page.Size.Width,page.Size.Height));
                    await page.RenderToStreamAsync(stream,new PdfPageRenderOptions{DestinationWidth=(uint)Math.Max(1,page.Size.Width*scale),DestinationHeight=(uint)Math.Max(1,page.Size.Height*scale)});
                    stream.Seek(0);
                    var bitmap=new BitmapImage();await bitmap.SetSourceAsync(stream);
                    picture.Source=bitmap;index=target;label.Text=$"{index+1} из {pdf.PageCount}";
                }finally{busy=false;}
            }
            await Page(0);
            var nav=Stack(Btn(UiLanguage.Tr("Назад"),()=>Page(-1)),label,Btn("Далее",()=>Page(1)));
            nav.Orientation=Orientation.Horizontal;
            await Show(name,Stack(picture,nav));
        });
        return true;
    }
}
