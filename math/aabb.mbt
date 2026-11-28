///|
#derive(Debug, Eq, ToJson)
pub(all) struct Aabb2 {
  min : Vec2
  max : Vec2
}

///|
pub fn Aabb2::from_point(point : Vec2) -> Aabb2 {
  { min: point, max: point, }
}

///|
pub fn Aabb2::union(self : Aabb2, other : Aabb2) -> Aabb2 {
  {
    min: Vec2::new(
      minimum(self.min.x, other.min.x),
      minimum(self.min.y, other.min.y),
    ),
    max: Vec2::new(
      maximum(self.max.x, other.max.x),
      maximum(self.max.y, other.max.y),
    ),
  }
}

///|
pub fn Aabb2::contains(self : Aabb2, point : Vec2) -> Bool {
  self.min.x <= point.x &&
  point.x <= self.max.x &&
  self.min.y <= point.y &&
  point.y <= self.max.y
}

///|
pub fn Aabb2::distance_squared(self : Aabb2, point : Vec2) -> Double {
  let dx = maximum(0.0, maximum(self.min.x - point.x, point.x - self.max.x))
  let dy = maximum(0.0, maximum(self.min.y - point.y, point.y - self.max.y))
  dx * dx + dy * dy
}

///|
#derive(Debug, Eq, ToJson)
pub(all) struct Aabb3 {
  min : Vec3
  max : Vec3
}

///|
pub fn Aabb3::from_point(point : Vec3) -> Aabb3 {
  { min: point, max: point, }
}

///|
pub fn Aabb3::expand(self : Aabb3, p : Vec3) -> Aabb3 {
  {
    min: Vec3::new(
      minimum(self.min.x, p.x),
      minimum(self.min.y, p.y),
      minimum(self.min.z, p.z),
    ),
    max: Vec3::new(
      maximum(self.max.x, p.x),
      maximum(self.max.y, p.y),
      maximum(self.max.z, p.z),
    ),
  }
}

///|
fn minimum(a : Double, b : Double) -> Double {
  if a < b {
    a
  } else {
    b
  }
}

///|
fn maximum(a : Double, b : Double) -> Double {
  if a > b {
    a
  } else {
    b
  }
}
