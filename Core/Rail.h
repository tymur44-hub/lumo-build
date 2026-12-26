#pragma once
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { double lat,lon; } Point;
typedef struct { Point a,b; int flags; } Segment;
typedef struct { double meters,error,heading; Point p; } Fix;
int railLoad(const char *file);
int railBox(Point low, Point high, Segment *result, int cap);
int railPath(Point start, Point end, Point *result, int cap);
double distanceM(Point a,Point b);
Fix matchGPS(const Point *line,const double *offset,int n,Point gps,double accuracy,double course,double prior,double elapsed,double speed);
#ifdef __cplusplus
}
#endif
