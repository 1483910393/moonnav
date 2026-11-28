///|
pub struct QueryFilter {
  priv include_flags : UInt32
  priv exclude_flags : UInt32
  priv costs : Map[Int32, Double]
  priv min_cost : Double
}

///|
/// A polygon is passable if it has an included flag and no excluded flags.
/// Area costs must be finite, positive multipliers; unspecified areas cost 1.
pub fn QueryFilter::new(
  include_flags~ : UInt32 = 0xffff_ffffU,
  exclude_flags~ : UInt32 = 0U,
  area_costs~ : Array[(Int32, Double)] = [],
) -> QueryFilter raise MeshError {
  let costs : Map[Int32, Double] = Map([])
  let mut min_cost = 1.0
  for entry in area_costs {
    let (area, cost) = entry
    if !cost.is_finite() || cost <= 0.0 || cost > 1.0e100 {
      raise InvalidFilter(
        "area cost must be positive, finite and at most 1.0e100",
      )
    }
    costs[area] = cost
    if cost < min_cost {
      min_cost = cost
    }
  }
  { include_flags, exclude_flags, costs, min_cost, }
}

///|
pub impl Default for QueryFilter with fn default() {
  {
    include_flags: 0xffff_ffffU,
    exclude_flags: 0U,
    costs: Map([]),
    min_cost: 1.0,
  }
}

///|
pub fn QueryFilter::minimum_cost(self : QueryFilter) -> Double {
  self.min_cost
}

///|
pub fn NavMesh::polygon_cost(
  self : NavMesh,
  id : Int32,
  filter : QueryFilter,
) -> Double? {
  guard self.polygons.get(id) is Some(polygon) else { return None }
  if (polygon.flags & filter.include_flags) == 0U ||
    (polygon.flags & filter.exclude_flags) != 0U {
    return None
  }
  Some(filter.costs.get(polygon.area).unwrap_or(1.0))
}
