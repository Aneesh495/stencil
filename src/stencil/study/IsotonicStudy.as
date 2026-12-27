package stencil.study
{
    /**
     * Standalone exact finite weighted isotonic sequence study.
     * Observations and output labels are bounded integers, not scene data.
     * No layout engine or physical model imports this class.
     */
    public class IsotonicStudy
    {
        private static function integerIn(value:*, lo:int, hi:int):Boolean
        {
            return typeof value == "number" && isFinite(Number(value)) &&
                   Math.floor(Number(value)) == Number(value) &&
                   Number(value) >= lo && Number(value) <= hi;
        }

        private static function valid(observations:Array, weights:Array,
                                      lower:Number, upper:Number):Boolean
        {
            if (observations == null || weights == null ||
                observations.length < 1 || observations.length > 12 ||
                observations.length != weights.length ||
                !integerIn(lower, -8, 8) || !integerIn(upper, -8, 8) || lower > upper)
                return false;
            for (var i:int = 0; i < observations.length; i++)
                if (!integerIn(observations[i], -8, 8) || !integerIn(weights[i], 1, 4))
                    return false;
            return true;
        }

        // Suffix state (i,j) means the next output label must be at least
        // lower+j. A descending running optimum avoids scanning every
        // candidate twice. Costs and counts are integer Numbers below 2^53.
        private static function tables(observations:Array, weights:Array,
                                       lower:Number, upper:Number):Object
        {
            if (!valid(observations, weights, lower, upper)) return null;
            var n:int = observations.length;
            var width:int = int(upper - lower + 1);
            var costs:Array = [];
            var counts:Array = [];
            costs[n] = [];
            counts[n] = [];
            var j:int;
            for (j = 0; j < width; j++)
            {
                costs[n][j] = 0;
                counts[n][j] = 1;
            }
            for (var i:int = n - 1; i >= 0; i--)
            {
                costs[i] = [];
                counts[i] = [];
                var best:Number = Number.POSITIVE_INFINITY;
                var mass:Number = 0;
                for (j = width - 1; j >= 0; j--)
                {
                    var delta:Number = lower + j - Number(observations[i]);
                    var cost:Number = Number(weights[i]) * delta * delta +
                                      Number(costs[i + 1][j]);
                    if (cost < best)
                    {
                        best = cost;
                        mass = Number(counts[i + 1][j]);
                    }
                    else if (cost == best)
                        mass += Number(counts[i + 1][j]);
                    costs[i][j] = best;
                    counts[i][j] = mass;
                }
            }
            return {costs: costs, counts: counts, width: width};
        }

        /**
         * Exact minimum weighted squared error and number of labelled
         * nondecreasing integer output words attaining it.
         * Invalid finite dimensions return null.
         */
        public static function solve(observations:Array, weights:Array,
                                     lower:Number, upper:Number):Object
        {
            var result:Object = tables(observations, weights, lower, upper);
            if (result == null) return null;
            return {cost: result.costs[0][0], count: result.counts[0][0]};
        }
    }
}
