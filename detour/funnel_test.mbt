///|
test "funnel retains only the turn needed to clear a corner" {
  let start = @math.Vec2::new(0, 0)
  let goal = @math.Vec2::new(2, 4)
  let portals : Array[@mesh.Portal] = [
    {
      from: 0,
      to: 1,
      left: @math.Vec2::new(1, 1),
      right: @math.Vec2::new(1, -1),
    },
  ]
  json_inspect(@detour.string_pull(start, goal, portals), content=[
    { "x": 0, "y": 0 },
    { "x": 1, "y": 1 },
    { "x": 2, "y": 4 },
  ])
  assert_eq(@detour.string_pull(start, start, []), [start])
}

///|
test "smoothed paths remain walkable in both directions around a hole" {
  let boundary = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(12, 0),
    @math.Vec2::new(12, 8),
    @math.Vec2::new(0, 8),
  ]
  let obstacle = [
    @math.Vec2::new(4, 2),
    @math.Vec2::new(8, 2),
    @math.Vec2::new(8, 6),
    @math.Vec2::new(4, 6),
  ]
  let mesh = @mesh.build_navmesh_2d(boundary, [obstacle])
  let a = @math.Vec2::new(1, 4)
  let b = @math.Vec2::new(11, 4)
  for pair in [(a, b), (b, a)] {
    let (start, goal) = pair
    let result = @detour.find_path(mesh, start, goal)
    assert_eq(result.points[0], start)
    assert_eq(result.points.last(), Some(goal))
    assert_eq(result.points.length(), 4)
    assert_true(
      (result.length - (a.distance(@math.Vec2::new(4, 2)) * 2 + 4)).abs() <
      1.0e-9,
    )
    for i in 1..<result.points.length() {
      let p = result.points[i - 1]
      let q = result.points[i]
      for j in 0..<=20 {
        let t = j.to_double() / 20
        let point = @math.Vec2::new(
          p.x + (q.x - p.x) * t,
          p.y + (q.y - p.y) * t,
        )
        assert_true(mesh.locate_polygon(point) is Some(_))
      }
    }
  }
}
