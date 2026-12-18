// The parent owns stdin. EOF also stops the tunnel if Lumo crashes.
package main

import (
 "bufio"
 "crypto/aes"
 "crypto/cipher"
 _ "embed"
 "encoding/base64"
 "encoding/json"
 "fmt"
 "io"
 "net"
 "os"
 "regexp"
 "strconv"
 "strings"

 "github.com/xtls/xray-core/core"
 _ "github.com/xtls/xray-core/main/distro/all"
)

//go:embed Fast.kt
var mobile string

type object = map[string]any
type request struct {
 Password string
 MediaKey string
 Nodes []object
}

func decode(s string) []byte {
 b,err:=base64.StdEncoding.DecodeString(s)
 if err!=nil {panic("invalid profile encoding")}
 return b
}

func profile(name string) object {
 source:=strings.ReplaceAll(mobile,"\r","")
 field:=func(prefix string)string{return strings.SplitN(strings.SplitN(source,prefix,2)[1],"\n\n",2)[0]}
 quoted:=regexp.MustCompile(`"([A-Za-z0-9+/=]+)"`)
 masks:=regexp.MustCompile(`-?[0-9]+`).FindAllString(strings.Split(field("val km ="),"\n")[0],-1)
 var key []byte
 for i,p:=range quoted.FindAllStringSubmatch(strings.Split(field("val kp ="),"\n")[0],-1){
  n,_:=strconv.Atoi(masks[i])
  for _,v:=range decode(p[1]){key=append(key,v^byte(n))}
 }
 var encoded strings.Builder
 for _,p:=range quoted.FindAllStringSubmatch(field("val "+name+" ="),-1){encoded.WriteString(p[1])}
 raw:=decode(encoded.String())
 block,err:=aes.NewCipher(key);if err!=nil {panic("invalid key")}
 gcm,_:=cipher.NewGCM(block)
 data,err:=gcm.Open(nil,raw[:12],raw[12:],nil)
 if err!=nil{panic("invalid profile")}
 var cfg object
 if json.Unmarshal(data,&cfg)!=nil{panic("invalid config")}
 return cfg
}

func start(name string,r request)(*core.Instance,int){
 cfg:=profile(name)
 l,err:=net.Listen("tcp4","127.0.0.1:0");if err!=nil{return nil,0}
 port:=l.Addr().(*net.TCPAddr).Port
 l.Close()
 cfg["log"]=object{"loglevel":"none"}
 cfg["inbounds"]=[]object{{"listen":"127.0.0.1","port":port,"protocol":"socks","tag":"socks","settings":object{"auth":"password","accounts":[]object{{"user":"lumo","pass":r.Password}}}}}
 // Mobile balancer-main selects every outbound with the rt prefix.
 outs:=cfg["outbounds"].([]any)
 for i,node:=range r.Nodes{
  if node==nil || (node["protocol"]!="vless" && node["protocol"]!="hysteria" && node["protocol"]!="trojan") {continue}
  node["tag"]=fmt.Sprintf("rt-cloud-%d",i)
  outs=append(outs,node)
 }
 cfg["outbounds"]=outs
 data,err:=json.Marshal(cfg);if err!=nil{return nil,0}
 server,err:=core.StartInstance("json",data)
 if err!=nil{return nil,0}
 return server,port
}

func main(){
 input:=bufio.NewReader(os.Stdin)
 check:=len(os.Args)==2 && os.Args[1]=="--check"
 var r request
 if check {r.Password="build-test"} else {
  line,err:=input.ReadBytes('\n')
  if err!=nil || json.Unmarshal(line,&r)!=nil || len(r.MediaKey)<32 || len(r.Password)<32 {os.Exit(1)}
 }
 for _,name:=range []string{"bd","bd0"}{
  server,port:=start(name,r)
  if server==nil{continue}
  defer server.Close()
  if check{return}
  listener,err:=serveMedia(port,r)
  if err!=nil{os.Exit(1)}
  defer listener.Close()
  fmt.Println(port,listener.Addr().(*net.TCPAddr).Port)
  io.Copy(io.Discard,input)
  return
 }
 os.Exit(1)
}
