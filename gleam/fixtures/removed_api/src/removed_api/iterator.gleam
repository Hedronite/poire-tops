//// GL-11: `gleam/iterator` left the standard library; lazy sequences are in
//// the `gleam_yielder` package.

// want-error-below: Unknown module
import gleam/iterator

pub fn naturals() {
  // want-error-below: Unknown module
  iterator.iterate(0, fn(n) { n + 1 })
}
