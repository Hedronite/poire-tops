//// Taking items from the front of a list until a budget runs out.

import gleam/list

/// Splits `items` at the first one whose cost would overrun `budget`. Returns
/// the items that fit, in their order, and the rest.
///
/// The loop prepends each kept item and reverses once at the end: each step
/// costs the same however many items are already kept.
pub fn fit(
  items: List(a),
  budget: Int,
  cost: fn(a) -> Int,
) -> #(List(a), List(a)) {
  fit_loop(items, budget, cost, [])
}

fn fit_loop(
  items: List(a),
  left: Int,
  cost: fn(a) -> Int,
  kept: List(a),
) -> #(List(a), List(a)) {
  case items {
    [] -> #(list.reverse(kept), [])
    [item, ..rest] -> {
      let item_cost = cost(item)
      case item_cost <= left {
        True -> fit_loop(rest, left - item_cost, cost, [item, ..kept])
        False -> #(list.reverse(kept), items)
      }
    }
  }
}
