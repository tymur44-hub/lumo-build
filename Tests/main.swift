import Foundation
guard railLoad("Data/rail.bin")==1 else {fatalError("network missing")}
let stations=try JSONDecoder().decode([Station].self,from:Data(contentsOf:URL(fileURLWithPath:"Data/stations.json")))
func nearest(_ lat:Double,_ lon:Double)->Station {
    let p=Point(lat:lat,lon:lon)
    return stations.min{distanceM($0.point,p)<distanceM($1.point,p)}!
}
for (a,b) in [(nearest(55.77883,37.65372),nearest(59.93,30.36)),(nearest(55.774,37.656),nearest(55.788,49.10)),(nearest(55.77883,37.65372),nearest(56.835,35.891))] {
    print(a.name,b.name)
    precondition(a.name==(b.name.contains("Казань") ? "Москва-Пассажирская-Казанская":"Москва-Пассажирская"))
    if let r=Route.build(a,b,stations) {
        print(r.length,r.stops.count,r.line.count)
        precondition(distanceM(r.at(0),a.point)<900 && distanceM(r.at(r.length),b.point)<900)
        let m=r.length/2
        let hit=matchGPS(r.line,r.s,Int32(r.line.count),r.at(m),10,r.heading(m),m-15,1,15)
        precondition(abs(hit.meters-m)<20)
    } else { fatalError("unreachable") }
}
