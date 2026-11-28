//// GL-16: typed data turned into `Dynamic` inside the program, then decoded
//// back. The types already said what the value was.

import gleam/dynamic
import gleam/dynamic/decode

pub type Price {
  Price(cents: Int)
}

pub fn double(price: Price) -> Result(Price, List(decode.DecodeError)) {
  let raw = dynamic.int(price.cents)
  use cents <- decode_with(raw)
  Price(cents * 2)
}

fn decode_with(
  raw: dynamic.Dynamic,
  next: fn(Int) -> Price,
) -> Result(Price, List(decode.DecodeError)) {
  case decode.run(raw, decode.int) {
    Ok(cents) -> Ok(next(cents))
    Error(errors) -> Error(errors)
  }
}
