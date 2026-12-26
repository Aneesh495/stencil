package
{
    import stencil.core.MathUtil;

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
        }
        private function check(ok:Boolean, label:String):void
        {
            if (!ok) throw new Error(label);
        }
    }
}
