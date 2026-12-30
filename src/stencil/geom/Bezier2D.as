package stencil.geom
{
    import stencil.core.ICloneable;
    import stencil.core.ISerializable;
    import stencil.core.MathUtil;

    /**
     * Bezier2D provides numerical evaluation for quadratic and cubic planar Bezier curves.
     * Implements Bernstein polynomial evaluation, parametric tangents, and degree elevation.
     */
    public class Bezier2D implements ICloneable, ISerializable
    {
        public var p0:Point2D;
        public var p1:Point2D;
        public var p2:Point2D;
        public var p3:Point2D; // Null for quadratic curves
        public var order:int;  // 2 for quadratic, 3 for cubic

        public function Bezier2D(p0:Point2D, p1:Point2D, p2:Point2D, p3:Point2D = null)
        {
            this.p0 = p0.clone() as Point2D;
            this.p1 = p1.clone() as Point2D;
            this.p2 = p2.clone() as Point2D;
            if (p3 != null)
            {
                this.p3 = p3.clone() as Point2D;
                this.order = 3;
            }
            else
            {
                this.p3 = null;
                this.order = 2;
            }
        }

        public static function quadratic(p0:Point2D, p1:Point2D, p2:Point2D):Bezier2D
        {
            return new Bezier2D(p0, p1, p2, null);
        }

        public static function cubic(p0:Point2D, p1:Point2D, p2:Point2D, p3:Point2D):Bezier2D
        {
            return new Bezier2D(p0, p1, p2, p3);
        }

        public function isCubic():Boolean
        {
            return order == 3;
        }

        public function isQuadratic():Boolean
        {
            return order == 2;
        }

        /**
         * Evaluates point B(t) at parameter t in [0.0, 1.0].
         */
        public function pointAt(t:Number):Point2D
        {
            var u:Number = 1.0 - t;
            if (order == 2)
            {
                // B(t) = u^2*p0 + 2*u*t*p1 + t^2*p2
                var u2:Number = u * u;
                var t2:Number = t * t;
                var ut2:Number = 2.0 * u * t;
                return new Point2D(
                    u2 * p0.x + ut2 * p1.x + t2 * p2.x,
                    u2 * p0.y + ut2 * p1.y + t2 * p2.y
                );
            }
            else
            {
                // B(t) = u^3*p0 + 3*u^2*t*p1 + 3*u*t^2*p2 + t^3*p3
                var u3:Number = u * u * u;
                var t3:Number = t * t * t;
                var c1:Number = 3.0 * u * u * t;
                var c2:Number = 3.0 * u * t * t;
                return new Point2D(
                    u3 * p0.x + c1 * p1.x + c2 * p2.x + t3 * p3.x,
                    u3 * p0.y + c1 * p1.y + c2 * p2.y + t3 * p3.y
                );
            }
        }

        /**
         * Computes first derivative vector B'(t).
         */
        public function derivative(t:Number):Vector2D
        {
            var u:Number = 1.0 - t;
            if (order == 2)
            {
                // B'(t) = 2*(1-t)*(p1 - p0) + 2*t*(p2 - p1)
                var dx:Number = 2.0 * u * (p1.x - p0.x) + 2.0 * t * (p2.x - p1.x);
                var dy:Number = 2.0 * u * (p1.y - p0.y) + 2.0 * t * (p2.y - p1.y);
                return new Vector2D(dx, dy);
            }
            else
            {
                // B'(t) = 3*(1-t)^2*(p1 - p0) + 6*(1-t)*t*(p2 - p1) + 3*t^2*(p3 - p2)
                var u2_3:Number = 3.0 * u * u;
                var ut_6:Number = 6.0 * u * t;
                var t2_3:Number = 3.0 * t * t;
                var ddx:Number = u2_3 * (p1.x - p0.x) + ut_6 * (p2.x - p1.x) + t2_3 * (p3.x - p2.x);
                var ddy:Number = u2_3 * (p1.y - p0.y) + ut_6 * (p2.y - p1.y) + t2_3 * (p3.y - p2.y);
                return new Vector2D(ddx, ddy);
            }
        }

        /**
         * Computes normalized tangent direction at parameter t.
         */
        public function tangent(t:Number):Vector2D
        {
            return derivative(t).normalize();
        }

        /**
         * Computes normalized normal vector (perpendicular left) at parameter t.
         */
        public function normal(t:Number):Vector2D
        {
            return tangent(t).perpendicularLeft();
        }

        /**
         * Elevates a quadratic curve to an equivalent cubic curve.
         */
        public function toCubic():Bezier2D
        {
            if (order == 3) return this.clone() as Bezier2D;

            // Q to C: C0 = Q0, C1 = Q0 + 2/3*(Q1 - Q0), C2 = Q2 + 2/3*(Q1 - Q2), C3 = Q2
            var c0:Point2D = p0.clone() as Point2D;
            var c1:Point2D = new Point2D(
                p0.x + (2.0 / 3.0) * (p1.x - p0.x),
                p0.y + (2.0 / 3.0) * (p1.y - p0.y)
            );
            var c2:Point2D = new Point2D(
                p2.x + (2.0 / 3.0) * (p1.x - p2.x),
                p2.y + (2.0 / 3.0) * (p1.y - p2.y)
            );
            var c3:Point2D = p2.clone() as Point2D;

            return new Bezier2D(c0, c1, c2, c3);
        }

        /**
         * Splits curve into two sub-curves at parameter t using de Casteljau's algorithm.
         * Returns an object { left: Bezier2D, right: Bezier2D }.
         */
        public function splitAt(t:Number):Object
        {
            if (order == 2)
            {
                var q01:Point2D = p0.lerp(p1, t);
                var q12:Point2D = p1.lerp(p2, t);
                var mid2:Point2D = q01.lerp(q12, t);

                var left2:Bezier2D = new Bezier2D(p0, q01, mid2);
                var right2:Bezier2D = new Bezier2D(mid2, q12, p2);
                return { left: left2, right: right2 };
            }
            else
            {
                var c01:Point2D = p0.lerp(p1, t);
                var c12:Point2D = p1.lerp(p2, t);
                var c23:Point2D = p2.lerp(p3, t);

                var c012:Point2D = c01.lerp(c12, t);
                var c123:Point2D = c12.lerp(c23, t);

                var mid3:Point2D = c012.lerp(c123, t);

                var left3:Bezier2D = new Bezier2D(p0, c01, c012, mid3);
                var right3:Bezier2D = new Bezier2D(mid3, c123, c23, p3);
                return { left: left3, right: right3 };
            }
        }

        /**
         * Recursively flattens curve into a polyline within a specified flatness tolerance.
         * Flatness is measured as maximum distance from control points to the chord line.
         */
        public function flatten(tolerance:Number = 0.5):Array
        {
            var points:Array = [];
            points.push(p0.clone() as Point2D);
            flattenInternal(this, tolerance, points, 0, 16);
            points.push((order == 3 ? p3 : p2).clone() as Point2D);
            return points;
        }

        private static function flattenInternal(
            curve:Bezier2D,
            tol:Number,
            outPoints:Array,
            depth:int,
            maxDepth:int
        ):void
        {
            if (depth >= maxDepth || curve.isFlat(tol))
            {
                return;
            }

            var parts:Object = curve.splitAt(0.5);
            var left:Bezier2D = parts.left as Bezier2D;
            var right:Bezier2D = parts.right as Bezier2D;

            flattenInternal(left, tol, outPoints, depth + 1, maxDepth);
            outPoints.push((left.order == 3 ? left.p3 : left.p2).clone() as Point2D);
            flattenInternal(right, tol, outPoints, depth + 1, maxDepth);
        }

        /**
         * Checks if control points are within tolerance distance of the chord (p0 to end).
         */
        public function isFlat(tolerance:Number):Boolean
        {
            if (!(tolerance >= 0.0) || !isFinite(tolerance))
                throw new Error("Flatness requires a finite, nonnegative tolerance");
            return chordDeviation() <= tolerance;
        }

        /** Maximum control-point distance from its finite chord.
         * The control hull bounds the entire subcurve in exact arithmetic.
         */
        private function chordDeviation():Number
        {
            var e:Point2D = order == 3 ? p3 : p2;
            var result:Number = pointSegmentDistance(p1, p0, e);
            if (order == 3) result = Math.max(result, pointSegmentDistance(p2, p0, e));
            return result;
        }

        /**
         * Explicitly bounded flattening. The maximum control distance for
         * every accepted chord is reported; unresolved limits never return
         * an apparently complete polyline. Coordinates and tolerances are
         * binary64, so the reported bound is floating-point evaluated.
         */
        public function flattenBounded(tolerance:Number, maxDepth:int = 16, maxSegments:int = 65536):Object
        {
            if (!(tolerance >= 0.0) || !isFinite(tolerance) ||
                maxDepth < 0 || maxDepth > 16 || maxSegments < 1 || maxSegments > 65536)
                throw new Error("Invalid bounded flattening parameters");
            var stack:Array = [{ curve: this, depth: 0 }];
            var points:Array = [p0.clone() as Point2D];
            var observed:Number = 0.0;
            while (stack.length > 0)
            {
                var item:Object = stack.pop();
                var curve:Bezier2D = item.curve as Bezier2D;
                var depth:int = int(item.depth);
                var deviation:Number = curve.chordDeviation();
                if (deviation <= tolerance)
                {
                    if (points.length - 1 >= maxSegments)
                        return { status: "unresolved", reason: "segments", points: null };
                    observed = Math.max(observed, deviation);
                    points.push((curve.order == 3 ? curve.p3 : curve.p2).clone() as Point2D);
                }
                else
                {
                    if (depth >= maxDepth)
                        return { status: "unresolved", reason: "depth", points: null };
                    // Every pending item must contribute at least one chord.
                    if (points.length - 1 + stack.length + 2 > maxSegments)
                        return { status: "unresolved", reason: "segments", points: null };
                    var parts:Object = curve.splitAt(0.5);
                    stack.push({ curve: parts.right, depth: depth + 1 });
                    stack.push({ curve: parts.left, depth: depth + 1 });
                }
            }
            return { status: "bounded", points: points, maxDeviation: observed,
                     segments: points.length - 1 };
        }

        /** Bounds arc length by summing endpoint chords and control polygons.
         * These enclose the true length in real arithmetic. Report failure
         * rather than invent convergence when the finite limits are reached.
         */
        public function arcLengthBounded(tolerance:Number, maxDepth:int = 16, maxSegments:int = 65536):Object
        {
            if (!(tolerance > 0.0) || !isFinite(tolerance) ||
                maxDepth < 0 || maxDepth > 16 || maxSegments < 1 || maxSegments > 65536)
                throw new Error("Invalid bounded length parameters");
            var stack:Array = [{ curve: this, depth: 0, allowance: tolerance }];
            var lower:Number = 0.0;
            var upper:Number = 0.0;
            var leaves:int = 0;
            while (stack.length > 0)
            {
                var item:Object = stack.pop();
                var c:Bezier2D = item.curve as Bezier2D;
                var depth:int = int(item.depth);
                var allowance:Number = Number(item.allowance);
                var end:Point2D = c.order == 3 ? c.p3 : c.p2;
                var chord:Number = scaledLength(end.x-c.p0.x, end.y-c.p0.y);
                var poly:Number = scaledLength(c.p1.x-c.p0.x, c.p1.y-c.p0.y)
                    + scaledLength(c.p2.x-c.p1.x, c.p2.y-c.p1.y);
                if (c.order == 3)
                    poly += scaledLength(c.p3.x-c.p2.x, c.p3.y-c.p2.y);
                if (!isFinite(chord) || !isFinite(poly))
                    return { status: "unresolved", reason: "nonfinite" };
                poly = Math.max(poly, chord);
                if (poly-chord <= allowance)
                {
                    if (leaves >= maxSegments) return { status: "unresolved", reason: "segments" };
                    lower += chord;
                    upper += poly;
                    leaves++;
                }
                else
                {
                    if (depth >= maxDepth) return { status: "unresolved", reason: "depth" };
                    if (leaves + stack.length + 2 > maxSegments)
                        return { status: "unresolved", reason: "segments" };
                    var parts:Object = c.splitAt(0.5);
                    stack.push({ curve: parts.right, depth: depth+1, allowance: allowance/2 });
                    stack.push({ curve: parts.left, depth: depth+1, allowance: allowance/2 });
                }
            }
            if (!isFinite(lower) || !isFinite(upper) || upper-lower > tolerance)
                return { status: "unresolved", reason: "rounding" };
            return { status: "bounded", lower: lower, upper: upper,
                     estimate: lower+(upper-lower)/2, segments: leaves };
        }

        private static function scaledLength(dx:Number, dy:Number):Number
        {
            var scale:Number = Math.max(Math.abs(dx), Math.abs(dy));
            if (scale == 0.0) return 0.0;
            if (!isFinite(scale)) return Number.POSITIVE_INFINITY;
            return scale * Math.sqrt((dx/scale)*(dx/scale) + (dy/scale)*(dy/scale));
        }

        /** Distance to the finite chord, not its unbounded supporting line. */
        private static function pointSegmentDistance(pt:Point2D, a:Point2D, b:Point2D):Number
        {
            var dx:Number = b.x-a.x;
            var dy:Number = b.y-a.y;
            var px:Number = pt.x-a.x;
            var py:Number = pt.y-a.y;
            if (!isFinite(dx) || !isFinite(dy) || !isFinite(px) || !isFinite(py))
                return Number.POSITIVE_INFINITY;
            var scale:Number = Math.max(Math.abs(dx), Math.abs(dy));
            if (scale == 0.0) return scaledLength(px, py);
            var ux:Number = dx/scale;
            var uy:Number = dy/scale;
            var t:Number = ((px/scale)*ux + (py/scale)*uy)/(ux*ux + uy*uy);
            if (isNaN(t)) return Number.POSITIVE_INFINITY;
            if (t <= 0.0) return scaledLength(px, py);
            if (t >= 1.0) return scaledLength(pt.x-b.x, pt.y-b.y);
            return scaledLength(px-t*dx, py-t*dy);
        }

        /**
         * Computes arc length from t = 0 to t = 1 using 5-point Gauss-Legendre quadrature.
         */
        public function arcLength(t0:Number = 0.0, t1:Number = 1.0):Number
        {
            // 5-point Gauss-Legendre abscissae and weights on [-1, 1]
            var weights:Array = [0.5688888888888889, 0.4786286704993665, 0.4786286704993665, 0.2369268850561891, 0.2369268850561891];
            var abscissae:Array = [0.0, -0.5384693101056831, 0.5384693101056831, -0.9061798459386640, 0.9061798459386640];

            var halfRange:Number = (t1 - t0) * 0.5;
            var mid:Number = (t0 + t1) * 0.5;
            var sum:Number = 0.0;

            for (var i:int = 0; i < 5; i++)
            {
                var t:Number = mid + halfRange * abscissae[i];
                var d:Vector2D = derivative(t);
                sum += weights[i] * d.magnitude;
            }

            return sum * halfRange;
        }

        /**
         * Computes second derivative vector B''(t).
         */
        public function secondDerivative(t:Number):Vector2D
        {
            if (order == 2)
            {
                // B''(t) = 2*(p2 - 2*p1 + p0)
                var ddx2:Number = 2.0 * (p2.x - 2.0 * p1.x + p0.x);
                var ddy2:Number = 2.0 * (p2.y - 2.0 * p1.y + p0.y);
                return new Vector2D(ddx2, ddy2);
            }
            else
            {
                // B''(t) = 6*(1-t)*(p2 - 2*p1 + p0) + 6*t*(p3 - 2*p2 + p1)
                var u:Number = 1.0 - t;
                var ddx3:Number = 6.0 * u * (p2.x - 2.0 * p1.x + p0.x) + 6.0 * t * (p3.x - 2.0 * p2.x + p1.x);
                var ddy3:Number = 6.0 * u * (p2.y - 2.0 * p1.y + p0.y) + 6.0 * t * (p3.y - 2.0 * p2.y + p1.y);
                return new Vector2D(ddx3, ddy3);
            }
        }

        /**
         * Computes signed curvature kappa(t) = (x' * y'' - y' * x'') / (x'^2 + y'^2)^(3/2).
         */
        public function curvature(t:Number):Number
        {
            var d1:Vector2D = derivative(t);
            var d2:Vector2D = secondDerivative(t);

            var numerator:Number = d1.dx * d2.dy - d1.dy * d2.dx;
            var denomBase:Number = d1.dx * d1.dx + d1.dy * d1.dy;

            if (MathUtil.fuzzyZero(denomBase))
            {
                return 0.0;
            }

            return numerator / Math.pow(denomBase, 1.5);
        }

        /**
         * Computes exact tight bounding box by evaluating curve at t=0, t=1, and all derivative roots in (0, 1).
         */
        public function bounds():Rect2D
        {
            var testT:Array = [0.0, 1.0];

            if (order == 2)
            {
                // Quadratic derivative: 2*(1-t)*(p1 - p0) + 2*t*(p2 - p1) = 0
                // (p0 - 2*p1 + p2)*t + (p1 - p0) = 0
                var denomX:Number = p0.x - 2.0 * p1.x + p2.x;
                if (!MathUtil.fuzzyZero(denomX))
                {
                    var tx:Number = (p0.x - p1.x) / denomX;
                    if (tx > 0.0 && tx < 1.0) testT.push(tx);
                }

                var denomY:Number = p0.y - 2.0 * p1.y + p2.y;
                if (!MathUtil.fuzzyZero(denomY))
                {
                    var ty:Number = (p0.y - p1.y) / denomY;
                    if (ty > 0.0 && ty < 1.0) testT.push(ty);
                }
            }
            else
            {
                // Cubic derivative: 3*(1-t)^2*(p1-p0) + 6*(1-t)*t*(p2-p1) + 3*t^2*(p3-p2) = 0
                // a*t^2 + b*t + c = 0
                // a = 3*(p3 - 3*p2 + 3*p1 - p0)
                // b = 6*(p2 - 2*p1 + p0)
                // c = 3*(p1 - p0)
                var ax:Number = 3.0 * (p3.x - 3.0 * p2.x + 3.0 * p1.x - p0.x);
                var bx:Number = 6.0 * (p2.x - 2.0 * p1.x + p0.x);
                var cx:Number = 3.0 * (p1.x - p0.x);
                var rootsX:Array = MathUtil.solveQuadratic(ax, bx, cx);
                for (var i:int = 0; i < rootsX.length; i++)
                {
                    if (rootsX[i] > 0.0 && rootsX[i] < 1.0) testT.push(rootsX[i]);
                }

                var ay:Number = 3.0 * (p3.y - 3.0 * p2.y + 3.0 * p1.y - p0.y);
                var by:Number = 6.0 * (p2.y - 2.0 * p1.y + p0.y);
                var cy:Number = 3.0 * (p1.y - p0.y);
                var rootsY:Array = MathUtil.solveQuadratic(ay, by, cy);
                for (var j:int = 0; j < rootsY.length; j++)
                {
                    if (rootsY[j] > 0.0 && rootsY[j] < 1.0) testT.push(rootsY[j]);
                }
            }

            var pt0:Point2D = pointAt(testT[0]);
            var minX:Number = pt0.x;
            var maxX:Number = pt0.x;
            var minY:Number = pt0.y;
            var maxY:Number = pt0.y;

            for (var k:int = 1; k < testT.length; k++)
            {
                var pt:Point2D = pointAt(testT[k]);
                if (pt.x < minX) minX = pt.x;
                if (pt.x > maxX) maxX = pt.x;
                if (pt.y < minY) minY = pt.y;
                if (pt.y > maxY) maxY = pt.y;
            }

            return new Rect2D(minX, minY, maxX - minX, maxY - minY);
        }

        public function clone():Object
        {
            return new Bezier2D(p0, p1, p2, p3);
        }

        public function toJSON():Object
        {
            return {
                order: order,
                p0: p0.toJSON(),
                p1: p1.toJSON(),
                p2: p2.toJSON(),
                p3: (p3 != null) ? p3.toJSON() : null
            };
        }

        public function fromJSON(data:Object):void
        {
            if (data != null)
            {
                order = int(data.order);
                p0.fromJSON(data.p0);
                p1.fromJSON(data.p1);
                p2.fromJSON(data.p2);
                if (data.p3 != null)
                {
                    if (p3 == null) p3 = new Point2D();
                    p3.fromJSON(data.p3);
                }
                else
                {
                    p3 = null;
                }
            }
        }
    }
}
