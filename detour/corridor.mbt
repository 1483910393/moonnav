///|
#derive(Debug, Eq)
pub(all) suberror QueryError {
  PointOutside(@math.Vec2)
  Unreachable(start~ : @math.Vec2, goal~ : @math.Vec2)
}

///|
#derive(Debug, Eq)
pub(all) struct Corridor {
  polygons : Array[Int32]
  portals : Array[@mesh.Portal]
}

///|
#derive(Eq)
priv struct Entry {
  id : Int32
  cost : Double
  estimate : Double
}

///|
impl Compare for Entry with fn compare(self, other) {
  // The standard queue pops the greatest element. Reverse the comparison,
  // including the ID tie-breaker, to visit the smallest estimate first.
  let order = other.estimate.compare(self.estimate)
  if order == 0 {
    other.id.compare(self.id)
  } else {
    order
  }
}

///|
fn portal_midpoint(portal : @mesh.Portal) -> @math.Vec2 {
  @math.Vec2::new(
    (portal.left.x + portal.right.x) * 0.5,
    (portal.left.y + portal.right.y) * 0.5,
  )
}

///|
fn reconstruct_corridor(
  last : Int32,
  incoming : Array[@mesh.Portal?],
) -> Corridor {
  let polygons = [last]
  let portals : Array[@mesh.Portal] = []
  let mut id = last
  while incoming[id] is Some(portal) {
    portals.push(portal)
    id = portal.from
    polygons.push(id)
  }
  { polygons: polygons.rev(), portals: portals.rev(), }
}

///|
/// Finds a connected corridor using A* with polygon centers and portal
/// midpoints. Edges are weighted by the area costs of the traversed polygons.
pub fn find_corridor(
  mesh : @mesh.NavMesh,
  start : @math.Vec2,
  goal : @math.Vec2,
  filter~ : @mesh.QueryFilter = Default::default(),
) -> Corridor raise QueryError {
  let starts = mesh.containing_polygons(start, filter~)
  let goals = mesh.containing_polygons(goal, filter~)
  if starts.is_empty() {
    raise PointOutside(start)
  }
  if goals.is_empty() {
    raise PointOutside(goal)
  }
  let count = mesh.polygon_count()
  let is_goal = Array::make(count, false)
  for id in goals {
    is_goal[id] = true
  }
  let open : @priority_queue.PriorityQueue[Entry] = Default::default()
  let best : Array[Double?] = Array::make(count, None)
  let incoming : Array[@mesh.Portal?] = Array::make(count, None)
  let minimum = filter.minimum_cost()
  let mut finish : (Int32, Double)? = None
  for id in starts {
    if is_goal[id] {
      return { polygons: [id], portals: [], }
    }
    let center = mesh.center(id).unwrap()
    let cost = start.distance(center) * mesh.polygon_cost(id, filter).unwrap()
    best[id] = Some(cost)
    open.push({ id, cost, estimate: cost + center.distance(goal) * minimum, })
  }
  while open.pop() is Some(entry) {
    if best[entry.id] != Some(entry.cost) {
      continue
    }
    if finish is Some((_, cost)) && entry.estimate >= cost {
      break
    }
    let center = mesh.center(entry.id).unwrap()
    let weight = mesh.polygon_cost(entry.id, filter).unwrap()
    if is_goal[entry.id] {
      let cost = entry.cost + center.distance(goal) * weight
      if finish is None || (finish is Some((_, previous)) && cost < previous) {
        finish = Some((entry.id, cost))
      }
    }
    for edge in mesh.portals(entry.id) {
      guard mesh.polygon_cost(edge.to, filter) is Some(to_weight) else {
        continue
      }
      let midpoint = portal_midpoint(edge)
      let to_center = mesh.center(edge.to).unwrap()
      let cost = entry.cost +
        center.distance(midpoint) * weight +
        midpoint.distance(to_center) * to_weight
      if best[edge.to] is Some(previous) && previous <= cost {
        continue
      }
      best[edge.to] = Some(cost)
      incoming[edge.to] = Some(edge)
      open.push({
        id: edge.to,
        cost,
        estimate: cost + to_center.distance(goal) * minimum,
      })
    }
  }
  guard finish is Some((last, _)) else { raise Unreachable(start~, goal~) }
  reconstruct_corridor(last, incoming)
}
