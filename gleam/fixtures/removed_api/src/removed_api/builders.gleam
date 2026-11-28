//// GL-11: `string_builder` and `bytes_builder` became `string_tree` and
//// `bytes_tree`.

// want-error-below: Unknown module
import gleam/string_builder

pub fn greeting() {
  // want-error-below: Unknown module
  string_builder.from_string("hello")
}
