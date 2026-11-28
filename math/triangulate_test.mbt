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
test "ear clipping preserves area with two holes and either input winding" {
  let boundary = rectangle(0, 0, 20, 10).rev()
  let holes = [rectangle(2, 2, 6, 8), rectangle(12, 3, 17, 7).rev()]
  let geometry = @math.triangulate(boundary, holes)
  let mut doubled_area = 0.0
  for triangle in geometry.triangles {
    let a = geometry.vertices[triangle[0]]
    let b = geometry.vertices[triangle[1]]
    let c = geometry.vertices[triangle[2]]
    let center = @math.Vec2::new((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3)
    assert_eq(@math.orient2d(a, b, c), 1)
    for hole in holes {
      assert_eq(@math.locate_point(hole, center), @math.Outside)
    }
    doubled_area += (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
  }
  assert_eq(geometry.triangles.length(), 14)
  assert_eq(doubled_area, 312.0)
}

///|
test "ring normalization removes straight vertices and rejects crossed edges" {
  let square = rectangle(0, 0, 3, 3)
  let bottom = @math.Vec2::new(1, 0)
  assert_eq(
    @math.normalize_ring([
      square[0],
      bottom,
      square[1],
      square[2],
      square[3],
      square[0],
    ]),
    square,
  )
  try
    @math.triangulate([square[0], square[2], square[1], square[3]], [])
  catch {
    @math.InvalidRing(_) => ()
    _ => fail("expected invalid ring")
  } noraise {
    _ => fail("self-crossing ring was accepted")
  }
}

///|
test "holes may not touch the outline or each other" {
  let boundary = rectangle(0, 0, 10, 10)
  for
    holes in [
      [rectangle(0, 1, 2, 3)],
      [rectangle(1, 1, 4, 4), rectangle(4, 2, 6, 3)],
      [rectangle(1, 1, 8, 8), rectangle(2, 2, 3, 3)],
    ] {
    try @math.triangulate(boundary, holes) catch {
      @math.InvalidHole(_) => ()
      _ => fail("expected invalid hole")
    } noraise {
      _ => fail("touching or nested holes were accepted")
    }
  }
}

///|
test "self-intersecting stars and repeated positions are not convex" {
  let points = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(4, 0),
    @math.Vec2::new(5, 3),
    @math.Vec2::new(2, 5),
    @math.Vec2::new(-1, 3),
  ]
  assert_true(@math.is_convex(points))
  assert_false(
    @math.is_convex([points[0], points[2], points[4], points[1], points[3]]),
  )
  let repeated = points.copy()
  repeated.push(points[0])
  assert_false(@math.is_convex(repeated))
}
