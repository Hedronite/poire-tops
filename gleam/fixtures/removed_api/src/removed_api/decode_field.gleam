//// GL-11: the `dynamic.field` and `dynamic.decodeN` decoders gave way to
//// `gleam/dynamic/decode`.

import gleam/dynamic

pub fn name_field() {
  // want-error-below: Unknown module value
  dynamic.field("name", dynamic.string)
}
