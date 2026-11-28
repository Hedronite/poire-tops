//// GL-11: `result.then` became `result.try`.

import gleam/result

pub fn next(value: Result(Int, Nil)) -> Result(Int, Nil) {
  // want-error-below: Unknown module value
  result.then(value, fn(n) { Ok(n + 1) })
}
