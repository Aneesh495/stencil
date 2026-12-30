package
{
    import stencil.geom.Point2D;
    import stencil.geom.Bezier2D;

    public class BezierBoundsRegression
    {
        public function BezierBoundsRegression()
        {
            var cases:Array = [
                Bezier2D.quadratic(new Point2D(0,0), new Point2D(1,0), new Point2D(2,0)),
                Bezier2D.quadratic(new Point2D(0,0), new Point2D(12,0), new Point2D(2,0)),
                Bezier2D.cubic(new Point2D(0,0), new Point2D(0,12), new Point2D(12,0), new Point2D(0,0)),
                Bezier2D.cubic(new Point2D(-3,1), new Point2D(4,9), new Point2D(12,-4), new Point2D(14,8))
            ];
            for each (var c:Bezier2D in cases) {
                for each (var tol:Number in [0.25, 0.05, 0.01]) {
                    var flat:Object = c.flattenBounded(tol);
                    if (flat.status != "bounded" || flat.maxDeviation > tol || flat.segments != flat.points.length-1)
                        throw new Error("bounded flatten result invalid");
                    for (var i:int=0; i<=512; i++) {
                        var pt:Point2D = c.pointAt(i/512);
                        var best:Number = Number.POSITIVE_INFINITY;
                        for(var j:int=0; j<flat.points.length-1; j++)
                            best=Math.min(best, distance(pt, flat.points[j], flat.points[j+1]));
                        if (best > tol+1e-9) throw new Error("independent sample exceeds chord tolerance");
                    }
                    var length:Object = c.arcLengthBounded(tol);
                    if(length.status != "bounded" || length.upper-length.lower > tol+1e-9)
                        throw new Error("bounded arc length result invalid");
                    var sampled:Number=0;
                    var last:Point2D=c.pointAt(0);
                    for(var k:int=1;k<=8192;k++){
                        var q:Point2D=c.pointAt(k/8192);
                        sampled+=last.distanceTo(q);
                        last=q;
                    }
                    if(sampled < length.lower-1e-5 || sampled > length.upper+1e-5)
                        throw new Error("independent dense length outside enclosure");
                }
            }
            var straightCurve:Bezier2D=cases[0] as Bezier2D;
            var straight:Object=straightCurve.arcLengthBounded(0.001);
            if(straight.lower!=2 || straight.upper!=2) throw new Error("straight length");
            var curve:Bezier2D=cases[2] as Bezier2D;
            if(curve.flattenBounded(0.01,0).status!="unresolved" ||
               curve.flattenBounded(0.01,16,1).points!=null ||
               curve.arcLengthBounded(0.001,0).status!="unresolved" ||
               curve.arcLengthBounded(0.001,16,1).status!="unresolved")
                throw new Error("bounded exhaustion falsely certified");
            trace("12 independent flatten and length enclosure cases, 6156 dense point checks, 98304 length segments and 4 exhaustion controls passed");
        }
        private function distance(p:Point2D,a:Point2D,b:Point2D):Number
        {
            var dx:Number=b.x-a.x,dy:Number=b.y-a.y;
            var den:Number=dx*dx+dy*dy;
            var t:Number=den==0?0:Math.max(0,Math.min(1,((p.x-a.x)*dx+(p.y-a.y)*dy)/den));
            var ex:Number=p.x-a.x-t*dx,ey:Number=p.y-a.y-t*dy;
            return Math.sqrt(ex*ex+ey*ey);
        }
    }
}
