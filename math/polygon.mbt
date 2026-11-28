///|
#derive(Debug, Eq)
pub(all) suberror GeometryError {
  InvalidRing(String)
  InvalidHole(String)
  TriangulationFailed
}

///|
#derive(Debug, Eq)
pub(all) enum PointLocation {
  Outside
  Boundary
  Inside
}

///|
/// Locates a point in a simple ring of either winding, using half-open ray crossings.
pub fn locate_point(ring : Array[Vec2], point : Vec2) -> PointLocation {
  let mut inside = false
  for i in 0..<ring.length() {
    let a = ring[i]
    let b = ring[(i + 1) % ring.length()]
    let side = orient2d(a, b, point)
    if side == 0 && on_segment(point, a, b) {
      return Boundary
    }
    if (a.y <= point.y && point.y < b.y && side > 0) ||
      (b.y <= point.y && point.y < a.y && side < 0) {
      inside = !inside
    }
  }
  if inside {
    Inside
  } else {
    Outside
  }
}

///|
/// True for a CCW convex ring of distinct vertices, allowing straight edges.
pub fn is_convex(ring : Array[Vec2]) -> Bool {
  if ring.length() < 3 {
    return false
  }
  let mut turned = false
  for i in 0..<ring.length() {
    let a = ring[i]
    let b = ring[(i + 1) % ring.length()]
    for j in 0..<ring.length() {
      let point = ring[j]
      if i != j && point == a {
        return false
      }
      let side = orient2d(a, b, point)
      if side < 0 {
        return false
      }
      turned = turned || side > 0
    }
  }
  turned
}

///|
/// Cleans duplicate and straight-through vertices, validates a simple ring,
/// and sets the requested winding. Reversed collinear edges are invalid.
pub fn normalize_ring(
  input : Array[Vec2],
  clockwise~ : Bool = false,
) -> Array[Vec2] raise GeometryError {
  let ring : Array[Vec2] = []
  for p in input {
    if !p.is_finite() {
      raise InvalidRing("coordinates must be finite")
    }
    if ring.last() != Some(p) {
      ring.push(p)
    }
  }
  if ring.length() > 1 && ring[0] == ring[ring.length() - 1] {
    ignore(ring.pop())
  }
  while ring.length() >= 3 {
    let n = ring.length()
    let mut removed = false
    for i in 0..<n {
      let a = ring[(i + n - 1) % n]
      let b = ring[i]
      let c = ring[(i + 1) % n]
      if orient2d(a, b, c) == 0 {
        if !on_segment(b, a, c) {
          raise InvalidRing("adjacent edges overlap")
        }
        ignore(ring.remove(i))
        removed = true
        break
      }
    }
    if !removed {
      break
    }
  }
  if ring.length() < 3 {
    raise InvalidRing("ring requires at least three noncollinear vertices")
  }
  let n = ring.length()
  let mut extreme = 0
  for i in 0..<n {
    if ring[i].x < ring[extreme].x ||
      (ring[i].x == ring[extreme].x && ring[i].y < ring[extreme].y) {
      extreme = i
    }
    for j in (i + 2)..<n {
      if i == 0 && j == n - 1 {
        continue
      }
      if segments_intersect(
          ring[i],
          ring[(i + 1) % n],
          ring[j],
          ring[(j + 1) % n],
        ) {
        raise InvalidRing("ring intersects itself")
      }
    }
  }
  let is_clockwise = orient2d(
      ring[(extreme + n - 1) % n],
      ring[extreme],
      ring[(extreme + 1) % n],
    ) <
    0
  if is_clockwise != clockwise {
    ring.rev()
  } else {
    ring
  }
}
