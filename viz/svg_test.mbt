///|
test "SVG emits standalone mesh geometry and optional route layers" {
  let boundary = [
    @math.Vec2::new(0, 0),
    @math.Vec2::new(10, 0),
    @math.Vec2::new(10, 10),
    @math.Vec2::new(0, 10),
  ]
  let mesh = @mesh.build_navmesh_2d(boundary, [])
  let route = @detour.find_path(
    mesh,
    @math.Vec2::new(1, 2),
    @math.Vec2::new(9, 3),
  )
  let svg = @viz.render_svg(mesh, path=route)
  assert_true(svg.has_prefix("<svg xmlns=\"http://www.w3.org/2000/svg\""))
  assert_true(svg.contains("<polygon "))
  assert_true(svg.contains("<polyline "))
  assert_true(
    svg.contains("cx=\"1\" cy=\"-2\"") || svg.contains("cx=\"1.0\" cy=\"-2.0\""),
  )
  assert_true(svg.has_suffix("</svg>\n"))
  assert_false(@viz.render_svg(mesh).contains("<polyline "))
}
