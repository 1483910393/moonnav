///|
fn main raise {
  let source =
    #|{
    #|  "boundary": [[0,0], [16,0], [16,10], [0,10]],
    #|  "holes": [[[5,2], [11,2], [11,6], [5,6]]]
    #|}
  let map = @moonnav.parse_map_json(source)
  let mesh = @moonnav.build_navmesh_2d(map.boundary, map.holes)
  let start = @moonnav.Vec2::new(2, 3)
  let goal = @moonnav.Vec2::new(14, 3)
  let path = @moonnav.find_path(mesh, start, goal)
  if @env.args().last() == Some("summary") {
    println("Polygons: \{mesh.polygon_count()}")
    println("Corridor polygons: \{path.corridor.polygons.length()}")
    println("Path length: \{path.length}")
    for point in path.points {
      println("(\{point.x}, \{point.y})")
    }
  } else {
    println(@moonnav.render_svg(mesh, path~))
  }
}
