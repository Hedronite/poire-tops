//// The cure for GL-03, proved: no module but `wire` can build a `Frame`, and
//// none but `transfer` can build a `Transfer`.

import poire_core/transfer
import poire_core/wire

pub fn oversized_frame() {
  // want-error-below: Unknown module value
  wire.Frame(channel: 70_000, payload: <<>>)
}

pub fn negative_transfer() {
  // want-error-below: Unknown module value
  transfer.Transfer(from: "a", to: "b", cents: -500)
}
