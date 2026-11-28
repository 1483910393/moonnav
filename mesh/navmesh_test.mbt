///|
test "opposite polygon edges form reciprocal portals and preserve flags" {
  let points = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(2, 0),
    @math.Vec2::new(2, 2),
    @math.Vec2::new(0, 2),
  ]
  let mesh = @mesh.NavMesh::from_polygons(points, [
    { vertices: [0, 1, 2], area: 0, flags: 1U, },
    { vertices: [0, 2, 3], area: 3, flags: 2U, },
  ])
  let forward = mesh.portals(0)[0]
  let backward = mesh.portals(1)[0]
  assert_eq(forward.to, 1)
  assert_eq(forward.left, points[0])
  assert_eq(forward.left, backward.right)
  let filter = @mesh.QueryFilter::new(exclude_flags=1U, area_costs=[(3, 2.5)])
  assert_eq(mesh.polygon_cost(0, filter), None)
  assert_eq(mesh.polygon_cost(1, filter), Some(2.5))
  let vertices = mesh.polygon_vertices(0).unwrap()
  vertices[0] = @math.Vec2::new(8, 8)
  assert_eq(mesh.polygon_vertices(0).unwrap()[0], points[0])
}

///|
test "nonmanifold shared edges are rejected" {
  let points = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(2, 0),
    @math.Vec2::new(2, 2),
    @math.Vec2::new(0, 2),
  ]
  try
    @mesh.NavMesh::from_polygons(points, [
      { vertices: [0, 1, 2], area: 0, flags: 1U, },
      { vertices: [0, 2, 3], area: 0, flags: 1U, },
      { vertices: [0, 2, 3], area: 0, flags: 1U, },
    ])
  catch {
    @mesh.InvalidMesh(_) => ()
    _ => fail("expected invalid mesh")
  } noraise {
    _ => fail("expected nonmanifold edge rejection")
  }
}
