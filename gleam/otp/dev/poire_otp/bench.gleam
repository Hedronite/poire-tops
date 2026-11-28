//// Timings behind Gleam-POIRE's two accumulation claims. Run it with
//// `gleam run -m poire_otp/bench`. Each figure is the median of five runs,
//// in microseconds.

import gleam/function
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import gleam/string_tree
import poire_core/fit

pub fn main() -> Nil {
  io.println("n, fit (prepend, reverse), fit (list.append), ratio")
  list.each([2000, 4000, 8000, 16_000], fn(n) {
    let items = list.repeat(1, n)
    let good = median(fn() { fit.fit(items, n, function.identity) })
    let bad = median(fn() { fit_appending(items, n, function.identity) })
    row([n, good, bad, bad / int.max(good, 1)])
  })
  io.println(
    "n, <> in a fold, string_tree built, string_tree built and flattened",
  )
  list.each([10_000, 100_000, 1_000_000], fn(n) {
    let parts = list.repeat("chunk-", n)
    let concat = median(fn() { list.fold(parts, "", string.append) })
    let built =
      median(fn() { list.fold(parts, string_tree.new(), string_tree.append) })
    let flattened =
      median(fn() {
        parts
        |> list.fold(string_tree.new(), string_tree.append)
        |> string_tree.to_string
      })
    row([n, concat, built, flattened])
  })
}

/// The condition GL-21 names: the kept list rebuilt at every step.
fn fit_appending(
  items: List(a),
  left: Int,
  cost: fn(a) -> Int,
) -> #(List(a), List(a)) {
  fit_appending_loop(items, left, cost, [])
}

fn fit_appending_loop(
  items: List(a),
  left: Int,
  cost: fn(a) -> Int,
  kept: List(a),
) -> #(List(a), List(a)) {
  case items {
    [] -> #(kept, [])
    [item, ..rest] -> {
      let item_cost = cost(item)
      case item_cost <= left {
        True ->
          fit_appending_loop(
            rest,
            left - item_cost,
            cost,
            list.append(kept, [item]),
          )
        False -> #(kept, items)
      }
    }
  }
}

fn median(work: fn() -> a) -> Int {
  let times =
    list.repeat(Nil, 5)
    |> list.map(fn(_) { tc(work).0 })
    |> list.sort(int.compare)
  let assert [_, _, middle, _, _] = times
  middle
}

fn row(values: List(Int)) -> Nil {
  values |> list.map(int.to_string) |> string.join(", ") |> io.println
}

@external(erlang, "timer", "tc")
fn tc(work: fn() -> a) -> #(Int, a)
