#include "Rail.h"
#include <algorithm>
#include <cmath>
#include <fstream>
#include <queue>
#include <unordered_map>
#include <vector>
using namespace std;
namespace {
constexpr double rad=3.141592653589793/180,unit=111195;
struct Node {float lat,lon; operator Point()const{return {lat,lon};}};
struct Edge {uint32_t a,b,flags;};
struct Link {int to,next;float cost;};
vector<Node> nodes;
vector<Edge> edges;
vector<int> head;
vector<Link> adj;
unordered_map<int,vector<int>> grid;
int cell(double x){return floor(x*20);}
int key(int y,int x){return y*10000+x;}
template<class F> void visit(Point lo,Point hi,F f){
 for(int y=cell(lo.lat);y<=cell(hi.lat);++y)
 for(int x=cell(lo.lon);x<=cell(hi.lon);++x){
  auto it=grid.find(key(y,x));
  if(it!=grid.end()) for(int i:it->second)if(!f(i))return;
 }
}
vector<pair<double,int>> closeNodes(Point p){
 vector<pair<double,int>> out;
 visit({p.lat-.012,p.lon-.08},{p.lat+.012,p.lon+.08},[&](int i){
   double d=distanceM(nodes[i],p);
   if(d<900)out.emplace_back(d,i);
   return true;
 });
 sort(out.begin(),out.end());
 if(out.size()>24)out.resize(24);
 return out;
}
}
double distanceM(Point a,Point b){
 double y=sin((a.lat-b.lat)*rad/2),x=sin((a.lon-b.lon)*rad/2);
 return 12742000*asin(sqrt(min(1.,y*y+x*x*cos(a.lat*rad)*cos(b.lat*rad))));
}
// Load once before publishing the read-only network.
int railLoad(const char* path){
 ifstream in(path,ios::binary);
 uint32_t n,m;
 if(!in.read((char*)&n,4)||!in.read((char*)&m,4)||!n||!m||n>15000000||m>16000000)return 0;
 nodes.resize(n); edges.resize(m);
 if(!in.read((char*)nodes.data(),n*sizeof(Node))||!in.read((char*)edges.data(),m*sizeof(Edge)))return 0;
 head.assign(n,-1); adj.clear(); grid.clear(); adj.reserve(2*m);
 auto link=[](int a,int b,float d){adj.push_back({b,head[a],d});head[a]=int(adj.size())-1;};
 for(auto e:edges){
  if(e.a>=n||e.b>=n)return 0;
  float d=distanceM(nodes[e.a],nodes[e.b]);
  link(e.a,e.b,d);link(e.b,e.a,d);
 }
 for(uint32_t i=0;i<n;++i)if(head[i]>=0)grid[key(cell(nodes[i].lat),cell(nodes[i].lon))].push_back(i);
 return 1;
}
int railBox(Point lo,Point hi,Segment* out,int cap){
 int count=0;
 visit(lo,hi,[&](int i){
  for(int j=head[i];j>=0;j=adj[j].next)if(!(j&1)){
   if(count>=cap)return false;
   auto e=edges[j/2];out[count++]={nodes[e.a],nodes[e.b],int(e.flags)};
  }
  return true;
 });
 return count;
}
// Multi-source Dijkstra. Walking offsets are penalised but never drawn.
int railPath(Point a,Point b,Point* out,int cap){
 auto starts=closeNodes(a),ends=closeNodes(b);
 if(starts.empty()||ends.empty())return 0;
 using Entry=pair<double,int>;
 priority_queue<Entry,vector<Entry>,greater<Entry>> q;
 vector<double> d(nodes.size(),1e30);
 vector<int> prev(nodes.size(),-1);
 unordered_map<int,double> targets;
 for(auto s:starts){d[s.second]=s.first*4;q.emplace(s.first*4,s.second);}
 for(auto t:ends)targets[t.second]=t.first*4;
 double best=1e30;int end=-1;
 while(!q.empty()){
  auto [cost,i]=q.top();q.pop();
  if(cost>=best)break;
  if(cost>d[i])continue;
  auto t=targets.find(i);
  if(t!=targets.end()&&cost+t->second<best){best=cost+t->second;end=i;}
  for(int j=head[i];j>=0;j=adj[j].next){
   auto l=adj[j]; double nd=cost+l.cost;
   if(nd<d[l.to]){d[l.to]=nd;prev[l.to]=i;q.emplace(nd,l.to);}
  }
 }
 int n=0;
 for(int i=end;i>=0;i=prev[i]){if(n==cap)return 0;out[n++]=nodes[i];}
 reverse(out,out+n);return n<2?0:n;
}
Fix matchGPS(const Point *line,const double *s,int n,Point gps,double acc,double course,double prior,double dt,double v){
 Fix hit={-1,0,0,gps};double best=1e30;
 if(acc<0||acc>100||dt<0||!isfinite(acc))return hit;
 double xscale=unit*cos(gps.lat*rad);
 for(int i=1;i<n;i++){
  if(prior>=0&&(s[i]<prior-100-acc||s[i-1]>prior+110*dt+100+acc))continue;
  Point a=line[i-1],b=line[i];
  double x=(b.lon-a.lon)*xscale,y=(b.lat-a.lat)*unit;
  double u=(gps.lon-a.lon)*xscale,w=(gps.lat-a.lat)*unit;
  if(x*x+y*y<.001)continue;
  double t=clamp((u*x+w*y)/(x*x+y*y),0.,1.);
  double err=hypot(u-x*t,w-y*t),m=s[i-1]+t*(s[i]-s[i-1]);
  if(err>max(45.,acc*2))continue;
  if(prior>=0&&(m<prior-60-acc||m>prior+110*dt+60+acc))continue;
  double heading=atan2(x,y)/rad;
  double score=err;
  if(course>=0&&v>3)score+=25*(1-cos((heading-course)*rad));
  if(prior>=0&&dt<45)score+=.16*abs(m-prior-max(0.,v)*dt);
  if(score<best){
   best=score;hit={m,err,heading,{a.lat+t*(b.lat-a.lat),a.lon+t*(b.lon-a.lon)}};
  }
 }
 return hit;
}
