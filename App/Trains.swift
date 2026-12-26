import SwiftUI
import PDFKit
import Vision
import UniformTypeIdentifiers

struct Run:Codable,Identifiable {
    struct Call:Codable {
        let name:String
        let arrival:String
        let departure:String
    }
    let number:String
    let name:String
    let date:String
    let source:String
    let stops:[Call]
    var id:String {number+date+name}
}
struct Trains:View {
    @ObservedObject var e:Engine
    @State private var document=false
    @State private var feed=false
    @State private var loading=false
    @State private var number=""
    @State private var departure=""
    @State private var coach=""
    @State private var seat=""
    @State private var from=""
    @State private var to=""
    @State private var runs=[Run]()
    @State private var review=false
    var matches:[Run] {
        runs.filter { run in
            let key = [run.name,run.number,run.date].joined(separator:" ")
            return number.isEmpty || key.localizedCaseInsensitiveContains(number)
        }
    }
    func row(_ run:Run)->some View {
        let title = "№ \(run.number) · \(run.name) · \(run.date)"
        return DisclosureGroup(title) {
            Text(run.source).font(.caption)
            ForEach(Array(run.stops.indices),id:\.self) { i in
                let stop=run.stops[i]
                LabeledContent(stop.name,value:"\(stop.arrival) — \(stop.departure)")
            }
            Button("Выбрать конечные станции"){select(run.stops.first?.name ?? "",run.stops.last?.name ?? "")}
        }
    }
    var body:some View {
        List {
            Section {
                Button("Распознать билет из PDF или фото"){feed=false;document=true}
                Button("Открыть файл расписаний JSON"){feed=true;document=true}
                if loading {ProgressView()}
            }footer:{Text("Распознавание выполняется на устройстве. Документ не сохраняется. Онлайн-источник рейсов и координат не подключён.")}
            if review {
                Section("Проверьте распознанные поля"){
                    TextField("Номер поезда",text:$number)
                    TextField("Дата",text:$departure)
                    TextField("Вагон",text:$coach)
                    TextField("Место",text:$seat)
                    TextField("Откуда",text:$from)
                    TextField("Куда",text:$to)
                    Button("Перейти к маршруту"){select(from,to)}
                }
            }
            if !runs.isEmpty {
                Section("Загруженное расписание"){
                    TextField("Номер, название или дата",text:$number)
                    ForEach(matches) { run in row(run) }
                }
            }
            Button("Выбрать станции вручную"){e.panel = .plan}
        }.fileImporter(isPresented:$document,allowedContentTypes:feed ? [.json]:[.pdf,.image]){result in
            guard let url=try? result.get() else{return}
            let isFeed=feed
            loading=true
            DispatchQueue.global(qos:.userInitiated).async {
                let scoped=url.startAccessingSecurityScopedResource()
                defer {if scoped{url.stopAccessingSecurityScopedResource()};DispatchQueue.main.async{loading=false}}
                do {
                    let bytes=try Data(contentsOf:url)
                    if isFeed {
                        let decoded=try JSONDecoder().decode([Run].self,from:bytes).filter{$0.stops.count>=2}
                        DispatchQueue.main.async{runs=decoded;number="";if runs.isEmpty{e.error="Нет рейсов в файле."}}
                        return
                    }
                    var text=""
                    if let pdf=PDFDocument(data:bytes) {
                        text=pdf.string ?? ""
                        if text.count<20,let image=pdf.page(at:0)?.thumbnail(of:CGSize(width:1800,height:2400),for:.mediaBox).cgImage {text=try recognize(image)}
                    }else if let image=UIImage(data:bytes)?.cgImage {text=try recognize(image)}
                    let value=text
                    DispatchQueue.main.async{parse(value)}
                } catch {DispatchQueue.main.async{e.error="Не удалось прочитать файл. Проверьте формат."}}
            }
        }
    }
    func recognize(_ image:CGImage)throws->String {
        let req=VNRecognizeTextRequest()
        req.recognitionLevel = .accurate;req.recognitionLanguages=["ru-RU","en-US"]
        try VNImageRequestHandler(cgImage:image,options:[:]).perform([req])
        return (req.results ?? []).compactMap{$0.topCandidates(1).first?.string}.joined(separator:"\n")
    }
    func parse(_ value:String){
        func field(_ pattern:String)->String {
            guard let regex=try? NSRegularExpression(pattern:pattern,options:.caseInsensitive),
                  let match=regex.firstMatch(in:value,range:NSRange(value.startIndex...,in:value)),let r=Range(match.range(at:1),in:value) else{return ""}
            return String(value[r])
        }
        number=field(#"\b(\d{3,4}[А-ЯA-Z])\b"#)
        departure=field(#"(\d\d[./]\d\d[./]\d{2,4})"#)
        coach=field(#"вагон\s*№?\s*(\d{1,2})"#)
        seat=field(#"место\s*№?\s*(\d{1,3})"#)
        let lines=value.components(separatedBy:.newlines).map{$0.lowercased().trimmingCharacters(in:.whitespaces)}
        let names=Set(e.stations.map{$0.name.lowercased()})
        let candidates=lines.filter{names.contains($0)}
        from=candidates.first ?? "";to=candidates.count>1 ? candidates[1]:"";review=true
    }
    func select(_ a:String,_ b:String){
        func lookup(_ name:String)->Station? {
            let hits=e.stations.filter{$0.name.lowercased()==name.lowercased()}
            return hits.count==1 ? hits[0]:nil
        }
        e.origin=lookup(a);e.dest=lookup(b);e.panel = .plan
    }
}
