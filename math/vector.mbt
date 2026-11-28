///|
#derive(Debug, Eq, ToJson)
pub(all) struct Vec2 {
  x : Double
  y : Double
}

///|
pub fn Vec2::new(x : Double, y : Double) -> Vec2 {
  { x, y, }
}

///|
pub fn Vec2::distance_squared(self : Vec2, other : Vec2) -> Double {
  let dx = self.x - other.x
  let dy = self.y - other.y
  dx * dx + dy * dy
}

///|
pub fn Vec2::distance(self : Vec2, other : Vec2) -> Double {
  self.distance_squared(other).sqrt()
}

///|
pub fn Vec2::is_finite(self : Vec2) -> Bool {
  self.x.is_finite() && self.y.is_finite()
}

///|
#derive(Debug, Eq, ToJson)
pub(all) struct Vec3 {
  x : Double
  y : Double
  z : Double
}

///|
pub fn Vec3::new(x : Double, y : Double, z : Double) -> Vec3 {
  { x, y, z, }
}

///|
pub fn Vec3::xz(self : Vec3) -> Vec2 {
  Vec2::new(self.x, self.z)
}

///|
pub fn Vec2::on_ground(self : Vec2) -> Vec3 {
  Vec3::new(self.x, 0.0, self.y)
}
