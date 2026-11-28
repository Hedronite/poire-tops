import poire_core/checkout.{
  Audit, BadQuantity, EmptyOrder, Line, Order, checkout,
}

pub fn a_good_order_is_priced_and_audited_test() {
  let order = Order(id: "o-1", lines: [Line("a", 2, 150), Line("b", 1, 99)])
  assert checkout(order) == #(Ok(399), Audit("o-1", "priced 399"))
}

pub fn an_empty_order_is_still_audited_test() {
  assert checkout(Order(id: "o-2", lines: []))
    == #(Error(EmptyOrder), Audit("o-2", "rejected: empty"))
}

pub fn a_bad_line_is_still_audited_test() {
  let order = Order(id: "o-3", lines: [Line("a", 1, 10), Line("b", 0, 10)])
  assert checkout(order)
    == #(Error(BadQuantity("b")), Audit("o-3", "rejected: quantity of b"))
}
