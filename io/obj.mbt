///|
#derive(Debug, Eq)
pub(all) struct TriMesh {
  vertices : Array[@math.Vec3]
  triangles : Array[(Int32, Int32, Int32)]
}

///|
fn obj_number(input : StringView, line : Int32) -> Double raise FormatError {
  let number = @string.parse_double(input) catch {
    _ => raise InvalidObj(line~, message="invalid coordinate")
  }
  if !number.is_finite() || number.abs() > 1.0e100 {
    raise InvalidObj(line~, message="coordinate is outside the supported range")
  }
  number
}

///|
fn obj_index(
  input : StringView,
  count : Int32,
  line : Int32,
) -> Int32 raise FormatError {
  let index = @string.parse_int(input) catch {
    _ => raise InvalidObj(line~, message="invalid face index")
  }
  let resolved = if index > 0 { index - 1 } else { count + index }
  if index == 0 || resolved < 0 || resolved >= count {
    raise InvalidObj(line~, message="face index is out of range")
  }
  resolved
}

///|
fn face_index(
  token : StringView,
  v : Int32,
  vt : Int32,
  vn : Int32,
  line : Int32,
) -> Int32 raise FormatError {
  match token.split("/").to_array() {
    [position] => obj_index(position, v, line)
    [position, texcoord] => {
      ignore(obj_index(texcoord, vt, line))
      obj_index(position, v, line)
    }
    [position, texcoord, normal] => {
      if !texcoord.is_empty() {
        ignore(obj_index(texcoord, vt, line))
      }
      ignore(obj_index(normal, vn, line))
      obj_index(position, v, line)
    }
    _ => raise InvalidObj(line~, message="invalid face element")
  }
}

///|
fn dominant_projection(points : Array[@math.Vec3]) -> (Int32, Bool) {
  let origin = points[0]
  let mut nx = 0.0
  let mut ny = 0.0
  let mut nz = 0.0
  for i in 1..<(points.length() - 1) {
    let p = points[i]
    let q = points[i + 1]
    let ax = p.x - origin.x
    let ay = p.y - origin.y
    let az = p.z - origin.z
    let bx = q.x - origin.x
    let by = q.y - origin.y
    let bz = q.z - origin.z
    nx += ay * bz - az * by
    ny += az * bx - ax * bz
    nz += ax * by - ay * bx
  }
  if nx.abs() >= ny.abs() && nx.abs() >= nz.abs() {
    (0, nx < 0.0)
  } else if ny.abs() >= nz.abs() {
    (1, ny < 0.0)
  } else {
    (2, nz < 0.0)
  }
}

///|
fn triangulate_face(
  indices : Array[Int32],
  vertices : Array[@math.Vec3],
  line : Int32,
) -> Array[(Int32, Int32, Int32)] raise FormatError {
  let points = indices.map(i => vertices[i])
  let (axis, reversed) = dominant_projection(points)
  let projected = points.map(p => {
    match axis {
      0 => @math.Vec2::new(p.y, p.z)
      1 => @math.Vec2::new(p.z, p.x)
      _ => @math.Vec2::new(p.x, p.y)
    }
  })
  let result = @math.triangulate(projected, []) catch {
    _ =>
      raise InvalidObj(
        line~,
        message="face must have a simple nondegenerate projection",
      )
  }
  let ids = result.vertices.map(point => {
    // Triangulation only reorders or removes source vertices.
    let position = projected.search(point).unwrap()
    indices[position]
  })
  result.triangles.map(triangle => {
    let a = ids[triangle[0]]
    let b = ids[triangle[1]]
    let c = ids[triangle[2]]
    if reversed {
      (a, c, b)
    } else {
      (a, b, c)
    }
  })
}

///|
/// Reads Wavefront positions and faces. Positive and relative indices, face
/// texture/normal references, and simple planar n-gons are supported.
/// Texture coordinates, normals, and materials are omitted from the result.
pub fn parse_obj(source : StringView) -> TriMesh raise FormatError {
  let vertices : Array[@math.Vec3] = []
  let triangles : Array[(Int32, Int32, Int32)] = []
  let mut textures = 0
  let mut normals = 0
  let mut line = 0
  for raw in source.split("\n") {
    line += 1
    let body = match raw.split_once("#") {
      Some((text, _)) => text
      None => raw
    }
    let tokens = body
      .trim()
      .replace_all(old="\t", new=" ")
      .split(" ")
      .filter(token => !token.is_empty())
      .to_array()
    guard tokens.get(0) is Some(record) else { continue }
    match record.to_owned() {
      "v" => {
        if tokens.length() != 4 && tokens.length() != 5 {
          raise InvalidObj(
            line~,
            message="vertex must contain x, y, z and optional w",
          )
        }
        let w = if tokens.length() == 5 {
          obj_number(tokens[4], line)
        } else {
          1.0
        }
        if w == 0.0 {
          raise InvalidObj(
            line~,
            message="homogeneous position has zero weight",
          )
        }
        let point = @math.Vec3::new(
          obj_number(tokens[1], line) / w,
          obj_number(tokens[2], line) / w,
          obj_number(tokens[3], line) / w,
        )
        if !point.x.is_finite() ||
          !point.y.is_finite() ||
          !point.z.is_finite() ||
          point.x.abs() > 1.0e100 ||
          point.y.abs() > 1.0e100 ||
          point.z.abs() > 1.0e100 {
          raise InvalidObj(
            line~,
            message="homogeneous position is outside the supported range",
          )
        }
        vertices.push(point)
      }
      "vt" => {
        if tokens.length() < 2 || tokens.length() > 4 {
          raise InvalidObj(
            line~,
            message="texture coordinate requires one to three values",
          )
        }
        for i in 1..<tokens.length() {
          ignore(obj_number(tokens[i], line))
        }
        textures += 1
      }
      "vn" => {
        if tokens.length() != 4 {
          raise InvalidObj(line~, message="normal requires three values")
        }
        for i in 1..<tokens.length() {
          ignore(obj_number(tokens[i], line))
        }
        normals += 1
      }
      "f" => {
        if tokens.length() < 4 {
          raise InvalidObj(
            line~,
            message="face requires at least three vertices",
          )
        }
        let ids : Array[Int32] = []
        for i in 1..<tokens.length() {
          ids.push(
            face_index(tokens[i], vertices.length(), textures, normals, line),
          )
        }
        for triangle in triangulate_face(ids, vertices, line) {
          triangles.push(triangle)
        }
      }
      _ => ()
    }
  }
  if triangles.is_empty() {
    raise InvalidObj(line~, message="OBJ contains no usable faces")
  }
  { vertices, triangles, }
}
