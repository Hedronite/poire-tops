//// GL-19: `echo` left in. `gleam build --warnings-as-errors` passes it.

pub fn total(cents: List(Int)) -> List(Int) {
  echo cents
}
