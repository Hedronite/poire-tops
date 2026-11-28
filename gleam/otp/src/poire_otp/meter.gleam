//// A per-tenant hit counter, owned by one actor under a supervisor.
////
//// Supervision restarts the process; it does not restore the counts, which
//// lived in the process that crashed. Until the restart completes the name has
//// no process behind it, and a `process.send` or `actor.call` to it panics in
//// the caller.

import gleam/bool
import gleam/dict.{type Dict}
import gleam/erlang/process.{type Name, type Subject}
import gleam/option.{type Option}
import gleam/otp/actor
import gleam/otp/supervision.{type ChildSpecification}
import gleam/result
import poire_otp/vm

/// The meter's protocol. Opaque, so only this module's functions can send it.
pub opaque type Message {
  Hit(tenant: String)
  Count(tenant: String, reply_to: Subject(Int))
}

/// The meter as a supervisor child, registered under `name`. A restarted
/// meter takes the same name, and starts from zero.
pub fn supervised(name: Name(Message)) -> ChildSpecification(Subject(Message)) {
  supervision.worker(fn() {
    actor.new(dict.new())
    |> actor.named(name)
    |> actor.on_message(handle)
    |> actor.start
  })
}

/// The most hits that may wait in the meter's mailbox. Past it, hits are shed.
pub const max_backlog = 10_000

/// Why a hit was not counted.
pub type Dropped {
  /// No process holds the name, as while the supervisor restarts the meter.
  NoMeter
  /// The meter is `max_backlog` messages behind.
  Overloaded
}

/// Counts a hit, or sheds it. A sender that outpaces the meter would otherwise
/// grow its mailbox without bound. The lookup and the send are two steps, so
/// the check narrows the window in which a caller can crash to the gap
/// between them; it does not close it.
pub fn hit(name: Name(Message), tenant: String) -> Result(Nil, Dropped) {
  use meter <- result.try(process.named(name) |> result.replace_error(NoMeter))
  let behind = vm.queue_length(meter) >= max_backlog
  use <- bool.guard(when: behind, return: Error(Overloaded))
  Ok(process.send(process.named_subject(name), Hit(tenant:)))
}

/// A tenant's count. Panics in the caller, as `actor.call` does, when no
/// process holds the name or none answers within `timeout` milliseconds.
pub fn count(name: Name(Message), tenant: String, within timeout: Int) -> Int {
  use reply_to <- actor.call(process.named_subject(name), waiting: timeout)
  Count(tenant:, reply_to:)
}

fn handle(
  counts: Dict(String, Int),
  message: Message,
) -> actor.Next(Dict(String, Int), Message) {
  case message {
    Hit(tenant:) -> counts |> dict.upsert(tenant, increment) |> actor.continue
    Count(tenant:, reply_to:) -> {
      process.send(reply_to, counts |> dict.get(tenant) |> result.unwrap(0))
      actor.continue(counts)
    }
  }
}

fn increment(current: Option(Int)) -> Int {
  option.unwrap(current, 0) + 1
}
