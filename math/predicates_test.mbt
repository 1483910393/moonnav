///|
test "orientation handles subnormal products, overflow and nearly collinear input" {
  let origin = @math.Vec2::new(0, 0)
  assert_eq(
    @math.orient2d(
      origin,
      @math.Vec2::new(1.0e-220, 0),
      @math.Vec2::new(0, 1.0e-220),
    ),
    1,
  )
  assert_eq(
    @math.orient2d(
      origin,
      @math.Vec2::new(1.0e220, 0),
      @math.Vec2::new(0, 1.0e220),
    ),
    1,
  )
  let a = @math.Vec2::new(1.0e12, 1.0e12 + 1)
  let b = @math.Vec2::new(1.0e12 + 1, 1.0e12 + 2)
  assert_eq(@math.orient2d(origin, a, b), -1)
  assert_eq(@math.orient2d(origin, b, a), 1)
}

///|
test "closed segment predicates and convex polygon containment" {
  let a = @math.Vec2::new(0, 0)
  let b = @math.Vec2::new(2, 0)
  let c = @math.Vec2::new(2, 2)
  let d = @math.Vec2::new(0, 2)
  assert_true(@math.segments_intersect(a, c, b, d))
  assert_true(@math.segments_intersect(a, b, b, c))
  assert_true(
    @math.segments_intersect(a, b, @math.Vec2::new(1, 0), @math.Vec2::new(3, 0)),
  )
  assert_false(@math.segments_intersect(a, b, c, d))
  assert_true(@math.contains_convex([a, b, c, d], b))
  assert_false(@math.contains_convex([a, b, c, d], @math.Vec2::new(3, 1)))
}
