///|
#derive(Debug, Eq)
pub(all) suberror FormatError {
  InvalidJsonMap(String)
  InvalidObj(line~ : Int32, message~ : String)
}

///|
#derive(Debug, Eq)
pub(all) struct Map2D {
  boundary : Array[@math.Vec2]
  holes : Array[Array[@math.Vec2]]
}

///|
fn parse_ring(value : Json) -> Array[@math.Vec2] raise FormatError {
  guard value is Array(points) else {
    raise InvalidJsonMap("each ring must be an array of points")
  }
  let ring : Array[@math.Vec2] = []
  for point in points {
    match point {
      Array([Number(x, ..), Number(y, ..)]) if x.is_finite() && y.is_finite() =>
        ring.push(@math.Vec2::new(x, y))
      _ => raise InvalidJsonMap("each point must be a pair of finite numbers")
    }
  }
  if ring.length() < 3 {
    raise InvalidJsonMap("each ring requires at least three points")
  }
  ring
}

///|
/// Parses a JSON object containing a boundary and an optional array of holes.
/// Geometric validity is checked when the map is triangulated.
pub fn parse_map_json(source : StringView) -> Map2D raise FormatError {
  let parsed = @json.parse(source, reject_duplicate_keys=true) catch {
    _ => raise InvalidJsonMap("invalid JSON")
  }
  guard parsed is Object(fields) && fields.get("boundary") is Some(value) else {
    raise InvalidJsonMap("a boundary field is required")
  }
  let boundary = parse_ring(value)
  let holes : Array[Array[@math.Vec2]] = []
  match fields.get("holes") {
    None => ()
    Some(Array(rings)) =>
      for ring in rings {
        holes.push(parse_ring(ring))
      }
    Some(_) => raise InvalidJsonMap("holes must be an array of rings")
  }
  { boundary, holes, }
}
