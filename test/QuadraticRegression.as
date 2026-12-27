package
{
    import stencil.core.MathUtil;
    import stencil.study.IsotonicStudy;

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
            verifyIsotonicStudy();
        }
        // Independent literal recursive enumeration, with objective evaluated
        // only after constructing a full output word. No suffix DP recurrence.
        private function literalVisit(observations:Array, weights:Array, word:Array,
                                      lo:int, hi:int, result:Object):void
        {
            if (word.length == observations.length)
            {
                var value:Number = 0;
                for (var i:int = 0; i < word.length; i++)
                {
                    var d:Number = Number(word[i]) - Number(observations[i]);
                    value += Number(weights[i]) * d * d;
                }
                result.visits++;
                if (value < result.cost)
                {
                    result.cost = value;
                    result.count = 1;
                    result.words = [word.concat()];
                }
                else if (value == result.cost)
                {
                    result.count++;
                    result.words.push(word.concat());
                }
                return;
            }
            for (var x:int = lo; x <= hi; x++)
            {
                word.push(x);
                literalVisit(observations, weights, word, x, hi, result);
                word.pop();
            }
        }

        private function literalCases(n:int, observations:Array, counters:Object):void
        {
            if (observations.length == n)
            {
                for (var mode:int = 0; mode < 2; mode++)
                {
                    var weights:Array = [];
                    for (var i:int = 0; i < n; i++) weights.push(mode == 0 ? 1 : i % 2 + 1);
                    var oracle:Object = {cost: Number.POSITIVE_INFINITY, count: 0, visits: 0, words: []};
                    literalVisit(observations, weights, [], -2, 2, oracle);
                    var actual:Object = IsotonicStudy.solve(observations, weights, -2, 2);
                    check(actual.cost == oracle.cost && actual.count == oracle.count, "literal isotonic optimum/count");
                    var support:Object = IsotonicStudy.positionSupport(observations, weights, -2, 2);
                    check(support.cost == oracle.cost && support.count == oracle.count, "support root");
                    for (var order:int = 0; order < int(oracle.count); order++)
                    {
                        var expected:Array = oracle.words[order] as Array;
                        var decoded:Array = IsotonicStudy.unrank(observations, weights, -2, 2, order);
                        check(decoded.join(",") == expected.join(",") &&
                              IsotonicStudy.rank(observations, weights, -2, 2, expected) === order,
                              "literal optimum ordinal and inverse");
                        counters.ordinals++;
                    }
                    check(IsotonicStudy.unrank(observations, weights, -2, 2, oracle.count) == null,
                          "absent ordinal rejected");
                    for (var pos:int = 0; pos < n; pos++)
                    {
                        var sum:Number = 0;
                        for (var label:int = -2; label <= 2; label++)
                        {
                            var literal:Number = 0;
                            for each (var w:Array in oracle.words)
                                if (Number(w[pos]) == label) literal++;
                            check(support.support[pos][label + 2] == literal, "literal position marginal");
                            sum += Number(support.support[pos][label + 2]);
                            counters.marginals++;
                        }
                        check(sum == oracle.count, "position support conservation");
                    }
                    var proof:Object = IsotonicStudy.certificate(observations, weights, -2, 2);
                    check(IsotonicStudy.verifyCertificate(proof), "literal population detached verification");
                    check(proof.cost == oracle.cost && proof.count == oracle.count, "certificate literal optimum");
                    counters.populations++;
                    counters.words += oracle.visits;
                    if (oracle.count > 1) counters.ties++;
                }
                return;
            }
            for (var y:int = -1; y <= 1; y++)
            {
                observations.push(y);
                literalCases(n, observations, counters);
                observations.pop();
            }
        }

        private function verifyIsotonicStudy():void
        {
            var counters:Object = {populations: 0, words: 0, ties: 0, ordinals: 0, marginals: 0};
            for (var n:int = 1; n <= 4; n++) literalCases(n, [], counters);
            check(counters.populations == 240 && counters.words == 13530 &&
                  counters.ties == 37 && counters.ordinals == 281 && counters.marginals == 4260, "exact finite oracle coverage");
            // Six descending adjacent pairs have two independent minima
            // each, and their output bands are ordered and disjoint.
            var hard:Object = IsotonicStudy.solve([-7,-8,-5,-6,-3,-4,-1,-2,1,0,3,2],
                                                   [1,1,1,1,1,1,1,1,1,1,1,1], -8, 8);
            check(hard.cost == 6 && hard.count == 64, "six independent two-way ties");
            var weighted:Object = IsotonicStudy.solve([2,0], [1,3], 0, 2);
            check(weighted.cost == 4 && weighted.count == 2, "weighted tie");
            check(IsotonicStudy.solve([], [], 0, 2) == null &&
                  IsotonicStudy.solve([0], [0], 0, 2) == null &&
                  IsotonicStudy.solve([0.5], [1], 0, 2) == null &&
                  IsotonicStudy.solve([0], [1], 0.5, 2) == null &&
                  IsotonicStudy.solve([0], [1], 3, 2) == null, "invalid finite dimensions");
            var a:Array = [-7,-8,-5,-6,-3,-4,-1,-2,1,0,3,2];
            var w:Array = [1,1,1,1,1,1,1,1,1,1,1,1];
            for each (var index:int in [0,1,31,32,62,63])
            {
                var ranked:Array = IsotonicStudy.unrank(a, w, -8, 8, index);
                check(IsotonicStudy.rank(a, w, -8, 8, ranked) === index, "hard optimum inverse");
            }
            check(IsotonicStudy.unrank(a, w, -8, 8, 64) == null &&
                  IsotonicStudy.rank([2,0], [1,3], 0, 2, [2,2]) == null &&
                  IsotonicStudy.rank([2,0], [1,3], 0, 2, [1,0]) == null,
                  "invalid and nonoptimal words rejected");
            var hardSupport:Object = IsotonicStudy.positionSupport(a, w, -8, 8);
            for (var pos:int = 0; pos < a.length; pos++)
            {
                for (var j:int = 0; j < 17; j++)
                {
                    var low:int = int(a[int(pos / 2) * 2 + 1]) + 8;
                    check(hardSupport.support[pos][j] == (j == low || j == low + 1 ? 32 : 0),
                          "hard independent pair support");
                }
            }
            trace("240 literal isotonic populations, 13530 output words, 37 tie classes; hard count 64 passed");
            trace("281 optimum ordinal inverses and 4260 literal position marginals passed");
            var proof:Object = IsotonicStudy.certificate(a, w, -8, 8);
            check(IsotonicStudy.verifyCertificate(proof), "hard detached verification");
            // Caller mutation is not a mutation of the detached certificate.
            a[0] = 8;
            w[0] = 4;
            check(IsotonicStudy.verifyCertificate(proof) && proof.observations[0] == -7 &&
                  proof.weights[0] == 1, "detached input copies");
            var altered:Object;
            for (var change:int = 0; change < 8; change++)
            {
                altered = IsotonicStudy.certificate([2,0], [1,3], 0, 2);
                if (change == 0) altered.cost++;
                else if (change == 1) altered.count++;
                else if (change == 2) altered.costs[1][0]++;
                else if (change == 3) altered.counts[1][0]++;
                else if (change == 4) altered.support[0][0]++;
                else if (change == 5) altered.costs.pop();
                else if (change == 6) altered.weights[0] = 0;
                else altered.version = 2;
                check(!IsotonicStudy.verifyCertificate(altered), "altered certificate rejected");
            }
            trace("240 independent detached table replays and 8 altered certificates passed");
        }

        private function check(ok:Boolean, label:String):void
        {
            if (!ok) throw new Error(label);
        }
    }
}
