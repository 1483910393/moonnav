///|
fn append_edges(
  polygon : Array[Int32],
  edges : Map[(Int32, Int32), Bool],
) -> Unit {
  for i in 0..<polygon.length() {
    let edge = (polygon[i], polygon[(i + 1) % polygon.length()])
    let (a, b) = edge
    if edges.contains((b, a)) {
      edges.remove((b, a))
    } else {
      edges[edge] = true
    }
  }
}

///|
fn convex_union(
  first : Array[Int32],
  second : Array[Int32],
  vertices : Array[@math.Vec2],
  limit : Int32,
) -> Array[Int32]? {
  let edges : Map[(Int32, Int32), Bool] = Map([])
  append_edges(first, edges)
  append_edges(second, edges)
  if edges.length() > limit {
    return None
  }
  let next : Map[Int32, Int32] = Map([])
  let mut start = vertices.length()
  for edge, _ in edges {
    let (a, b) = edge
    if next.contains(a) {
      return None
    }
    next[a] = b
    if a < start {
      start = a
    }
  }
  let merged : Array[Int32] = []
  let mut point = start
  for i in 0..<next.length() {
    if i > 0 && point == start {
      return None
    }
    merged.push(point)
    guard next.get(point) is Some(after) else { return None }
    point = after
  }
  if point == start && @math.is_convex(merged.map(i => vertices[i])) {
    Some(merged)
  } else {
    None
  }
}

///|
fn representative(parent : Array[Int32], id : Int32) -> Int32 {
  let mut root = id
  while parent[root] != root {
    root = parent[root]
  }
  let mut node = id
  while node != root {
    let next = parent[node]
    parent[node] = root
    node = next
  }
  root
}

///|
fn merge_triangles(
  triangulation : @math.Triangulation,
  limit : Int32,
) -> Array[PolygonSpec] {
  let polygons = triangulation.triangles.copy()
  let parent = Array::makei(polygons.length(), i => i)
  let edges : Map[(Int32, Int32), Int32] = Map([])
  let diagonals : Array[(Int32, Int32)] = []
  for i in 0..<polygons.length() {
    let triangle = polygons[i]
    for j in 0..<3 {
      let a = triangle[j]
      let b = triangle[(j + 1) % 3]
      match edges.get((b, a)) {
        Some(other) => diagonals.push((other, i))
        None => edges[(a, b)] = i
      }
    }
  }
  // Hertel–Mehlhorn: greedily drop triangulation diagonals whose removal
  // keeps the union convex. Retain collinear seam vertices for adjacency.
  for diagonal in diagonals {
    let (a, b) = diagonal
    let first = representative(parent, a)
    let second = representative(parent, b)
    if first != second &&
      convex_union(
        polygons[first],
        polygons[second],
        triangulation.vertices,
        limit,
      )
      is Some(merged) {
      polygons[first] = merged
      parent[second] = first
    }
  }
  let result : Array[PolygonSpec] = []
  for i in 0..<polygons.length() {
    if parent[i] == i {
      result.push({ vertices: polygons[i], area: 0, flags: 1U, })
    }
  }
  result
}

///|
/// Bakes a bounded 2D domain with disjoint holes into a convex navigation mesh.
/// Output polygons use area 0 and flag 1.
pub fn build_navmesh_2d(
  boundary : Array[@math.Vec2],
  holes : Array[Array[@math.Vec2]],
  max_vertices~ : Int32 = 6,
) -> NavMesh raise {
  if max_vertices < 3 {
    raise InvalidMesh("max_vertices must be at least three")
  }
  let triangulation = @math.triangulate(boundary, holes)
  NavMesh::from_polygons(
    triangulation.vertices,
    merge_triangles(triangulation, max_vertices),
  )
}
