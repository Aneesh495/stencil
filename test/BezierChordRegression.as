package
{
    import stencil.geom.Bezier2D;
    import stencil.geom.Point2D;

    public class BezierChordRegression
    {
        public function BezierChordRegression()
        {
            for each (var shift:Number in [0, 1099511627776, -1099511627776])
            {
                var a:Point2D = new Point2D(shift, shift);
                var end:Point2D = new Point2D(shift+2, shift);
                var closed:Bezier2D = Bezier2D.cubic(a, a, new Point2D(shift, shift+12), a);
                if (closed.isFlat(0.25)) throw new Error("closed cubic lost its second control");
                checkExcursion(closed, shift, 0.25, "closed");
                var outside:Bezier2D = Bezier2D.quadratic(a, new Point2D(shift+12, shift), end);
                if (outside.isFlat(0.25)) throw new Error("collinear overshoot treated as a flat segment");
                checkExcursion(outside, shift, 0.25, "overshoot");
                var inside:Bezier2D = Bezier2D.quadratic(a, new Point2D(shift+1, shift), end);
                if (!inside.isFlat(0.0001) || inside.flatten(0.0001).length != 2)
                    throw new Error("monotone straight segment unnecessarily subdivided");
                var offAxis:Bezier2D = Bezier2D.quadratic(a, new Point2D(shift+1, shift+1), end);
                if (offAxis.isFlat(0.25) || !offAxis.isFlat(1.0))
                    throw new Error("translated chord distance disagreement");
            }
            trace("12 closed, collinear and translated Bezier chord controls passed");
        }

        private function checkExcursion(curve:Bezier2D, shift:Number, tolerance:Number, label:String):void
        {
            var pts:Array = curve.flatten(tolerance);
            if (pts.length < 3) throw new Error(label + " flattened to endpoints");
            var maximum:Number = 0;
            for each (var p:Point2D in pts)
                maximum = Math.max(maximum, Math.abs(p.x-shift), Math.abs(p.y-shift));
            var actual:Point2D = curve.pointAt(0.5);
            var expected:Number = Math.max(Math.abs(actual.x-shift), Math.abs(actual.y-shift));
            if (maximum + tolerance < expected) throw new Error(label + " polyline missed excursion");
        }
    }
}
