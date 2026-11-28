//// The application's names and its supervision tree.

import gleam/erlang/process.{type Name}
import gleam/otp/actor
import gleam/otp/static_supervisor.{type Supervisor}
import poire_otp/meter

/// Every name the application registers.
pub type Names {
  Names(meter: Name(meter.Message))
}

/// Mints the application's names. Call it once, at startup, and pass the
/// result down: each call creates new atoms, and the atom table is never
/// collected.
pub fn names() -> Names {
  Names(meter: process.new_name("poire_meter"))
}

pub fn start(
  names: Names,
) -> Result(actor.Started(Supervisor), actor.StartError) {
  static_supervisor.new(static_supervisor.OneForOne)
  |> static_supervisor.restart_tolerance(intensity: 5, period: 10)
  |> static_supervisor.add(meter.supervised(names.meter))
  |> static_supervisor.start
}
