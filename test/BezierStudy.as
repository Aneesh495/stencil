package
{
    import stencil.geom.Bezier2D;
    import stencil.geom.Point2D;

    public class BezierStudy
    {
        public function BezierStudy()
        {
            var curves:Array = [
                Bezier2D.quadratic(new Point2D(0,0), new Point2D(1,0), new Point2D(2,0)),
                Bezier2D.quadratic(new Point2D(0,0), new Point2D(12,0), new Point2D(2,0)),
                Bezier2D.cubic(new Point2D(0,0), new Point2D(0,12), new Point2D(12,0), new Point2D(0,0)),
                Bezier2D.cubic(new Point2D(-3,1), new Point2D(4,9), new Point2D(12,-4), new Point2D(14,8))
            ];
            for (var i:int=0; i<curves.length; i++)
            {
                var c:Bezier2D=curves[i] as Bezier2D;
                for each(var t:Number in [0.25, 0.05, 0.01]) {
                    var p:Object=c.flattenBounded(t);
                    var a:Object=c.arcLengthBounded(t);
                    if(p.status!="bounded" || a.status!="bounded") throw new Error("fixture not bounded");
                    trace("BEZIER|"+i+"|"+t+"|"+p.segments+"|"+p.maxDeviation+"|"+a.lower+"|"+a.upper+"|"+a.segments);
                    for (var k:int=0;k<p.points.length;k++) {
                        var point:Point2D=p.points[k] as Point2D;
                        trace("POINT|"+i+"|"+t+"|"+k+"|"+point.x+"|"+point.y);
                    }
                }
            }
        }
    }
}
