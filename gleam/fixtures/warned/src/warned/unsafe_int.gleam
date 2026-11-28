//// GL-09: an integer JavaScript cannot hold exactly. Erlang holds it; on
//// JavaScript it becomes 9007199254740992.

pub fn ledger_ceiling() -> Int {
  // want-below javascript: Int is outside JavaScript's safe integer range
  9_007_199_254_740_993
}
