# MoonNav API example

```mbt check
///|
test "load a room, bake a mesh and obtain a route around an obstacle" {
  let map = @moonnav.parse_map_json(
    (
      #|{"boundary":[[0,0],[12,0],[12,8],[0,8]],"holes":[[[4,2],[8,2],[8,6],[4,6]]]}
    ),
  )
  let mesh = @moonnav.build_navmesh_2d(map.boundary, map.holes)
  let start = @moonnav.Vec2::new(1, 3)
  let goal = @moonnav.Vec2::new(11, 3)
  let path = @moonnav.find_path(mesh, start, goal)
  assert_eq(path.points[0], start)
  assert_eq(path.points.last(), Some(goal))
  assert_eq(path.points.length(), 4)
  assert_true(@moonnav.render_svg(mesh, path~).contains("<polyline "))
}
```
