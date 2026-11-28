import poire_core/env

pub fn a_set_variable_is_read_test() {
  let assert Ok(path) = env.get("PATH")
  assert path != ""
}

pub fn an_unset_variable_is_an_error_test() {
  assert env.get("POIRE_GLEAM_UNSET_7F3A") == Error(Nil)
}
