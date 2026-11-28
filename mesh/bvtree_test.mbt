///|
test "nearest projects onto a traversable edge and locate distinguishes holes" {
  let boundary = rectangle(0, 0, 10, 8)
  let hole = rectangle(3, 2, 7, 6)
  let mesh = @mesh.build_navmesh_2d(boundary, [hole])
  let outside = @math.Vec2::new(-2, 3)
  let nearest = mesh.nearest_polygon(outside).unwrap()
  assert_eq(nearest.point, @math.Vec2::new(0, 3))
  assert_eq(nearest.distance_squared, 4.0)
  let center = @math.Vec2::new(5, 4)
  assert_eq(mesh.locate_polygon(center), None)
  assert_eq(mesh.nearest_polygon(center).unwrap().distance_squared, 4.0)
  let blocked = @mesh.QueryFilter::new(exclude_flags=1U)
  assert_eq(mesh.nearest_polygon(center, filter=blocked), None)
}
