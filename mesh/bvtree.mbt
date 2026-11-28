///|
priv enum BvTree {
  Leaf(@math.Aabb2, Int32)
  Branch(@math.Aabb2, BvTree, BvTree)
}

///|
fn BvTree::bounds(self : BvTree) -> @math.Aabb2 {
  match self {
    Leaf(bounds, _) | Branch(bounds, _, _) => bounds
  }
}

///|
fn build_bv_tree(
  ids : Array[Int32],
  bounds : Array[@math.Aabb2],
  polygons : Array[Polygon],
) -> BvTree {
  if ids.length() == 1 {
    return Leaf(bounds[ids[0]], ids[0])
  }
  let mut combined = bounds[ids[0]]
  for id in ids {
    combined = combined.union(bounds[id])
  }
  let x_axis = combined.max.x - combined.min.x >=
    combined.max.y - combined.min.y
  ids.sort_by((a, b) => {
    let p = polygons[a].center
    let q = polygons[b].center
    let axis = if x_axis { p.x.compare(q.x) } else { p.y.compare(q.y) }
    if axis == 0 {
      a.compare(b)
    } else {
      axis
    }
  })
  let mid = ids.length() / 2
  Branch(
    combined,
    build_bv_tree(ids[0:mid].to_owned(), bounds, polygons),
    build_bv_tree(ids[mid:].to_owned(), bounds, polygons),
  )
}

///|
fn bounds_for_polygon(
  points : Array[@math.Vec2],
  polygon : Polygon,
) -> @math.Aabb2 {
  let mut bounds = @math.Aabb2::from_point(points[polygon.vertices[0]])
  for index in polygon.vertices {
    bounds = bounds.union(@math.Aabb2::from_point(points[index]))
  }
  bounds
}

///|
fn closest_on_edge(
  p : @math.Vec2,
  a : @math.Vec2,
  b : @math.Vec2,
) -> @math.Vec2 {
  let dx = b.x - a.x
  let dy = b.y - a.y
  let scale = if dx.abs() > dy.abs() { dx.abs() } else { dy.abs() }
  let sx = dx / scale
  let sy = dy / scale
  let t = ((p.x - a.x) * sx + (p.y - a.y) * sy) / scale / (sx * sx + sy * sy)
  if t <= 0.0 {
    a
  } else if t >= 1.0 {
    b
  } else {
    @math.Vec2::new(a.x + dx * t, a.y + dy * t)
  }
}

///|
#derive(Debug, Eq)
pub(all) struct NearestPolygon {
  polygon : Int32
  point : @math.Vec2
  distance_squared : Double
}

///|
fn NavMesh::nearest_on_polygon(
  self : NavMesh,
  id : Int32,
  point : @math.Vec2,
) -> NearestPolygon {
  let polygon = self.polygon_vertices(id).unwrap()
  if @math.contains_convex(polygon, point) {
    return { polygon: id, point, distance_squared: 0.0, }
  }
  let mut nearest = polygon[0]
  let mut distance = point.distance_squared(nearest)
  for i in 0..<polygon.length() {
    let projection = closest_on_edge(
      point,
      polygon[i],
      polygon[(i + 1) % polygon.length()],
    )
    let candidate = point.distance_squared(projection)
    if candidate < distance {
      nearest = projection
      distance = candidate
    }
  }
  { polygon: id, point: nearest, distance_squared: distance, }
}

///|
fn choose_nearest(
  mesh : NavMesh,
  node : BvTree,
  point : @math.Vec2,
  filter : QueryFilter,
  best : NearestPolygon?,
) -> NearestPolygon? {
  if best is Some(hit) &&
    node.bounds().distance_squared(point) > hit.distance_squared {
    return best
  }
  match node {
    Leaf(_, id) => {
      if mesh.polygon_cost(id, filter) is None {
        return best
      }
      let candidate = mesh.nearest_on_polygon(id, point)
      if best is Some(hit) &&
        (
          candidate.distance_squared > hit.distance_squared ||
          (
            candidate.distance_squared == hit.distance_squared &&
            id >= hit.polygon
          )
        ) {
        best
      } else {
        Some(candidate)
      }
    }
    Branch(_, left, right) => {
      let (near, far) = if left.bounds().distance_squared(point) <=
        right.bounds().distance_squared(point) {
        (left, right)
      } else {
        (right, left)
      }
      choose_nearest(
        mesh,
        far,
        point,
        filter,
        choose_nearest(mesh, near, point, filter, best),
      )
    }
  }
}

///|
/// Projects a finite point (within the mesh coordinate range) onto the
/// nearest passable polygon in the balanced bounding-volume tree.
pub fn NavMesh::nearest_polygon(
  self : NavMesh,
  point : @math.Vec2,
  filter~ : QueryFilter = Default::default(),
) -> NearestPolygon? {
  if !point.is_finite() || point.x.abs() > 1.0e100 || point.y.abs() > 1.0e100 {
    return None
  }
  choose_nearest(self, self.tree, point, filter, None)
}

///|
fn collect_containing(
  mesh : NavMesh,
  node : BvTree,
  point : @math.Vec2,
  filter : QueryFilter,
  result : Array[Int32],
) -> Unit {
  if !node.bounds().contains(point) {
    return
  }
  match node {
    Leaf(_, id) =>
      if mesh.polygon_cost(id, filter) is Some(_) &&
        @math.contains_convex(mesh.polygon_vertices(id).unwrap(), point) {
        result.push(id)
      }
    Branch(_, left, right) => {
      collect_containing(mesh, left, point, filter, result)
      collect_containing(mesh, right, point, filter, result)
    }
  }
}

///|
/// Returns all passable polygons covering the point, ordered by index.
pub fn NavMesh::containing_polygons(
  self : NavMesh,
  point : @math.Vec2,
  filter~ : QueryFilter = Default::default(),
) -> Array[Int32] {
  let result : Array[Int32] = []
  collect_containing(self, self.tree, point, filter, result)
  result.sort()
  result
}

///|
/// Finds a passable polygon containing a point, including its boundary.
/// A shared boundary is assigned to the lowest passable polygon index.
pub fn NavMesh::locate_polygon(
  self : NavMesh,
  point : @math.Vec2,
  filter~ : QueryFilter = Default::default(),
) -> Int32? {
  self.containing_polygons(point, filter~).get(0)
}
