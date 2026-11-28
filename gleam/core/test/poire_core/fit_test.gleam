import gleam/function
import poire_core/fit

pub fn keeps_items_in_order_until_the_budget_runs_out_test() {
  assert fit.fit([3, 4, 5, 1], 8, function.identity) == #([3, 4], [5, 1])
}

pub fn everything_fits_test() {
  assert fit.fit([1, 2], 10, function.identity) == #([1, 2], [])
}

pub fn nothing_fits_test() {
  assert fit.fit([9, 1], 8, function.identity) == #([], [9, 1])
}

pub fn an_item_that_exactly_spends_the_budget_fits_test() {
  assert fit.fit([5, 3, 1], 8, function.identity) == #([5, 3], [1])
}

pub fn an_empty_list_test() {
  assert fit.fit([], 8, function.identity) == #([], [])
}
