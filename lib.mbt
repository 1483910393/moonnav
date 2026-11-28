///|
pub using @math {type Vec2, type Vec3, type GeometryError}

///|
pub using @mesh {
  type MeshError,
  type NavMesh,
  type NearestPolygon,
  type QueryFilter,
  build_navmesh_2d,
}

///|
pub using @detour {type QueryError, type PathResult, find_path}

///|
pub using @io {
  type FormatError,
  type Map2D,
  type TriMesh,
  parse_map_json,
  parse_obj,
}

///|
pub using @viz {render_svg}
