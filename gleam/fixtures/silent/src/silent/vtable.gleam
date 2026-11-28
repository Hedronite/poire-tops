//// GL-14: a record of closures standing in for a trait, for a type with two
//// shapes that a `case` would have covered.

import gleam/float

pub type Shape {
  Shape(area: fn() -> Float, name: fn() -> String)
}

pub fn circle(radius: Float) -> Shape {
  Shape(area: fn() { 3.14159 *. radius *. radius }, name: fn() { "circle" })
}

pub fn square(side: Float) -> Shape {
  Shape(area: fn() { side *. side }, name: fn() { "square" })
}

pub fn describe(shape: Shape) -> String {
  shape.name() <> " of area " <> float.to_string(shape.area())
}
