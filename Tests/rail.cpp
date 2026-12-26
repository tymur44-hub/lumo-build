#include "../Core/Rail.h"
#include <cassert>
#include <cstdio>
#include <cmath>
int main(){
 uint32_t h[]={6,5},e[]={0,1,1,1,2,2,0,3,4,3,2,0,4,5,0};
 float p[]={0,0,0,.01,0,.02,.03,.01,.1,.1,.1,.11};
 FILE* f=fopen("test.bin","wb");assert(f);
 fwrite(h,1,sizeof h,f);fwrite(p,1,sizeof p,f);fwrite(e,1,sizeof e,f);fclose(f);
 assert(railLoad("test.bin"));remove("test.bin");
 Point a{},b{0,.02},line[10];
 assert(railPath(a,b,line,10)==3&&line[1].lat==0);
 assert(railPath(a,{.1,.11},line,10)==0);
 assert(railPath(b,a,line,10)==3);
 Segment box[10];assert(railBox({-.01,-.01},{.2,.2},box,10)==5);
 double s[]={0,1112,2224};
 auto fix=[&](Point p,double acc,double prev){return matchGPS(line,s,3,p,acc,270,prev,1,20);};
 assert(fabs(fix({.0001,.015},10,-1).meters-556)<1);
 assert(fix({0,.001},10,0).meters<0);
 assert(fix({0,.01},120,-1).meters<0);
 assert(fix({.01,.01},5,-1).meters<0);
 assert(fix({0,.0149},5,550).meters>550);
 puts("rail tests passed");
}
