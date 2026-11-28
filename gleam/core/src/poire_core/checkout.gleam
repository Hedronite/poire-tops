//// Pricing an order, with an audit entry written whatever the outcome.

import gleam/int
import gleam/list
import gleam/result

pub type Line {
  Line(sku: String, quantity: Int, unit_cents: Int)
}

pub type Order {
  Order(id: String, lines: List(Line))
}

pub type CheckoutError {
  EmptyOrder
  BadQuantity(sku: String)
}

pub type Audit {
  Audit(order: String, outcome: String)
}

/// The `use` lines sit inside a block. Everything below a `use`, to the end of
/// its block, becomes the callback, and a failed step skips it. So the audit
/// is written after the block, where it runs on every path.
pub fn checkout(order: Order) -> #(Result(Int, CheckoutError), Audit) {
  let total = {
    use lines <- result.try(non_empty(order.lines))
    use cents <- result.try(list.try_map(lines, price))
    Ok(int.sum(cents))
  }
  #(total, Audit(order: order.id, outcome: outcome(total)))
}

fn non_empty(lines: List(Line)) -> Result(List(Line), CheckoutError) {
  case lines {
    [] -> Error(EmptyOrder)
    _ -> Ok(lines)
  }
}

fn price(line: Line) -> Result(Int, CheckoutError) {
  case line.quantity > 0 {
    True -> Ok(line.quantity * line.unit_cents)
    False -> Error(BadQuantity(sku: line.sku))
  }
}

fn outcome(total: Result(Int, CheckoutError)) -> String {
  case total {
    Ok(cents) -> "priced " <> int.to_string(cents)
    Error(EmptyOrder) -> "rejected: empty"
    Error(BadQuantity(sku:)) -> "rejected: quantity of " <> sku
  }
}
