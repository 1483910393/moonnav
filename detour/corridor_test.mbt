///|
test "shared vertex can start in either component and disconnected endpoints fail" {
  let points = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(2, 0),
    @math.Vec2::new(1, 2),
    @math.Vec2::new(3, 2),
    @math.Vec2::new(2, 4),
  ]
  let mesh = @mesh.NavMesh::from_polygons(points, [
    { vertices: [0, 1, 2], area: 0, flags: 1U, },
    { vertices: [2, 3, 4], area: 0, flags: 1U, },
  ])
  let goal = @math.Vec2::new(2, 3)
  let corridor = @detour.find_corridor(mesh, points[2], goal)
  assert_eq(corridor.polygons, [1])
  let start = @math.Vec2::new(1, 1)
  try @detour.find_corridor(mesh, start, goal) catch {
    @detour.Unreachable(start=actual_start, goal=actual_goal) => {
      assert_eq(actual_start, start)
      assert_eq(actual_goal, goal)
    }
    _ => fail("expected disconnected polygons")
  } noraise {
    _ => fail("unexpected corridor")
  }
}

///|
test "excluded endpoint fails and an obstacle produces an adjacent corridor" {
  let bounds = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(10, 0),
    @math.Vec2::new(10, 8),
    @math.Vec2::new(0, 8),
  ]
  let hole = [
    @math.Vec2::new(3, 2),
    @math.Vec2::new(7, 2),
    @math.Vec2::new(7, 6),
    @math.Vec2::new(3, 6),
  ]
  let mesh = @mesh.build_navmesh_2d(bounds, [hole])
  let start = @math.Vec2::new(1, 4)
  let goal = @math.Vec2::new(9, 4)
  let corridor = @detour.find_corridor(mesh, start, goal)
  assert_true(corridor.portals.length() >= 2)
  assert_eq(corridor.polygons.length(), corridor.portals.length() + 1)
  for i in 0..<corridor.portals.length() {
    assert_eq(corridor.portals[i].from, corridor.polygons[i])
    assert_eq(corridor.portals[i].to, corridor.polygons[i + 1])
  }
  let filter = @mesh.QueryFilter::new(exclude_flags=1U)
  try @detour.find_corridor(mesh, start, goal, filter~) catch {
    @detour.PointOutside(point) => assert_eq(point, start)
    _ => fail("expected excluded endpoint")
  } noraise {
    _ => fail("unexpected corridor")
  }
}

///|
test "area weighting selects the cheaper route around an obstacle" {
  let points : Array[@math.Vec2] = []
  for y in 0..<4 {
    for x in 0..<4 {
      points.push(@math.Vec2::new(x.to_double(), y.to_double()))
    }
  }
  let specs : Array[@mesh.PolygonSpec] = []
  for y in 0..<3 {
    for x in 0..<3 {
      if x == 1 && y == 1 {
        continue
      }
      let i = y * 4 + x
      specs.push({ vertices: [i, i + 1, i + 5, i + 4], area: y, flags: 1U, })
    }
  }
  let mesh = @mesh.NavMesh::from_polygons(points, specs)
  let start = @math.Vec2::new(0.5, 1.5)
  let goal = @math.Vec2::new(2.5, 1.5)
  let cheap_top = @mesh.QueryFilter::new(area_costs=[(0, 20.0)])
  let cheap_bottom = @mesh.QueryFilter::new(area_costs=[(2, 20.0)])
  assert_eq(
    @detour.find_corridor(mesh, start, goal, filter=cheap_top).polygons,
    [3, 5, 6, 7, 4],
  )
  assert_eq(
    @detour.find_corridor(mesh, start, goal, filter=cheap_bottom).polygons,
    [3, 0, 1, 2, 4],
  )
}
