//// GL-17: importing a package this one never declared. `gleam_json` arrives
//// only through `poire_core`, and will vanish if `poire_core` drops it.

// want-below: Transitive dependency imported
import gleam/json

pub fn null() -> String {
  json.to_string(json.null())
}
