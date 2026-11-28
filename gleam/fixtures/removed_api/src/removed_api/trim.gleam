//// GL-11: `string.trim_left` became `string.trim_start`.

import gleam/string

pub fn clean(text: String) -> String {
  // want-error-below: Unknown module value
  string.trim_left(text)
}
