import Foundation

struct Station: Codable, Identifiable, Hashable {
    let name: String
    let lat,lon: Double
    let major: Bool
    let aliases: String
    var point: Point { Point(lat:lat,lon:lon) }
    var id: String { "\(name)|\(lat)|\(lon)" }
    var display:String {
        if aliases.contains("Moscow Leningradsky") {return "Москва · Ленинградский вокзал"}
        if aliases.contains("Moscow Belorussky") {return "Москва · Белорусский вокзал"}
        if name=="Санкт-Петербург-Главный" {return "Санкт-Петербург · Московский вокзал"}
        return name.replacingOccurrences(of:"Москва-Пассажирская-",with:"Москва · ")
    }
    var search: String { (display+" "+name+" "+aliases).lowercased().replacingOccurrences(of:"ё",with:"е") }
}

struct Pin: Codable {
    var lat,lon: Double
    init(_ p: Point) { lat=p.lat; lon=p.lon }
    var p: Point { Point(lat:lat,lon:lon) }
}

struct Stop: Codable, Identifiable {
    var station: Station
    var m: Double
    var id: String { station.id }
}

struct Route {
    let line: [Point]
    let s: [Double]
    let stops: [Stop]
    var length: Double { s.last ?? 0 }
    var title: String { (stops.first?.station.name ?? "")+" → "+(stops.last?.station.name ?? "") }
    func index(_ m:Double) -> Int {
        var l=0,h=s.count-1
        while h-l>1 {
            let k=(h+l)/2
            if s[k]<=m { l=k } else { h=k }
        }
        return l
    }
    func at(_ m:Double) -> Point {
        let i=index(m), a=line[i], b=line[i+1]
        let t=max(0,min(1,(m-s[i])/max(0.001,s[i+1]-s[i])))
        return Point(lat:a.lat+(b.lat-a.lat)*t,lon:a.lon+(b.lon-a.lon)*t)
    }
    func heading(_ m:Double) -> Double {
        let a=at(m-12), b=at(m+22)
        return atan2((b.lon-a.lon)*cos(a.lat * .pi/180),b.lat-a.lat)*180 / .pi
    }
    static func build(_ from:Station,_ to:Station,_ stations:[Station]) -> Route? {
        var buffer=[Point](repeating:Point(),count:250000)
        let n=Int(railPath(from.point,to.point,&buffer,250000))
        guard n>1 else {return nil}
        let line=Array(buffer.prefix(n))
        var s=[0.0], cells=[Int:[Int]]()
        func key(_ x:Int,_ y:Int)->Int { x*100000+y }
        for i in 1..<n {
            let a=line[i-1],b=line[i]
            s.append(s[i-1]+distanceM(a,b))
            let x=Int(a.lat*100),y=Int(a.lon*100)
            let steps=max(1,abs(Int(b.lat*100)-x),abs(Int(b.lon*100)-y))
            for j in 0..<steps {
                cells[key(x+(Int(b.lat*100)-x)*j/steps,y+(Int(b.lon*100)-y)*j/steps),default:[]].append(i)
            }
        }
        let length=s[n-1]
        guard length>10 else {return nil}
        var stops=[Stop(station:from,m:0),Stop(station:to,m:length)]
        for st in stations where st != from && st != to {
            let x=Int(st.lat*100),y=Int(st.lon*100)
            var error=250.0,offset=0.0
            for u in x-1...x+1 {
                for v in y-2...y+2 {
                    guard let ids=cells[key(u,v)] else {continue}
                    for i in ids {
                        let f=matchGPS([line[i-1],line[i]],[s[i-1],s[i]],2,st.point,100,-1,-1,0,0)
                        if f.meters>=0 && f.error<error {error=f.error;offset=f.meters}
                    }
                }
            }
            if offset>300 && length-offset>300 {stops.append(Stop(station:st,m:offset))}
        }
        return Route(line:line,s:s,stops:stops.sorted{$0.m<$1.m})
    }
}
struct Sample: Codable {
    var pos:Pin
    var time:Date
    var speed:Double?
    var height:Double?
    var distance:Double
}
struct Trip: Codable,Identifiable {
    var id=UUID()
    var start=Date()
    var title:String
    var track=[Sample]()
    var stations=[Station]()
    var total:Double {track.last?.distance ?? 0}
    var peak:Double {track.compactMap{$0.speed}.max() ?? 0}
    var seconds:Double {max(0,(track.last?.time ?? start).timeIntervalSince(start))}
    func export(gpx:Bool)->URL? {
        let url=FileManager.default.temporaryDirectory.appendingPathComponent(id.uuidString+(gpx ? ".gpx":".csv"))
        let fmt=ISO8601DateFormatter()
        var body=gpx ? "<?xml version=\"1.0\"?><gpx version=\"1.1\" creator=\"Rail\" xmlns=\"http://www.topografix.com/GPX/1/1\"><trk><trkseg>":"utc,lat,lon,mps,meters\n"
        for t in track {
            let utc=fmt.string(from:t.time)
            let speed=t.speed.map{String($0)} ?? ""
            body += gpx ? "<trkpt lat=\"\(t.pos.lat)\" lon=\"\(t.pos.lon)\"><time>\(utc)</time></trkpt>":"\(utc),\(t.pos.lat),\(t.pos.lon),\(speed),\(t.distance)\n"
        }
        if gpx {body+="</trkseg></trk></gpx>"}
        do {try body.write(to:url,atomically:true,encoding:.utf8);return url} catch {return nil}
    }
}
