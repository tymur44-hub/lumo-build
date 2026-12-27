#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$tmp/address-tests.swift" <<'PY'
import sys,pathlib
s=pathlib.Path('VeloApp/NativeCore.swift').read_text()
a=s.index('struct LocationResult:');b=s.index('private struct GuestAddressDraft:',a)
header='''import Foundation
struct VeloError:LocalizedError {let message:String;var errorDescription:String?{message}}
struct Point:Equatable,Codable {let lat:Double;let lon:Double;init(_ a:Double,_ b:Double){lat=a;lon=b};var valid:Bool{lat.isFinite && lon.isFinite};func distance(_ p:Point)->Double{hypot(lat-p.lat,lon-p.lon)*100000}}
struct City {let name:String;let bbox:[Double];let center:Point;func includes(_ p:Point)->Bool{bbox[0]<=p.lon && p.lon<=bbox[2] && bbox[1]<=p.lat && p.lat<=bbox[3]}}
'''
tests='''
let exact=LocationResult(name:"Арбат, 8",caption:"Москва",point:Point(55.752,37.601),street:"улица Арбат",house:"8")
let other=LocationResult(name:"Арбат, 18",caption:"Москва",point:Point(55.752,37.602),street:"Арбат",house:"18")
let wrong=LocationResult(name:"Арбат, 8",caption:"Москва",point:Point(55.764,37.601),street:"Арбат",house:"8")
let street=LocationResult(name:"Арбат",caption:"Москва",point:Point(55.75,37.60),street:"Арбат",house:nil)
precondition(AddressSearch.exact("Москва, ул. Арбат, 8",exact))
precondition(AddressSearch.exact("Арбат 8",exact))
precondition(!AddressSearch.exact("Арбат 18",exact))
precondition(AddressSearch.uniqueExact("Арбат 8",[other,exact])?.point==exact.point)
precondition(AddressSearch.uniqueExact("Арбат 8",[exact,wrong])==nil)
precondition(AddressSearch.uniqueExact("Арбат",[street,exact])==nil)
let building=LocationResult(name:"Тверская, 12 с1",caption:"Москва",point:Point(55.76,37.6),street:"Тверская улица",house:"12 с1")
precondition(AddressSearch.exact("Тверская, 12 строение 1",building))
precondition(VeloMapsConfig.transientStatus(404) && VeloMapsConfig.transientStatus(503))
precondition(!VeloMapsConfig.transientStatus(400) && !VeloMapsConfig.transientStatus(422))
precondition(VeloMapsConfig.transientError(URLError(.timedOut)))
precondition(!VeloMapsConfig.transientError(URLError(.cancelled)))
print("Address matching: exact house, variants, ambiguous and street-only fixtures passed")
'''
cfg=s[s.index('enum VeloMapsConfig {'):s.index('struct MappedEntrance:')]
pathlib.Path(sys.argv[1]).write_text(header+cfg+s[a:b]+tests)
PY
xcrun swift "$tmp/address-tests.swift"
