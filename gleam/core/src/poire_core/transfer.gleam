//// A transfer request from outside, parsed once at the edge. Past `parse`,
//// every `Transfer` in the program is valid, and no code re-checks it.

import gleam/bool
import gleam/dynamic/decode.{type Decoder}
import gleam/float
import gleam/int
import gleam/json
import gleam/result
import gleam/string

/// The largest amount both targets hold exactly. On JavaScript an `Int` is a
/// double, so a larger value may already have been rounded by the parser.
pub const max_cents = 9_007_199_254_740_991

/// A transfer that passed every check. Only `parse` builds one.
pub opaque type Transfer {
  Transfer(from: String, to: String, cents: Int)
}

pub type TransferError {
  InvalidJson(json.DecodeError)
  BlankAccount
  SameAccount
  NonPositiveAmount(Int)
  AmountTooLarge(Int)
}

/// The shape on the wire, before any check. It is private: no other module
/// can hold a transfer that has not been checked.
type Unchecked {
  Unchecked(from: String, to: String, cents: Int)
}

fn unchecked_decoder() -> Decoder(Unchecked) {
  use from <- decode.field("from_account", decode.string)
  use to <- decode.field("to_account", decode.string)
  use cents <- decode.field("cents", whole_number())
  decode.success(Unchecked(from:, to:, cents:))
}

/// An integer, written as `250` or `250.0`. JavaScript's JSON parser cannot
/// tell the two apart, while Erlang's decodes the second as a `Float`, so a
/// bare `decode.int` gives the targets different answers for one payload.
/// Accepting both makes them agree. A fraction such as `1.5` fails on both.
fn whole_number() -> Decoder(Int) {
  decode.one_of(decode.int, or: [
    {
      use number <- decode.then(decode.float)
      let truncated = float.truncate(number)
      case int.to_float(truncated) == number {
        True -> decode.success(truncated)
        False -> decode.failure(0, "Int")
      }
    },
  ])
}

pub fn parse(payload: String) -> Result(Transfer, TransferError) {
  use unchecked <- result.try(
    json.parse(payload, unchecked_decoder())
    |> result.map_error(InvalidJson),
  )
  let from = string.trim(unchecked.from)
  let to = string.trim(unchecked.to)
  let cents = unchecked.cents
  use <- bool.guard(when: from == "" || to == "", return: Error(BlankAccount))
  use <- bool.guard(when: from == to, return: Error(SameAccount))
  use <- bool.guard(when: cents <= 0, return: Error(NonPositiveAmount(cents)))
  use <- bool.guard(
    when: cents > max_cents,
    return: Error(AmountTooLarge(cents)),
  )
  Ok(Transfer(from:, to:, cents:))
}

pub fn from(transfer: Transfer) -> String {
  transfer.from
}

pub fn to(transfer: Transfer) -> String {
  transfer.to
}

pub fn cents(transfer: Transfer) -> Int {
  transfer.cents
}
