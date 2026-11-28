//// GL-11: `list.range` is gone; `int.range` folds over the numbers instead.

import gleam/list

pub fn first_ten() -> List(Int) {
  // want-error-below: Unknown module value
  list.range(1, 10)
}
