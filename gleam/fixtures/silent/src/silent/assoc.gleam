//// GL-24: an association list searched on every lookup, and a list used as
//// a queue by appending at the back.

import gleam/list

pub fn price_of(prices: List(#(String, Int)), sku: String) -> Result(Int, Nil) {
  list.key_find(prices, sku)
}

pub fn enqueue(queue: List(String), job: String) -> List(String) {
  list.append(queue, [job])
}
