//// GL-21: the kept list rebuilt at every step. `list.append` copies `kept`
//// each time, so the loop is quadratic.

import gleam/list

pub fn evens(numbers: List(Int), kept: List(Int)) -> List(Int) {
  case numbers {
    [] -> kept
    [n, ..rest] ->
      case n % 2 == 0 {
        True -> evens(rest, list.append(kept, [n]))
        False -> evens(rest, kept)
      }
  }
}
