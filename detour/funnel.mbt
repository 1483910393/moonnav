///|
fn append_distinct(path : Array[@math.Vec2], point : @math.Vec2) -> Unit {
  if path.last() != Some(point) {
    path.push(point)
  }
}

///|
/// Pulls a taut path through an oriented corridor. The portals must be ordered
/// from start to goal; a straight path keeps just the endpoints.
pub fn string_pull(
  start : @math.Vec2,
  goal : @math.Vec2,
  portals : Array[@mesh.Portal],
) -> Array[@math.Vec2] {
  let result = [start]
  let mut apex = start
  let mut left = start
  let mut right = start
  let mut left_index = -1
  let mut right_index = -1
  let mut i = 0
  while i <= portals.length() {
    let (next_left, next_right) = match portals.get(i) {
      Some(portal) => (portal.left, portal.right)
      None => (goal, goal)
    }
    if @math.orient2d(apex, right, next_right) >= 0 {
      if right == apex || @math.orient2d(apex, left, next_right) < 0 {
        right = next_right
        right_index = i
      } else {
        append_distinct(result, left)
        apex = left
        right = apex
        right_index = left_index
        i = left_index + 1
        continue
      }
    }
    if @math.orient2d(apex, left, next_left) <= 0 {
      if left == apex || @math.orient2d(apex, right, next_left) > 0 {
        left = next_left
        left_index = i
      } else {
        append_distinct(result, right)
        apex = right
        left = apex
        left_index = right_index
        i = right_index + 1
        continue
      }
    }
    i += 1
  }
  append_distinct(result, goal)
  result
}

///|
#derive(Debug, Eq)
pub(all) struct PathResult {
  corridor : Corridor
  points : Array[@math.Vec2]
  length : Double
}

///|
/// Combines corridor A* and funnel string-pulling. Path length is geometric
/// and can differ from the area-weighted cost used to select the corridor.
pub fn find_path(
  mesh : @mesh.NavMesh,
  start : @math.Vec2,
  goal : @math.Vec2,
  filter~ : @mesh.QueryFilter = Default::default(),
) -> PathResult raise QueryError {
  let corridor = find_corridor(mesh, start, goal, filter~)
  let points = string_pull(start, goal, corridor.portals)
  let mut length = 0.0
  for i in 1..<points.length() {
    length += points[i - 1].distance(points[i])
  }
  { corridor, points, length, }
}
