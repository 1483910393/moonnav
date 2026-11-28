///|
#derive(Debug, Eq)
pub(all) suberror MeshError {
  InvalidMesh(String)
  InvalidFilter(String)
}

///|
#derive(Debug, Eq)
pub(all) struct PolygonSpec {
  vertices : Array[Int32]
  area : Int32
  flags : UInt32
}

///|
#derive(Debug, Eq)
pub(all) struct Portal {
  from : Int32
  to : Int32
  left : @math.Vec2
  right : @math.Vec2
}

///|
struct Polygon {
  vertices : Array[Int32]
  area : Int32
  flags : UInt32
  center : @math.Vec2
  neighbors : Array[Portal]
}

///|
pub struct NavMesh {
  priv points : Array[@math.Vec2]
  priv polygons : Array[Polygon]
  priv tree : BvTree
}

///|
/// Builds adjacency from opposing shared edges of a conforming planar mesh.
/// Input polygons must be CCW and meet only at complete edges or vertices.
pub fn NavMesh::from_polygons(
  points : Array[@math.Vec2],
  specs : Array[PolygonSpec],
) -> NavMesh raise MeshError {
  if specs.is_empty() {
    raise InvalidMesh("mesh requires a polygon")
  }
  for point in points {
    if !point.is_finite() || point.x.abs() > 1.0e100 || point.y.abs() > 1.0e100 {
      raise InvalidMesh("coordinates must be finite and within ±1.0e100")
    }
  }
  let polygons : Array[Polygon] = []
  let edges : Map[(Int32, Int32), (Int32, Int32, Int32)] = Map([])
  let paired : Map[(Int32, Int32), Bool] = Map([])
  for id in 0..<specs.length() {
    let spec = specs[id]
    let indices = spec.vertices.copy()
    let corners : Array[@math.Vec2] = []
    let visited : Map[Int32, Bool] = Map([])
    let mut x = 0.0
    let mut y = 0.0
    for index in indices {
      if visited.contains(index) {
        raise InvalidMesh("polygon repeats a vertex index")
      }
      visited[index] = true
      guard points.get(index) is Some(point) else {
        raise InvalidMesh("polygon vertex index is out of range")
      }
      corners.push(point)
      x += point.x
      y += point.y
    }
    if !@math.is_convex(corners) {
      raise InvalidMesh("polygon must be counterclockwise and convex")
    }
    let size = indices.length().to_double()
    polygons.push({
      vertices: indices,
      area: spec.area,
      flags: spec.flags,
      center: @math.Vec2::new(x / size, y / size),
      neighbors: [],
    })
    for i in 0..<indices.length() {
      let a = indices[i]
      let b = indices[(i + 1) % indices.length()]
      if points[a] == points[b] {
        raise InvalidMesh("polygon edge has zero length")
      }
      let key = if a < b { (a, b) } else { (b, a) }
      if paired.contains(key) {
        raise InvalidMesh("more than two polygons share an edge")
      }
      match edges.get(key) {
        None => edges[key] = (id, a, b)
        Some((other, other_a, other_b)) => {
          if a != other_b || b != other_a {
            raise InvalidMesh("shared edge has the same winding on both sides")
          }
          paired[key] = true
          // Leaving a CCW polygon, the end of its directed edge is on the left.
          polygons[id].neighbors.push({
            from: id,
            to: other,
            left: points[b],
            right: points[a],
          })
          polygons[other].neighbors.push({
            from: other,
            to: id,
            left: points[a],
            right: points[b],
          })
        }
      }
    }
  }
  let bounds = polygons.map(polygon => bounds_for_polygon(points, polygon))
  let ids = Array::makei(polygons.length(), i => i)
  {
    points: points.copy(),
    polygons,
    tree: build_bv_tree(ids, bounds, polygons),
  }
}

///|
pub fn NavMesh::polygon_count(self : NavMesh) -> Int32 {
  self.polygons.length()
}

///|
pub fn NavMesh::polygon_vertices(
  self : NavMesh,
  id : Int32,
) -> Array[@math.Vec2]? {
  self.polygons
  .get(id)
  .map(polygon => polygon.vertices.map(i => self.points[i]))
}

///|
pub fn NavMesh::center(self : NavMesh, id : Int32) -> @math.Vec2? {
  self.polygons.get(id).map(polygon => polygon.center)
}

///|
pub fn NavMesh::portals(self : NavMesh, id : Int32) -> Array[Portal] {
  match self.polygons.get(id) {
    Some(polygon) => polygon.neighbors.copy()
    None => []
  }
}
