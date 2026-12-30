package
{
    import stencil.core.MathUtil;
    import stencil.geom.Vector2D;

    public class QuadraticRegression
    {
        public function QuadraticRegression()
        {
            var results:Array = MathUtil.solveQuadratic(1, 1e16, 1);
            check(results.length == 2 && results[0] == -1e16 &&
                  Math.abs(results[1] / -1e-16 - 1) < 1e-12, "positive b small root");
            results = MathUtil.solveQuadratic(1, -1e16, 1);
            check(results.length == 2 && results[1] == 1e16 &&
                  Math.abs(results[0] / 1e-16 - 1) < 1e-12, "negative b small root");
            results = MathUtil.solveQuadratic(1, -3, 2);
            check(results.length == 2 && results[0] == 1 && results[1] == 2, "ordinary roots");
            results = MathUtil.solveQuadratic(-1, 3, -2);
            check(results.length == 2 && results[0] == 2 && results[1] == 1, "negative leading coefficient order");
            results = MathUtil.solveQuadratic(1, 2, 1);
            check(results.length == 1 && results[0] == -1, "repeated root");
            results = MathUtil.solveQuadratic(0, 2, -4);
            check(results.length == 1 && results[0] == 2, "linear root");
            check(MathUtil.solveQuadratic(1, 0, 1).length == 0, "no real roots");
            results = MathUtil.solveQuadratic(1, 3, 0);
            check(results.length == 2 && results[0] == -3 && results[1] == 0, "zero root");
            trace("8 quadratic regression controls passed");
            check(MathUtil.hypot(3e200, -4e200) / 5e200 > 1 - 1e-12 &&
                  MathUtil.hypot(3e200, -4e200) / 5e200 < 1 + 1e-12, "large finite norm");
            check(MathUtil.hypot(3e-200, 4e-200) / 5e-200 > 1 - 1e-12 &&
                  MathUtil.hypot(3e-200, 4e-200) / 5e-200 < 1 + 1e-12, "tiny finite norm");
            check(MathUtil.hypot(0, 0) == 0 &&
                  MathUtil.hypot(Number.MIN_VALUE, 0) == Number.MIN_VALUE, "zero and subnormal");
            trace("3 scaled norm regression controls passed");
            check(MathUtil.lerp(-1e308, 1e308, 0) == -1e308, "left endpoint");
            check(MathUtil.lerp(-1e308, 1e308, 1) == 1e308, "right endpoint");
            check(MathUtil.lerp(-1e308, 1e308, 0.5) == 0, "opposite midpoint");
            check(Math.abs(MathUtil.lerp(-1e308, 1e308, 0.25) / -5e307 - 1) < 1e-12,
                  "opposite quarter");
            check(MathUtil.lerp(2, 6, 0.25) == 3, "ordinary interpolation");
            trace("5 finite scalar interpolation controls passed");
            check(MathUtil.smoothstep(-1e308, 1e308, 0) == 0.5, "finite smoothstep midpoint");
            check(MathUtil.smoothstep(-1e308, 1e308, -5e307) == 0.15625, "finite smoothstep quarter");
            check(MathUtil.smoothstep(1e308, -1e308, 5e307) == 0.15625, "reversed finite smoothstep quarter");
            check(MathUtil.smoothstep(-1e308, 1e308, 1e308) == 1, "finite smoothstep right edge");
            check(MathUtil.smoothstep(-1e308, 1e308, -1e308) == 0, "finite smoothstep left edge");
            check(MathUtil.smoothstep(1, 5, 2) == 0.15625, "ordinary smoothstep");
            trace("6 finite smoothstep regression controls passed");
            // Independent right angles and near-parallel directions retain
            // their geometric angle under positive rescaling.
            var scales:Array = [1e-200, 1e-100, 1, 1e100, 1e200];
            for each (var sa:Number in scales)
            {
                for each (var sb:Number in scales)
                {
                    var east:Vector2D = new Vector2D(sa, 0);
                    check(Math.abs(east.angleBetween(new Vector2D(0, sb)) - Math.PI/2) < 1e-12, "scale invariant quarter turn");
                    check(Math.abs(east.angleBetween(new Vector2D(-sb, 0)) - Math.PI) < 1e-12, "scale invariant opposite");
                    check(Math.abs(east.angleBetween(new Vector2D(sb, sb*1e-10)) / 1e-10 - 1) < 1e-12, "near parallel angle");
                }
            }
            check(new Vector2D(0,0).angleBetween(new Vector2D(1,1)) == 0, "zero direction convention");
            trace("75 scale invariant vector angle controls passed");
            new IsotonicRegression();
        }
        private function check(ok:Boolean, label:String):void
        {
            if (!ok) throw new Error(label);
        }
    }
}
