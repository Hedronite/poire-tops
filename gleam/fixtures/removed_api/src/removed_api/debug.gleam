//// GL-11: `io.debug` gave way to the `echo` keyword.

import gleam/io

pub fn show(value: Int) -> Int {
  // want-error-below: Unknown module value
  io.debug(value)
}
