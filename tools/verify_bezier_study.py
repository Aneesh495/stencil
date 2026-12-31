"""Independently verify native Bézier receipt against literal de Casteljau samples."""
import math
from pathlib import Path
import sys

CURVES = (((0,0),(1,0),(2,0)), ((0,0),(12,0),(2,0)),
          ((0,0),(0,12),(12,0),(0,0)), ((-3,1),(4,9),(12,-4),(14,8)))
TOLS = (0.25,0.05,0.01)


def point(controls,t):
    layer = list(controls)
    while len(layer)>1:
        layer = [((1-t)*a[0]+t*b[0], (1-t)*a[1]+t*b[1])
                 for a,b in zip(layer,layer[1:])]
    return layer[0]


def distance(p,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]
    q=dx*dx+dy*dy
    t=0 if not q else max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/q))
    return math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dy)


def verify(text):
    reports, points = {}, {}
    for line in text.splitlines():
        fields=line.split("|")
        if fields[0] not in ("BEZIER","POINT"):
            raise ValueError(f"unexpected native record: {line}")
        key=(int(fields[1]),float(fields[2]))
        if key not in {(i,t) for i in range(len(CURVES)) for t in TOLS}:
            raise ValueError("unknown fixture")
        if fields[0]=="BEZIER":
            if len(fields)!=8 or key in reports: raise ValueError("duplicate or malformed report")
            reports[key]=(int(fields[3]),float(fields[4]),float(fields[5]),float(fields[6]),int(fields[7]))
        else:
            if len(fields)!=6: raise ValueError("malformed point")
            items=points.setdefault(key,[])
            if int(fields[3])!=len(items): raise ValueError("point order")
            items.append((float(fields[4]),float(fields[5])))
    if len(reports)!=12 or set(reports)!=set(points): raise ValueError("missing fixture")
    sample_count=0
    for (i,t),(segments,deviation,lower,upper,leaves) in reports.items():
        poly=points[i,t]
        if (segments<1 or leaves<1 or len(poly)!=segments+1 or
            not all(map(math.isfinite,(deviation,lower,upper))) or
            not all(math.isfinite(v) for p in poly for v in p) or
            not 0<=deviation<=t or not 0<=lower<=upper or upper-lower>t+1e-9 or
            poly[0]!=CURVES[i][0] or poly[-1]!=CURVES[i][-1]):
            raise ValueError("invalid enclosure receipt")
        for k in range(513):
            p=point(CURVES[i],k/512)
            if min(distance(p,a,b) for a,b in zip(poly,poly[1:])) > t+1e-8:
                raise ValueError("curve sample outside native approximation")
            sample_count+=1
        samples=[point(CURVES[i],k/8192) for k in range(8193)]
        length=sum(math.dist(a,b) for a,b in zip(samples,samples[1:]))
        if not lower-1e-5<=length<=upper+1e-5:
            raise ValueError("dense length outside native enclosure")
    return len(reports),sample_count,sum(len(p) for p in points.values())


if __name__=="__main__":
    print("Independent Bézier receipt:",verify(Path(sys.argv[1]).read_text()))
