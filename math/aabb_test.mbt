///|
test "AABB union and distance use both axes" {
  let a = @math.Aabb2::from_point(@math.Vec2::new(1, 2))
  let b = @math.Aabb2::from_point(@math.Vec2::new(3, 5))
  let bounds = a.union(b)
  assert_true(bounds.contains(@math.Vec2::new(3, 2)))
  assert_eq(bounds.distance_squared(@math.Vec2::new(4, 7)), 5.0)
  assert_eq(@math.Vec3::new(1, 4, 7).xz().on_ground().y, 0.0)
}
