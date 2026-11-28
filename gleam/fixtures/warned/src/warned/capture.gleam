//// GL-15: a capture that only restates where the pipe already puts the value.
//// `gleam format` removes it; this file is left unformatted to keep it.

import gleam/string

pub fn shout(text: String) -> String {
  text
  // want-below: Redundant function capture
  |> string.append(_, "!")
}
