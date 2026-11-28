//// GL-26: a `StringTree` built and then flattened, to produce a `String`.
//// On the BEAM, `<>` in a fold is already linear, and `to_string` re-checks
//// the UTF-8 of the whole tree.

import gleam/list
import gleam/string_tree

pub fn join_lines(lines: List(String)) -> String {
  lines
  |> list.fold(string_tree.new(), fn(tree, line) {
    tree |> string_tree.append(line) |> string_tree.append("\n")
  })
  |> string_tree.to_string
}
