import gleam/erlang/process
import gleam/list
import gleam/otp/system
import poire_otp/app
import poire_otp/meter
import poire_otp/support
import poire_otp/vm

pub fn hits_are_counted_per_tenant_test() {
  let names = app.names()
  let assert Ok(_) = app.start(names)
  let assert Ok(Nil) = meter.hit(names.meter, "acme")
  let assert Ok(Nil) = meter.hit(names.meter, "acme")
  let assert Ok(Nil) = meter.hit(names.meter, "zeta")
  assert meter.count(names.meter, "acme", within: 100) == 2
  assert meter.count(names.meter, "zeta", within: 100) == 1
  assert meter.count(names.meter, "none", within: 100) == 0
}

pub fn a_restart_keeps_the_name_and_loses_the_counts_test() {
  let names = app.names()
  let assert Ok(_) = app.start(names)
  let assert Ok(Nil) = meter.hit(names.meter, "acme")
  assert meter.count(names.meter, "acme", within: 100) == 1

  let assert Ok(first) = process.named(names.meter)
  process.kill(first)
  let _second = support.await_new_holder(names.meter, first, 200)

  assert meter.count(names.meter, "acme", within: 100) == 0
}

pub fn a_hit_with_no_meter_is_dropped_not_crashed_test() {
  let names = app.names()
  assert meter.hit(names.meter, "acme") == Error(meter.NoMeter)
}

pub fn a_count_with_no_meter_crashes_the_caller_test() {
  let names = app.names()
  let assert process.Abnormal(_) =
    support.exit_of(fn() { meter.count(names.meter, "acme", within: 100) })
}

pub fn a_send_to_a_name_with_no_process_crashes_the_sender_test() {
  let name = process.new_name("poire_nobody")
  let assert process.Abnormal(_) =
    support.exit_of(fn() { process.send(process.named_subject(name), "hello") })
}

pub fn every_call_to_new_name_adds_an_atom_test() {
  let before = vm.atom_count()
  list.repeat(Nil, 100)
  |> list.each(fn(_) { process.new_name("poire_minted") })
  assert vm.atom_count() - before >= 100
}

pub fn hits_past_the_backlog_are_shed_test() {
  let names = app.names()
  let assert Ok(_) = app.start(names)
  let assert Ok(pid) = process.named(names.meter)
  system.suspend(pid)
  list.repeat(Nil, meter.max_backlog)
  |> list.each(fn(_) {
    let assert Ok(Nil) = meter.hit(names.meter, "acme")
  })
  assert meter.hit(names.meter, "acme") == Error(meter.Overloaded)
  system.resume(pid)
  assert meter.count(names.meter, "acme", within: 1000) == meter.max_backlog
}
