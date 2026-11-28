//// GL-03: an invariant only the honest caller keeps. `Email` is a plain
//// `pub type`, so any module can write `Email("not an email")` and skip
//// `parse` entirely.

import gleam/string

pub type Email {
  Email(String)
}

pub fn parse(text: String) -> Result(Email, Nil) {
  case string.contains(text, "@") {
    True -> Ok(Email(text))
    False -> Error(Nil)
  }
}
