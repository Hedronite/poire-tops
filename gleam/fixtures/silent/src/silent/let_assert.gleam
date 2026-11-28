//// GL-02: `let assert` on input a user controls. Bad input crashes the
//// process that read it, and with it every other request that process held.

import gleam/int

pub fn page_size(query_value: String) -> Int {
  let assert Ok(size) = int.parse(query_value)
  size
}
