//// GL-05: an actor started outside any supervisor. If it crashes, nothing
//// restarts it, and every holder of its subject is sending to nobody.

import gleam/otp/actor

pub fn start_cache() {
  actor.new([])
  |> actor.on_message(fn(entries, entry: String) {
    actor.continue([entry, ..entries])
  })
  |> actor.start
}
