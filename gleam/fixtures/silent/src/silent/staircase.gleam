//// GL-12: one `case` per fallible step, each nested in the last.

import gleam/int
import gleam/string

pub type Error {
  NoColon
  BadPort
  PortOutOfRange
}

pub fn parse_address(text: String) -> Result(#(String, Int), Error) {
  case string.split_once(text, ":") {
    Error(Nil) -> Error(NoColon)
    Ok(#(host, port_text)) ->
      case int.parse(port_text) {
        Error(Nil) -> Error(BadPort)
        Ok(port) ->
          case port > 0 && port < 65_536 {
            False -> Error(PortOutOfRange)
            True -> Ok(#(host, port))
          }
      }
  }
}
