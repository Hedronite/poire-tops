//// GL-08: an external with an Erlang implementation and none for
//// JavaScript. The Erlang build passes; only a JavaScript build finds it.

@external(erlang, "os", "system_time")
fn system_time() -> Int

pub fn now() -> Int {
  // want-error-below javascript: Unsupported target
  system_time()
}
