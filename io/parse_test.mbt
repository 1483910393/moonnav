///|
test "OBJ parses a concave face, relative indices and texture/normal references" {
  let source =
    #|v 0 0 0
    #|v 3 0 0
    #|v 3 0 3
    #|v 1 0 1
    #|v 0 0 3
    #|vt 0 0
    #|vn 0 -1 0
    #|f -5/1/1 -4/1/1 -3/1/1 -2/1/1 -1/1/1 # concave
  let mesh = @io.parse_obj(source)
  assert_eq(mesh.vertices.length(), 5)
  assert_eq(mesh.triangles.length(), 3)
  for triangle in mesh.triangles {
    let (a, b, c) = triangle
    assert_eq(
      @math.orient2d(
        mesh.vertices[a].xz(),
        mesh.vertices[b].xz(),
        mesh.vertices[c].xz(),
      ),
      1,
    )
  }
}

///|
test "OBJ errors keep the source line" {
  try @io.parse_obj("v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 0 3") catch {
    @io.InvalidObj(line~, ..) => assert_eq(line, 4)
    _ => fail("expected OBJ face error")
  } noraise {
    _ => fail("invalid OBJ index accepted")
  }
}

///|
test "JSON map parses holes and rejects malformed points and duplicate keys" {
  let map = @io.parse_map_json(
    (
      #|{"boundary":[[0,0],[9,0],[0,9]], "holes":[[[1,1],[3,1],[1,3]]]}
    ),
  )
  assert_eq(map.holes[0][1], @math.Vec2::new(3, 1))
  for
    invalid in [
      "{\"boundary\":[[0,0],[9,0],[0,\"x\"]]}", "{\"boundary\":[[0,0],[9,0],[0,9]],\"holes\":null}",
      "{\"boundary\":[],\"boundary\":[[0,0],[9,0],[0,9]]}",
    ] {
    try @io.parse_map_json(invalid) catch {
      @io.InvalidJsonMap(_) => ()
      _ => fail("expected map format error")
    } noraise {
      _ => fail("invalid JSON map accepted")
    }
  }
}
