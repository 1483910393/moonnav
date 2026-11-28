///|
// Scale a finite IEEE-754 number by 2^1074 and keep the exact integer.
// The common scale cancels when comparing determinant signs.
fn dyadic(value : Double) -> @bigint.BigInt {
  let bits = value.reinterpret_as_int64()
  let exponent = (bits >> 52).to_int() & 2047
  let fraction = bits & 0x000f_ffff_ffff_ffffL
  let significand = if exponent == 0 {
    fraction
  } else {
    fraction | 0x0010_0000_0000_0000L
  }
  let magnitude = @bigint.BigInt::from_int64(significand) <<
    (if exponent == 0 { 0 } else { exponent - 1 })
  if bits < 0L {
    -magnitude
  } else {
    magnitude
  }
}

///|
/// Returns -1, 0, or 1 for clockwise, collinear, or counterclockwise
/// finite points. The exact fallback handles cancellation and underflow.
pub fn orient2d(a : Vec2, b : Vec2, c : Vec2) -> Int32 {
  let left = (a.x - c.x) * (b.y - c.y)
  let right = (a.y - c.y) * (b.x - c.x)
  let det = left - right
  let magnitude = left.abs() + right.abs()
  if magnitude > 1.0e-290 && det.abs() > 1.0e-15 * magnitude {
    return if det > 0.0 { 1 } else { -1 }
  }
  let cx = dyadic(c.x)
  let cy = dyadic(c.y)
  let exact = (dyadic(a.x) - cx) * (dyadic(b.y) - cy) -
    (dyadic(a.y) - cy) * (dyadic(b.x) - cx)
  let sign = exact.compare(@bigint.BigInt::from_int(0))
  if sign < 0 {
    -1
  } else if sign > 0 {
    1
  } else {
    0
  }
}

///|
pub fn on_segment(point : Vec2, a : Vec2, b : Vec2) -> Bool {
  Aabb2::from_point(a).union(Aabb2::from_point(b)).contains(point) &&
  orient2d(a, b, point) == 0
}

///|
/// Closed segments intersect at crossings, shared endpoints and overlaps.
pub fn segments_intersect(a : Vec2, b : Vec2, c : Vec2, d : Vec2) -> Bool {
  let abc = orient2d(a, b, c)
  let abd = orient2d(a, b, d)
  let cda = orient2d(c, d, a)
  let cdb = orient2d(c, d, b)
  (abc * abd < 0 && cda * cdb < 0) ||
  (abc == 0 && on_segment(c, a, b)) ||
  (abd == 0 && on_segment(d, a, b)) ||
  (cda == 0 && on_segment(a, c, d)) ||
  (cdb == 0 && on_segment(b, c, d))
}

///|
/// Includes the boundary of a CCW convex polygon.
pub fn contains_convex(polygon : Array[Vec2], point : Vec2) -> Bool {
  if polygon.length() < 3 {
    return false
  }
  for i in 0..<polygon.length() {
    if orient2d(polygon[i], polygon[(i + 1) % polygon.length()], point) < 0 {
      return false
    }
  }
  true
}
