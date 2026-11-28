//// GL-01, the condition's evidence: the same host function bound with the
//// signature it does not keep, and the crash that follows.

import gleam/erlang/process
import poire_core/env
import poire_otp/support

@external(erlang, "os", "getenv")
fn laundered_getenv(name: String) -> String

pub fn a_laundered_external_crashes_at_run_time_test() {
  let assert process.Abnormal(_) =
    support.exit_of(fn() { laundered_getenv("PATH") })
}

pub fn the_shimmed_external_answers_test() {
  let assert Ok(_) = env.get("PATH")
}
