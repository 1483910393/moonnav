///|
fn svg_points(points : Array[@math.Vec2]) -> String {
  let output = StringBuilder()
  for i in 0..<points.length() {
    if i > 0 {
      output.write_char(' ')
    }
    let p = points[i]
    output.write_string("\{p.x},\{-p.y}")
  }
  output.to_string()
}

///|
/// Renders a mesh and an optional path and corridor as standalone SVG.
/// World Y increases upwards. The output uses the mesh bounds for framing.
pub fn render_svg(mesh : @mesh.NavMesh, path? : @detour.PathResult) -> String {
  let polygons : Array[Array[@math.Vec2]] = []
  let first = mesh.polygon_vertices(0).unwrap()[0]
  let mut bounds = @math.Aabb2::from_point(first)
  let corridor : Map[Int32, Bool] = Map([])
  if path is Some(result) {
    for id in result.corridor.polygons {
      corridor[id] = true
    }
  }
  for i in 0..<mesh.polygon_count() {
    let polygon = mesh.polygon_vertices(i).unwrap()
    for p in polygon {
      bounds = bounds.union(@math.Aabb2::from_point(p))
    }
    polygons.push(polygon)
  }
  let width = bounds.max.x - bounds.min.x
  let height = bounds.max.y - bounds.min.y
  let span = if width > height { width } else { height }
  let padding = span * 0.07
  let stroke = span * 0.007
  let radius = span * 0.022
  let x = bounds.min.x - padding
  let y = -bounds.max.y - padding
  let w = width + 2 * padding
  let h = height + 2 * padding
  let svg = StringBuilder()
  svg.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"\{x} \{y} \{w} \{h}\" role=\"img\">\n",
  )
  svg.write_string("<title>MoonNav navigation mesh</title>\n")
  if path is Some(result) {
    svg.write_string(
      "<desc>\{polygons.length()} polygons; path length \{result.length}; \{result.points.length()} waypoints.</desc>\n",
    )
  }
  svg.write_string(
    "<rect x=\"\{x}\" y=\"\{y}\" width=\"\{w}\" height=\"\{h}\" fill=\"#14202c\"/>\n",
  )
  svg.write_string(
    "<g stroke=\"#3c6872\" stroke-width=\"\{stroke}\" stroke-linejoin=\"round\">\n",
  )
  for i in 0..<polygons.length() {
    let fill = if corridor.contains(i) { "#357f76" } else { "#b7dfd3" }
    svg.write_string(
      "<polygon points=\"\{svg_points(polygons[i])}\" fill=\"\{fill}\"/>\n",
    )
  }
  svg.write_string("</g>\n")
  if path is Some(result) {
    let points = result.points
    svg.write_string(
      "<polyline points=\"\{svg_points(points)}\" fill=\"none\" stroke=\"#ffce6b\" stroke-width=\"\{stroke * 2.5}\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>\n",
    )
    if points.get(0) is Some(start) {
      svg.write_string(
        "<circle cx=\"\{start.x}\" cy=\"\{-start.y}\" r=\"\{radius}\" fill=\"#ffffff\"/>\n",
      )
    }
    if points.last() is Some(goal) {
      svg.write_string(
        "<circle cx=\"\{goal.x}\" cy=\"\{-goal.y}\" r=\"\{radius}\" fill=\"#ffce6b\"/>\n",
      )
    }
  }
  svg.write_string("</svg>\n")
  svg.to_string()
}
