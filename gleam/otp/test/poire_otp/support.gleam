//// Helpers the tests share.

import gleam/erlang/process.{type ExitReason, type Name, type Pid}

/// Runs `work` in a process of its own and returns how that process ended.
pub fn exit_of(work: fn() -> anything) -> ExitReason {
  let pid = process.spawn_unlinked(work)
  let monitor = process.monitor(pid)
  let assert Ok(process.ProcessDown(reason:, ..)) =
    process.new_selector()
    |> process.select_specific_monitor(monitor, fn(down) { down })
    |> process.selector_receive(within: 1000)
  reason
}

/// Waits until a process other than `old` holds `name`.
pub fn await_new_holder(name: Name(m), old: Pid, tries: Int) -> Pid {
  case process.named(name) {
    Ok(pid) if pid != old -> pid
    _ if tries > 0 -> {
      process.sleep(5)
      await_new_holder(name, old, tries - 1)
    }
    _ -> panic as "no new process took the name"
  }
}
