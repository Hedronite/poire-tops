//// GL-13: code placed below a chain of `use` lines, as if it ran after them.
//// It is inside the last callback, so a failed step skips the audit too.

import gleam/int
import gleam/list
import gleam/result

pub type Line {
  Line(sku: String, quantity: Int, unit_cents: Int)
}

pub fn checkout(
  order_id: String,
  lines: List(Line),
  write_audit: fn(String, String) -> Nil,
) -> Result(Int, String) {
  use lines <- result.try(case lines {
    [] -> Error("empty")
    _ -> Ok(lines)
  })
  use cents <- result.try(
    list.try_map(lines, fn(line) {
      case line.quantity > 0 {
        True -> Ok(line.quantity * line.unit_cents)
        False -> Error("quantity of " <> line.sku)
      }
    }),
  )
  let total = int.sum(cents)
  write_audit(order_id, "priced " <> int.to_string(total))
  Ok(total)
}
