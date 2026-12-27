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
        private static function branchMass(result:Object, observations:Array, weights:Array,
                                           lower:Number, i:int, floor:int, j:int):Number
        {
            var delta:Number = lower + j - Number(observations[i]);
            var cost:Number = Number(weights[i]) * delta * delta +
                              Number(result.costs[i + 1][j]);
            return cost == Number(result.costs[i][floor]) ? Number(result.counts[i + 1][j]) : 0;
        }

        /** Zero-based lexicographic ordinal in the complete optimum class. */
        public static function unrank(observations:Array, weights:Array,
                                      lower:Number, upper:Number, ordinal:Number):Array
        {
            var result:Object = tables(observations, weights, lower, upper);
            if (result == null || !isFinite(ordinal) || Math.floor(ordinal) != ordinal ||
                ordinal < 0 || ordinal >= Number(result.counts[0][0])) return null;
            var word:Array = [];
            var floor:int = 0;
            for (var i:int = 0; i < observations.length; i++)
            {
                var chosen:int = -1;
                for (var j:int = floor; j < int(result.width); j++)
                {
                    var mass:Number = branchMass(result, observations, weights, lower, i, floor, j);
                    if (ordinal < mass)
                    {
                        chosen = j;
                        break;
                    }
                    ordinal -= mass;
                }
                if (chosen < 0) return null;
                word.push(lower + chosen);
                floor = chosen;
            }
            return word;
        }

        /** Inverse ordinal; null for any invalid or suboptimal output word. */
        public static function rank(observations:Array, weights:Array,
                                    lower:Number, upper:Number, word:Array):*
        {
            var result:Object = tables(observations, weights, lower, upper);
            if (result == null || word == null || word.length != observations.length) return null;
            var ordinal:Number = 0;
            var floor:int = 0;
            for (var i:int = 0; i < word.length; i++)
            {
                if (!integerIn(word[i], int(lower) + floor, int(upper))) return null;
                var chosen:int = int(Number(word[i]) - lower);
                for (var j:int = floor; j < chosen; j++)
                    ordinal += branchMass(result, observations, weights, lower, i, floor, j);
                if (branchMass(result, observations, weights, lower, i, floor, chosen) == 0) return null;
                floor = chosen;
            }
            return ordinal;
        }

        private static function zeros(width:int):Array
        {
            var row:Array = [];
            for (var j:int = 0; j < width; j++) row.push(0);
            return row;
        }

        /** Exact mass of all optimum words containing each label at each position. */
        public static function positionSupport(observations:Array, weights:Array,
                                               lower:Number, upper:Number):Object
        {
            var result:Object = tables(observations, weights, lower, upper);
            if (result == null) return null;
            var width:int = int(result.width);
            var prefixes:Array = zeros(width);
            prefixes[0] = 1;
            var support:Array = [];
            for (var i:int = 0; i < observations.length; i++)
            {
                var row:Array = zeros(width);
                var next:Array = zeros(width);
                for (var f:int = 0; f < width; f++)
                {
                    var prefix:Number = Number(prefixes[f]);
                    if (prefix == 0) continue;
                    for (var j:int = f; j < width; j++)
                    {
                        var mass:Number = branchMass(result, observations, weights, lower, i, f, j);
                        if (mass != 0)
                        {
                            row[j] = Number(row[j]) + prefix * mass;
                            next[j] = Number(next[j]) + prefix;
                        }
                    }
                }
                support.push(row);
                prefixes = next;
            }
            return {cost: result.costs[0][0], count: result.counts[0][0], support: support};
        }
    }
}
