import gleam/json
import poire_core/transfer.{
  AmountTooLarge, BlankAccount, InvalidJson, NonPositiveAmount, SameAccount,
}

fn body(from: String, to: String, cents: String) -> String {
  "{\"from_account\":\""
  <> from
  <> "\",\"to_account\":\""
  <> to
  <> "\",\"cents\":"
  <> cents
  <> "}"
}

pub fn a_valid_request_parses_and_trims_test() {
  let assert Ok(parsed) = transfer.parse(body(" acct-1 ", "acct-2", "250"))
  assert transfer.from(parsed) == "acct-1"
  assert transfer.to(parsed) == "acct-2"
  assert transfer.cents(parsed) == 250
}

pub fn blank_and_same_accounts_are_refused_test() {
  assert transfer.parse(body("  ", "acct-2", "1")) == Error(BlankAccount)
  assert transfer.parse(body("acct-1", "", "1")) == Error(BlankAccount)
  assert transfer.parse(body("acct-1", " acct-1", "1")) == Error(SameAccount)
}

pub fn amounts_must_be_positive_test() {
  assert transfer.parse(body("a", "b", "0")) == Error(NonPositiveAmount(0))
  assert transfer.parse(body("a", "b", "-5")) == Error(NonPositiveAmount(-5))
}

pub fn the_largest_exact_amount_is_accepted_test() {
  let assert Ok(parsed) = transfer.parse(body("a", "b", "9007199254740991"))
  assert transfer.cents(parsed) == transfer.max_cents
}

pub fn an_amount_past_the_exact_range_is_refused_on_both_targets_test() {
  // On JavaScript the parser has already rounded this to 2^53; on Erlang it is
  // exact. Both are past `max_cents`, so both targets give the same answer.
  let assert Error(AmountTooLarge(_)) =
    transfer.parse(body("a", "b", "9007199254740993"))
}

pub fn malformed_and_mistyped_input_is_invalid_json_test() {
  let assert Error(InvalidJson(json.UnexpectedEndOfInput)) =
    transfer.parse("{\"from_account\":")
  let assert Error(InvalidJson(json.UnableToDecode(_))) =
    transfer.parse(body("a", "b", "\"ten\""))
  let assert Error(InvalidJson(json.UnableToDecode(_))) =
    transfer.parse(body("a", "b", "1.5"))
}

pub fn a_whole_number_written_as_a_float_parses_on_both_targets_test() {
  let assert Ok(parsed) = transfer.parse(body("a", "b", "250.0"))
  assert transfer.cents(parsed) == 250
}
