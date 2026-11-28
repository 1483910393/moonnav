///|
#derive(Debug, Eq)
pub(all) struct Triangulation {
  vertices : Array[Vec2]
  triangles : Array[Array[Int32]]
}

///|
fn ring_edges_cross(first : Array[Vec2], second : Array[Vec2]) -> Bool {
  for i in 0..<first.length() {
    for j in 0..<second.length() {
      if segments_intersect(
          first[i],
          first[(i + 1) % first.length()],
          second[j],
          second[(j + 1) % second.length()],
        ) {
        return true
      }
    }
  }
  false
}

///|
fn share_only_endpoint(a : Vec2, b : Vec2, c : Vec2, d : Vec2) -> Bool {
  if !segments_intersect(a, b, c, d) {
    return true
  }
  if a == c || a == d {
    let other = if a == c { d } else { c }
    return !on_segment(other, a, b) && !on_segment(b, a, other)
  }
  if b == c || b == d {
    let other = if b == c { d } else { c }
    return !on_segment(other, a, b) && !on_segment(a, b, other)
  }
  false
}

///|
fn bridge_clear(
  a : Vec2,
  b : Vec2,
  rings : Array[Array[Vec2]],
  loop_ : Array[Int32],
  vertices : Array[Vec2],
) -> Bool {
  let midpoint = Vec2::new(a.x * 0.5 + b.x * 0.5, a.y * 0.5 + b.y * 0.5)
  if locate_point(rings[0], midpoint) != Inside {
    return false
  }
  for i in 1..<rings.length() {
    if locate_point(rings[i], midpoint) != Outside {
      return false
    }
  }
  for ring in rings {
    for i in 0..<ring.length() {
      if !share_only_endpoint(a, b, ring[i], ring[(i + 1) % ring.length()]) {
        return false
      }
    }
  }
  for i in 0..<loop_.length() {
    if !share_only_endpoint(
        a,
        b,
        vertices[loop_[i]],
        vertices[loop_[(i + 1) % loop_.length()]],
      ) {
      return false
    }
  }
  true
}

///|
fn in_corner(previous : Vec2, vertex : Vec2, next : Vec2, point : Vec2) -> Bool {
  let left_of_incoming = orient2d(previous, vertex, point) >= 0
  let left_of_outgoing = orient2d(vertex, next, point) >= 0
  if orient2d(previous, vertex, next) > 0 {
    left_of_incoming && left_of_outgoing
  } else {
    left_of_incoming || left_of_outgoing
  }
}

///|
fn stitch_hole(
  loop_ : Array[Int32],
  hole : Array[Int32],
  rings : Array[Array[Vec2]],
  vertices : Array[Vec2],
) -> Array[Int32] raise GeometryError {
  let mut best : (Int32, Int32, Double)? = None
  let n = loop_.length()
  // A visible vertex pair exists for disjoint simple rings. Inspect both
  // endpoints' interior sectors so repeated bridge vertices keep their order.
  for i in 0..<n {
    let a = vertices[loop_[i]]
    for j in 0..<hole.length() {
      let b = vertices[hole[j]]
      let cost = a.distance_squared(b)
      if best is Some((_, _, previous_cost)) && cost >= previous_cost {
        continue
      }
      if in_corner(
          vertices[loop_[(i + n - 1) % n]],
          a,
          vertices[loop_[(i + 1) % n]],
          b,
        ) &&
        in_corner(
          vertices[hole[(j + hole.length() - 1) % hole.length()]],
          b,
          vertices[hole[(j + 1) % hole.length()]],
          a,
        ) &&
        bridge_clear(a, b, rings, loop_, vertices) {
        best = Some((i, j, cost))
      }
    }
  }
  guard best is Some((i, j, _)) else { raise TriangulationFailed }
  let stitched : Array[Int32] = []
  for k in 0..<=i {
    stitched.push(loop_[k])
  }
  for k in 0..<=hole.length() {
    stitched.push(hole[(j + k) % hole.length()])
  }
  for k in i..<n {
    stitched.push(loop_[k])
  }
  stitched
}

///|
fn clip_ears(
  loop_ : Array[Int32],
  vertices : Array[Vec2],
) -> Array[Array[Int32]] raise GeometryError {
  let triangles : Array[Array[Int32]] = []
  while loop_.length() > 3 {
    let n = loop_.length()
    let mut clipped = false
    for i in 0..<n {
      let a = loop_[(i + n - 1) % n]
      let b = loop_[i]
      let c = loop_[(i + 1) % n]
      let va = vertices[a]
      let vb = vertices[b]
      let vc = vertices[c]
      if orient2d(va, vb, vc) <= 0 {
        continue
      }
      let mut blocked = false
      for p in loop_ {
        if p != a &&
          p != b &&
          p != c &&
          orient2d(va, vb, vertices[p]) >= 0 &&
          orient2d(vb, vc, vertices[p]) >= 0 &&
          orient2d(vc, va, vertices[p]) >= 0 {
          blocked = true
          break
        }
      }
      if !blocked {
        triangles.push([a, b, c])
        ignore(loop_.remove(i))
        clipped = true
        break
      }
    }
    if !clipped {
      raise TriangulationFailed
    }
  }
  if orient2d(vertices[loop_[0]], vertices[loop_[1]], vertices[loop_[2]]) <= 0 {
    raise TriangulationFailed
  }
  triangles.push(loop_)
  triangles
}

///|
/// Constrained triangulation of a simple ring with disjoint, strictly interior holes.
/// Rings may use either winding. Output triangles are CCW and share vertex indices.
pub fn triangulate(
  boundary : Array[Vec2],
  holes : Array[Array[Vec2]],
) -> Triangulation raise GeometryError {
  let rings = [normalize_ring(boundary)]
  for input in holes {
    let hole = normalize_ring(input, clockwise=true)
    if locate_point(rings[0], hole[0]) != Inside ||
      ring_edges_cross(rings[0], hole) {
      raise InvalidHole("hole must be strictly inside the boundary")
    }
    for i in 1..<rings.length() {
      if locate_point(rings[i], hole[0]) != Outside ||
        locate_point(hole, rings[i][0]) != Outside ||
        ring_edges_cross(rings[i], hole) {
        raise InvalidHole("holes must be disjoint and cannot nest")
      }
    }
    rings.push(hole)
  }
  let vertices : Array[Vec2] = []
  let contours : Array[Array[Int32]] = []
  for ring in rings {
    let indices : Array[Int32] = []
    for vertex in ring {
      indices.push(vertices.length())
      vertices.push(vertex)
    }
    contours.push(indices)
  }
  let mut loop_ = contours[0]
  for i in 1..<contours.length() {
    loop_ = stitch_hole(loop_, contours[i], rings, vertices)
  }
  { vertices, triangles: clip_ears(loop_, vertices), }
}
