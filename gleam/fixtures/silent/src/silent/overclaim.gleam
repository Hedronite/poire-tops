//// GL-06: a request handler that trusts supervision to keep a named actor
//// reachable. During a restart the name has no process, and this `send`
//// panics in the handler; after it, the counts the handler relied on are gone.

import gleam/erlang/process.{type Name}

pub fn record_visit(meter: Name(String), path: String) -> Nil {
  process.send(process.named_subject(meter), path)
}
