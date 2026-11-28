//// GL-22: walking a whole list to learn whether it is empty.

import gleam/list

pub fn has_work(queue: List(String)) -> Bool {
  // want-below: Inefficient use of `list.length`
  list.length(queue) > 0
}
