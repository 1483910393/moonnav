///|
fn rectangle(
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
) -> Array[@math.Vec2] {
  [
    @math.Vec2::new(x1, y1),
    @math.Vec2::new(x2, y1),
    @math.Vec2::new(x2, y2),
    @math.Vec2::new(x1, y2),
  ]
}

///|
test "convex merging respects the polygon vertex cap" {
  let boundary = rectangle(0, 0, 12, 8)
  let hole = rectangle(4, 2, 8, 6)
  let triangles = @mesh.build_navmesh_2d(boundary, [hole], max_vertices=3)
  let merged = @mesh.build_navmesh_2d(boundary, [hole])
  assert_eq(triangles.polygon_count(), 8)
  assert_true(merged.polygon_count() < triangles.polygon_count())
  for id in 0..<merged.polygon_count() {
    let polygon = merged.polygon_vertices(id).unwrap()
    assert_true(@math.is_convex(polygon))
    assert_true(polygon.length() <= 6)
    assert_false(@math.contains_convex(polygon, @math.Vec2::new(6, 4)))
    for portal in merged.portals(id) {
      assert_true(
        merged
        .portals(portal.to)
        .any(back => {
          back.to == id &&
          back.right == portal.left &&
          back.left == portal.right
        }),
      )
    }
  }
}

///|
test "a convex rectangle is reduced to one polygon" {
  let mesh = @mesh.build_navmesh_2d(rectangle(0, 0, 3, 3), [])
  assert_eq(mesh.polygon_count(), 1)
  assert_eq(mesh.polygon_vertices(0).unwrap().length(), 4)
}
