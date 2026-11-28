//// GL-28: body recursion, where the recursive call is not the last thing a
//// branch does. The BEAM grows the stack on the heap and finishes; on
//// JavaScript each call takes a frame and the stack runs out.

import gleam/int
import gleam/io
import gleam/list

pub fn main() -> Nil {
  list.repeat(1, 1_000_000) |> total |> int.to_string |> io.println
}

fn total(numbers: List(Int)) -> Int {
  case numbers {
    [] -> 0
    [n, ..rest] -> n + total(rest)
  }
}
