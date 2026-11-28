//// GL-27: stateless work sent through one actor. Every caller's parse waits
//// in a single mailbox, though each caller could have parsed in its own
//// process.

import gleam/erlang/process.{type Subject}
import gleam/int
import gleam/otp/actor

pub type Request {
  Parse(text: String, reply_to: Subject(Result(Int, Nil)))
}

pub fn start() {
  actor.new(Nil)
  |> actor.on_message(fn(state, request) {
    let Parse(text:, reply_to:) = request
    process.send(reply_to, int.parse(text))
    actor.continue(state)
  })
  |> actor.start
}
