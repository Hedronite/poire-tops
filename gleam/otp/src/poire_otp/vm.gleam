//// What the VM reports about itself and its processes.

import gleam/erlang/process.{type Pid}

/// The number of atoms in the VM's atom table. Atoms are never collected.
@external(erlang, "poire_otp_ffi", "atom_count")
pub fn atom_count() -> Int

/// How many messages wait in a process's mailbox: 0 once it has exited.
@external(erlang, "poire_otp_ffi", "queue_length")
pub fn queue_length(pid: Pid) -> Int
