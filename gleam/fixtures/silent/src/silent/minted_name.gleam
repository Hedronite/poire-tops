//// GL-04: a name minted per request. Each call makes a new atom, so the
//// lookup never finds the process registered at startup, and the atom table,
//// which is never collected, grows with traffic until the VM stops.

import gleam/erlang/process

pub fn notify(message: String) -> Nil {
  let mailer = process.named_subject(process.new_name("mailer"))
  process.send(mailer, message)
}
