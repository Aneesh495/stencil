package
{
    import stencil.geom.Point2D;
    import stencil.geom.Polygon2D;

    public class PolygonTranslationRegression
    {
        public function PolygonTranslationRegression()
        {
            // Independent rectangle and right-triangle formulas, exact integer coordinates.
            for each (var off:Number in [0, 1099511627776, -1099511627776])
            {
                var a:Array = [new Point2D(off, off), new Point2D(off+8, off),
                    new Point2D(off+8, off+4), new Point2D(off, off+4)];
                checkPolygon(a, 32, off+4, off+2, "rectangle");
                a.reverse();
                checkPolygon(a, -32, off+4, off+2, "reversed rectangle");
                var b:Array = [new Point2D(off, off), new Point2D(off+12, off), new Point2D(off, off+6)];
                checkPolygon(b, 36, off+4, off+2, "triangle");
                b.reverse();
                checkPolygon(b, -36, off+4, off+2, "reversed triangle");
            }
            trace("12 translated polygon area and centroid controls passed");
        }
        private function checkPolygon(points:Array, area:Number, cx:Number, cy:Number, label:String):void
        {
            var p:Polygon2D = new Polygon2D(points);
            if (p.signedArea() != area)
                throw new Error(label + " signed area: " + p.signedArea() + " expected " + area);
            var c:Point2D = p.centroid();
            if (Math.abs(c.x-cx) > 0.0001 || Math.abs(c.y-cy) > 0.0001)
                throw new Error(label + " centroid: " + c.x + "," + c.y);
        }
    }
}
