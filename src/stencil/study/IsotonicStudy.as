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
        /** Detached finite certificate; input arrays copied from caller. */
        public static function certificate(observations:Array, weights:Array,
                                           lower:Number, upper:Number):Object
        {
            var result:Object = tables(observations, weights, lower, upper);
            if (result == null) return null;
            var support:Object = positionSupport(observations, weights, lower, upper);
            return {version: 1, observations: observations.concat(), weights: weights.concat(),
                    lower: lower, upper: upper, costs: result.costs, counts: result.counts,
                    cost: support.cost, count: support.count, support: support.support};
        }

        private static function equalMatrix(actual:*, expected:Array):Boolean
        {
            if (!(actual is Array) || actual.length != expected.length) return false;
            for (var i:int = 0; i < expected.length; i++)
            {
                if (!(actual[i] is Array) || actual[i].length != expected[i].length) return false;
                for (var j:int = 0; j < expected[i].length; j++)
                    if (typeof actual[i][j] != "number" || actual[i][j] !== expected[i][j]) return false;
            }
            return true;
        }

        /**
         * Verify the detached certificate with a separate quadratic-width
         * recurrence and independently computed prefix minima. Never calls
         * tables, branchMass, solve, rank, unrank, or positionSupport.
         */
        public static function verifyCertificate(cert:Object):Boolean
        {
            if (cert == null || cert.version !== 1 ||
                !(cert.observations is Array) || !(cert.weights is Array) ||
                typeof cert.lower != "number" || typeof cert.upper != "number") return false;
            var observations:Array = cert.observations as Array;
            var weights:Array = cert.weights as Array;
            var lower:Number = Number(cert.lower);
            var upper:Number = Number(cert.upper);
            if (!valid(observations, weights, lower, upper)) return false;
            var n:int = observations.length;
            var width:int = int(upper - lower + 1);
            var suffixCost:Array = [];
            var suffixCount:Array = [];
            suffixCost[n] = [];
            suffixCount[n] = [];
            var j:int;
            for (j = 0; j < width; j++)
            {
                suffixCost[n][j] = 0;
                suffixCount[n][j] = 1;
            }
            var i:int;
            var k:int;
            var best:Number;
            var count:Number;
            var d:Number;
            var candidate:Number;
            // Literal all-candidate recurrence for each suffix cell.
            for (i = n - 1; i >= 0; i--)
            {
                suffixCost[i] = [];
                suffixCount[i] = [];
                for (j = 0; j < width; j++)
                {
                    best = Number.POSITIVE_INFINITY;
                    count = 0;
                    for (k = j; k < width; k++)
                    {
                        d = lower + k - Number(observations[i]);
                        candidate = Number(weights[i]) * d * d + Number(suffixCost[i + 1][k]);
                        if (candidate < best)
                        {
                            best = candidate;
                            count = Number(suffixCount[i + 1][k]);
                        }
                        else if (candidate == best) count += Number(suffixCount[i + 1][k]);
                    }
                    suffixCost[i][j] = best;
                    suffixCount[i][j] = count;
                }
            }
            var optimum:Number = Number(suffixCost[0][0]);
            var mass:Number = Number(suffixCount[0][0]);
            if (cert.cost !== optimum || cert.count !== mass ||
                !equalMatrix(cert.costs, suffixCost) || !equalMatrix(cert.counts, suffixCount)) return false;
            // Prefix states end at an exact label rather than a lower bound.
            // Factor each optimal word uniquely at the selected position.
            var prefixCost:Array = [];
            var prefixCount:Array = [];
            var support:Array = [];
            for (i = 0; i < n; i++)
            {
                var nextCost:Array = [];
                var nextCount:Array = [];
                var row:Array = [];
                var total:Number = 0;
                for (j = 0; j < width; j++)
                {
                    d = lower + j - Number(observations[i]);
                    var loss:Number = Number(weights[i]) * d * d;
                    if (i == 0)
                    {
                        best = loss;
                        count = 1;
                    }
                    else
                    {
                        best = Number.POSITIVE_INFINITY;
                        count = 0;
                        for (k = 0; k <= j; k++)
                        {
                            candidate = Number(prefixCost[k]) + loss;
                            if (candidate < best)
                            {
                                best = candidate;
                                count = Number(prefixCount[k]);
                            }
                            else if (candidate == best) count += Number(prefixCount[k]);
                        }
                    }
                    nextCost[j] = best;
                    nextCount[j] = count;
                    var matching:Number = best + Number(suffixCost[i + 1][j]) == optimum ?
                        count * Number(suffixCount[i + 1][j]) : 0;
                    row[j] = matching;
                    total += matching;
                }
                if (total != mass) return false;
                support.push(row);
                prefixCost = nextCost;
                prefixCount = nextCount;
            }
            return equalMatrix(cert.support, support);
        }
    }
}
